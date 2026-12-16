import QtQuick

// Shows a camera's still picture and keeps fetching the next one as soon as the last
// has arrived. Two images take turns so the picture never blanks between loads.
// One request at a time: a slow or failing server is asked less often, never more.
Item {
    id: snap

    // Function (tick) -> url, or "" for nothing to show.
    property var urlFor: null
    property bool running: false
    property int minInterval: 150        // ms between pictures
    property int errorInterval: 3000     // ms to wait after a failed load

    readonly property bool hasPicture: front !== null && front.status === Image.Ready
    readonly property size pictureSize: hasPicture ? front.sourceSize : Qt.size(0, 0)
    property int loaded: 0
    property int failed: 0

    property Image front: null
    property Image _loading: null
    property int _tick: 0

    function _next() {
        if (!running || !urlFor) return;
        var url = urlFor(++_tick);
        if (!url) {
            pace.interval = errorInterval;
            pace.restart();
            return;
        }
        var target = (front === a) ? b : a;
        _loading = target;
        if (target.source.toString() === url) target.source = "";
        target.source = url;
    }

    function _done(img) {
        if (img !== _loading) return;
        _loading = null;
        if (img.status === Image.Ready) {
            front = img;
            loaded++;
            pace.interval = minInterval;
        } else {
            failed++;
            pace.interval = errorInterval;
        }
        if (running) pace.restart();
    }

    function clear() {
        pace.stop();
        _loading = null;
        front = null;
        a.source = "";
        b.source = "";
    }

    onRunningChanged: {
        if (running) {
            if (_loading === null) _next();
        } else {
            pace.stop();
            _loading = null;
        }
    }
    Component.onCompleted: if (running) _next()

    Timer { id: pace; onTriggered: snap._next() }

    Image {
        id: a
        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        cache: false
        visible: snap.front === a
        onStatusChanged: if (status === Image.Ready || status === Image.Error) snap._done(a)
    }
    Image {
        id: b
        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        cache: false
        visible: snap.front === b
        onStatusChanged: if (status === Image.Ready || status === Image.Error) snap._done(b)
    }
}
