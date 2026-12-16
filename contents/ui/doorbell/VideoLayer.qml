import QtQuick
import QtMultimedia

// The only file that touches Qt Multimedia for video. DoorbellView loads it through a
// Loader, so a system without the module still gets snapshots. It plays one address
// when told to and reports what happened; all retry decisions are made by the caller.
Item {
    id: layer

    property bool audible: false
    readonly property bool hasFrame: frames > 0
    readonly property bool hasAudio: player.hasAudio
    readonly property size videoSize: hasFrame ? Qt.size(out.sourceRect.width, out.sourceRect.height) : Qt.size(0, 0)
    property int frames: 0
    property bool lowLatency: false

    // Emitted once per play() at most.
    signal failed(string why)

    property bool _armed: false
    // Set once the current address has loaded. A frame that arrives before that is the
    // player clearing the previous picture, not video.
    property bool _ready: false

    function play(url, lowDelay) {
        stop();
        frames = 0;
        _ready = false;
        _armed = true;
        lowLatency = !!lowDelay;
        try {
            // Qt 6.10+: ask the backend not to buffer live streams. Older Qt: ignored.
            if (player.playbackOptions !== undefined) {
                var opts = player.playbackOptions;
                opts.playbackIntent = lowLatency ? 1 : 0;   // LowLatencyStreaming : Playback
                player.playbackOptions = opts;
            }
        } catch (e) {
        }
        player.source = url;
        player.play();
    }

    function stop() {
        _armed = false;
        _ready = false;
        if (player.playbackState !== MediaPlayer.StoppedState) player.stop();
        if (player.source.toString().length > 0) player.source = "";
        frames = 0;
    }

    function _fail(why) {
        if (!_armed) return;
        _armed = false;
        Qt.callLater(layer.failed, why);
    }

    Component.onDestruction: {
        _armed = false;
        player.stop();
    }

    MediaPlayer {
        id: player
        videoOutput: out
        // No audio device is opened at all while sound is off.
        audioOutput: layer.audible ? audio : null
        onErrorOccurred: function (error, errorString) { layer._fail("error"); }
        onMediaStatusChanged: {
            if (mediaStatus === MediaPlayer.LoadedMedia || mediaStatus === MediaPlayer.BufferingMedia
                    || mediaStatus === MediaPlayer.BufferedMedia) layer._ready = layer._armed;
            else if (mediaStatus === MediaPlayer.InvalidMedia) layer._fail("invalid");
            else if (mediaStatus === MediaPlayer.EndOfMedia) layer._fail("ended");
        }
    }

    AudioOutput { id: audio }

    VideoOutput {
        id: out
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectFit
        visible: layer.hasFrame
    }

    Connections {
        target: out.videoSink
        function onVideoFrameChanged() { if (layer._armed && layer._ready) layer.frames++; }
    }
}
