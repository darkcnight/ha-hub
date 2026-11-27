import QtQuick
import "brightness.js" as Bright

// One light's brightness while the user scrolls or drags it. Shows the pending
// value straight away and sends debounced light.turn_on / turn_off calls.
Item {
    id: ctl
    visible: false

    property var haManager: null
    property string entityId: ""
    property int stepPct: 5
    property int debounceMs: 300
    property int pendingTimeoutMs: 3000

    readonly property var entity: {
        var rev = haManager ? haManager.entitiesRevision : 0;
        return haManager && entityId ? haManager.getEntity(entityId) : null;
    }
    readonly property bool available: !!entity && entity.state !== "unavailable"
    readonly property bool isOn: available && entity.state === "on"
    readonly property bool dimmable: available && Bright.isDimmable(entity.attributes)
    readonly property int haPct: Bright.haPctOf(entity)

    property int pendingPct: -1
    property real _pendingSince: 0
    property bool _dirty: false
    property int _wheelRemainder: 0

    readonly property int displayPct: pendingPct >= 0 ? pendingPct : haPct
    readonly property bool displayOn: displayPct > 0

    function toggle() {
        if (!available || !haManager) return;
        haManager.callService("light", "toggle", entityId, {});
    }

    function scroll(angleDeltaY) {
        if (!dimmable) return;
        var r = Bright.wheelToNotches(_wheelRemainder, angleDeltaY);
        _wheelRemainder = r.remainder;
        if (r.notches === 0) return;
        _setPending(Bright.applySteps(displayPct, r.notches, stepPct));
        debounce.restart();
    }

    function setFromFraction(fraction, final) {
        if (!dimmable) return;
        _setPending(Bright.pctFromFraction(fraction));
        if (final) {
            throttle.stop();
            debounce.stop();
            _flush();
        } else if (!throttle.running) {
            throttle.start();
        }
    }

    function cancel() {
        debounce.stop();
        throttle.stop();
        expiry.stop();
        _dirty = false;
        _wheelRemainder = 0;
        pendingPct = -1;
    }

    function _setPending(pct) {
        pendingPct = pct;
        _pendingSince = Date.now();
        _dirty = true;
        expiry.restart();
    }

    function _flush() {
        if (!_dirty || !haManager) return;
        _dirty = false;
        if (pendingPct <= 0) haManager.callService("light", "turn_off", entityId, {});
        else haManager.callService("light", "turn_on", entityId, { brightness_pct: pendingPct });
        _pendingSince = Date.now();
        expiry.restart();
    }

    onEntityIdChanged: cancel()

    onHaPctChanged: {
        if (pendingPct >= 0 && !_dirty
                && Bright.pendingResolved(pendingPct, haPct, Date.now() - _pendingSince, pendingTimeoutMs))
            pendingPct = -1;
    }

    Timer { id: debounce; interval: ctl.debounceMs; onTriggered: ctl._flush() }
    Timer { id: throttle; interval: ctl.debounceMs; onTriggered: ctl._flush() }
    Timer {
        id: expiry
        interval: ctl.pendingTimeoutMs
        onTriggered: {
            if (debounce.running || throttle.running || ctl._dirty) {
                restart();
                return;
            }
            ctl.pendingPct = -1;
        }
    }
}
