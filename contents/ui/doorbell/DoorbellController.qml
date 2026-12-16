import QtQuick
import "doorbell.js" as Door

// Decides when the doorbell pop-up should be on screen. No video, no windows and no
// Plasma imports here, so the tests can load it. Everything comes from settings.
Item {
    id: ctl
    visible: false

    property var haManager: null

    // Settings.
    property string cameraEntity: ""
    property string personEntity: ""
    property string visitorEntity: ""
    property string privacyEntity: ""
    property string imageEntity: ""
    property bool popupEnabled: false
    property int closeDelay: 10          // seconds after the sensors clear
    property int streamMode: Door.MODE_HA
    property string streamUrl: ""
    property int haMethod: Door.HA_SNAPSHOTS
    property bool sound: false

    // Set from outside (FullscreenWatcher).
    property bool fullscreenActive: false

    signal soundToggleRequested(bool on)
    // Once per visit, when the pop-up first appears and sound is on.
    signal chimeRequested()

    readonly property int revision: haManager ? haManager.entitiesRevision : 0
    readonly property bool connected: !!haManager && haManager.isConnected === true
    readonly property bool configured: Door.cleanId(cameraEntity).length > 0

    function entity(id) {
        var rev = ctl.revision;
        var clean = Door.cleanId(id);
        return haManager && clean.length > 0 ? haManager.getEntity(clean) : null;
    }

    readonly property var cameraObj: entity(cameraEntity)
    readonly property var imageObj: entity(imageEntity)
    readonly property bool privacy: Door.isOn(entity(privacyEntity))
    readonly property bool visitorOn: connected && Door.isOn(entity(visitorEntity))
    readonly property bool personOn: connected && Door.isOn(entity(personEntity))
    // Someone is at the door right now.
    readonly property bool presence: visitorOn || personOn

    readonly property string baseUrl: haManager ? Door.baseUrl(haManager.useSsl, haManager.host, haManager.port) : ""

    // One visit: starts when a sensor turns on, ends closeDelay seconds after both are off.
    // A sensor flickering off and on inside that time is still the same visit, so a
    // dismissed pop-up stays away until the visit is really over.
    property bool eventActive: false
    property bool dismissed: false
    property bool rang: false
    property bool _announced: false

    readonly property bool popupWanted: Door.popupWanted({
        enabled: popupEnabled, configured: configured, eventActive: eventActive,
        dismissed: dismissed, privacy: privacy, fullscreen: fullscreenActive })

    function dismiss() {
        if (eventActive) dismissed = true;
    }

    function _sync() {
        if (presence) {
            closeTimer.stop();
            if (!eventActive) {
                dismissed = false;
                rang = false;
                _announced = false;
                eventActive = true;
            }
            if (visitorOn) rang = true;
        } else if (eventActive && !closeTimer.running) {
            closeTimer.restart();
        }
    }

    onPresenceChanged: _sync()
    onVisitorOnChanged: _sync()
    // Privacy closes the pop-up for the rest of this visit, even if it ends first.
    onPrivacyChanged: if (privacy) dismiss()
    onPopupWantedChanged: {
        if (!popupWanted || _announced) return;
        _announced = true;
        if (sound) chimeRequested();
    }
    Component.onCompleted: _sync()

    Timer {
        id: closeTimer
        interval: Math.max(0, ctl.closeDelay) * 1000
        onTriggered: {
            ctl.eventActive = false;
            ctl.dismissed = false;
            ctl.rang = false;
        }
    }
}
