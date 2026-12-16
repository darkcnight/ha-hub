import QtQuick
import org.kde.kirigami as Kirigami
import "doorbell.js" as Door
import "../theme"

// The live picture: snapshots straight away, replaced by video once its first frame is
// on screen. Works through the list from Door.sourcePlan() and never goes back up it
// during one viewing, so a broken stream cannot cause a reconnect storm.
// Nothing is fetched or shown while `active` is false or privacy is on.
Rectangle {
    id: view

    property var controller: null
    property bool active: false
    // The "Snapshots" / "Live" label in the corner.
    property bool showBadge: true

    readonly property bool privacy: !controller || controller.privacy
    readonly property bool live: active && !privacy && controller.configured && controller.connected
    // "", "direct", "hls" or "snapshots": what is on screen now.
    readonly property string showing: !live ? ""
        : (video && video.hasFrame) ? _source
        : snap.hasPicture ? "snapshots" : ""
    readonly property bool streamHasAudio: !!video && video.hasFrame && video.hasAudio
    readonly property bool videoAvailable: videoLoader.status !== Loader.Error
    // Width over height of the picture, for the parent to size itself.
    readonly property real aspect: {
        var s = (video && video.hasFrame) ? video.videoSize : snap.pictureSize;
        return s.width > 0 && s.height > 0 ? s.width / s.height : 16 / 9;
    }
    property string note: ""

    property var _plan: []
    property int _step: -1
    property string _source: ""
    property int _retries: 0
    property bool _played: false
    property int _lastFrames: 0
    property int _request: 0
    readonly property var video: videoLoader.item

    function tr(text) {
        return typeof i18n === "function" ? i18n(text) : text;
    }

    color: "black"
    // Retro: nearly square, so the picture's own square corners stay under the outline.
    radius: Skin.retro ? 3 : Kirigami.Units.smallSpacing * 2
    clip: true

    function _start() {
        _stopVideo();
        if (!live) {
            snap.clear();
            return;
        }
        _plan = Door.sourcePlan(controller.streamMode, controller.streamUrl, controller.haMethod);
        _step = -1;
        note = "";
        _advance();
    }

    function _stopVideo() {
        firstFrame.stop();
        stall.stop();
        retry.stop();
        _request++;
        _source = "";
        _retries = 0;
        _played = false;
        if (video) video.stop();
    }

    function _advance() {
        if (!live) return;
        _step++;
        _retries = 0;
        _played = false;
        _source = _step < _plan.length ? _plan[_step] : "snapshots";
        _open();
    }

    function _open() {
        firstFrame.stop();
        stall.stop();
        if (!live || _source === "snapshots") return;
        if (!video) {
            // Still loading: onLoaded opens it. Qt Multimedia missing: snapshots only.
            if (videoLoader.status === Loader.Error) _source = "snapshots";
            return;
        }
        if (_source === "direct") {
            firstFrame.interval = 10000;
            firstFrame.restart();
            video.play(Door.cleanId(controller.streamUrl), true);
            return;
        }
        // "hls": ask Home Assistant for a stream address, valid for this viewing only.
        var ha = controller.haManager;
        if (!ha || typeof ha.registerStatsHandler !== "function" || typeof ha.safeSend !== "function") {
            _advance();
            return;
        }
        var request = ++_request;
        firstFrame.interval = 25000;
        firstFrame.restart();
        var id = ha.getNextMessageId();
        ha.registerStatsHandler(id, function (result) {
            if (request !== view._request || !view.live || view._source !== "hls") return;
            var url = result && result.url ? Door.absoluteUrl(view.controller.baseUrl, result.url) : "";
            if (!url) {
                view._failed("no stream");
                return;
            }
            if (view.video) view.video.play(url, false);
        });
        ha.safeSend(JSON.stringify({ id: id, type: "camera/stream",
            entity_id: Door.cleanId(controller.cameraEntity), format: "hls" }));
    }

    function _failed(why) {
        if (!live || _source === "snapshots" || _source === "") return;
        firstFrame.stop();
        stall.stop();
        _request++;
        if (video) video.stop();
        var delay = _played ? Door.retryDelayMs(_retries) : -1;
        if (delay >= 0) {
            // It was playing and dropped: try the same source again, a couple of times.
            _retries++;
            retry.interval = delay;
            retry.restart();
            return;
        }
        if (_source === "direct") note = tr("Direct stream failed");
        _advance();
    }

    onLiveChanged: _start()
    Component.onCompleted: _start()
    Component.onDestruction: if (video) video.stop()

    Connections {
        target: view.controller
        enabled: view.live
        function onStreamModeChanged() { view._start(); }
        function onStreamUrlChanged() { view._start(); }
        function onHaMethodChanged() { view._start(); }
        function onCameraEntityChanged() { view._start(); }
    }

    // No picture within the time allowed: this source does not work.
    Timer { id: firstFrame; onTriggered: view._failed("timeout") }
    Timer { id: retry; onTriggered: view._open() }
    // Playing but the picture froze.
    Timer {
        id: stall
        interval: 8000
        repeat: true
        onTriggered: {
            var n = view.video ? view.video.frames : 0;
            if (n === view._lastFrames) view._failed("stalled");
            view._lastFrames = n;
        }
    }

    SnapshotView {
        id: snap
        anchors.fill: parent
        // Runs until video has a frame, and for good when the plan is down to snapshots.
        running: view.live && !(view.video && view.video.hasFrame)
        visible: view.live && !(view.video && view.video.hasFrame)
        urlFor: function (tick) {
            return view.controller ? Door.pictureUrl(view.controller.baseUrl, view.controller.cameraObj, tick) : "";
        }
    }

    Loader {
        id: videoLoader
        anchors.fill: parent
        // Created only while watching, with a plan that wants video. Destroyed after.
        active: view.live && (view.controller.streamMode === Door.MODE_DIRECT || view.controller.haMethod === Door.HA_STREAM)
        source: "VideoLayer.qml"
        onStatusChanged: if (status === Loader.Error && view._source !== "") view._source = "snapshots"
        onLoaded: {
            item.audible = Qt.binding(function () { return !!view.controller && view.controller.sound; });
            if (view._source === "direct" || view._source === "hls") view._open();
        }
    }

    Connections {
        target: view.video
        function onFailed(why) { view._failed(why); }
        function onHasFrameChanged() {
            if (!view.video || !view.video.hasFrame) return;
            firstFrame.stop();
            view._played = true;
            view._retries = 0;
            view._lastFrames = view.video.frames;
            stall.restart();
        }
    }

    // Privacy, or nothing to show yet.
    Column {
        anchors.centerIn: parent
        width: parent.width - Kirigami.Units.gridUnit * 2
        spacing: Kirigami.Units.smallSpacing
        visible: view.showing === ""

        Kirigami.Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Kirigami.Units.iconSizes.medium
            height: width
            source: view.privacy && view.controller ? "view-private" : "camera-web-symbolic"
            color: "#ffffff"
            opacity: 0.7
        }
        Text {
            objectName: "placeholderText"
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: "#ffffff"
            opacity: 0.8
            FontRole { family: Skin.uiFamily }
            text: !view.controller || !view.controller.configured ? view.tr("No camera is set. Choose one in the widget settings, under Doorbell.")
                : view.controller.privacy ? view.tr("Privacy mode is on")
                : !view.controller.connected ? view.tr("Home Assistant is not connected")
                : view.active ? view.tr("Loading…") : ""
        }
    }

    // What you are looking at, and whether the fast route failed.
    Rectangle {
        objectName: "sourceBadge"
        visible: view.showBadge && view.showing !== ""
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: Kirigami.Units.smallSpacing
        // Retro: a small outlined label, like the keys.
        radius: Skin.retro ? 4 : height / 2
        color: Skin.retro ? Skin.win : Qt.rgba(0, 0, 0, 0.55)
        border.width: Skin.retro ? Skin.borderWidth : 0
        border.color: Skin.line
        width: badgeText.implicitWidth + Kirigami.Units.smallSpacing * 3
        height: badgeText.implicitHeight + Kirigami.Units.smallSpacing

        Text {
            id: badgeText
            anchors.centerIn: parent
            color: Skin.retro ? Skin.line : "#ffffff"
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            FontRole {}
            text: {
                var what = view.showing === "direct" ? view.tr("Live")
                    : view.showing === "hls" ? view.tr("Live through Home Assistant (delayed)")
                    : view.tr("Snapshots");
                return view.note.length > 0 && view.showing !== "direct" ? view.note + " • " + what : what;
            }
        }
    }

    // Retro: the picture gets the same dark outline as the keys. Nothing in Default.
    Rectangle {
        objectName: "retroOutline"
        visible: Skin.retro
        anchors.fill: parent
        z: 10
        radius: view.radius
        color: "transparent"
        border.width: Skin.borderWidth
        border.color: Skin.line
    }
}
