import QtQuick
import QtMultimedia

// Short two-note chime. Loaded through a Loader, and only when sound is switched on.
Item {
    function play() {
        effect.play();
    }

    SoundEffect {
        id: effect
        source: Qt.resolvedUrl("../../sounds/doorbell-chime.wav")
        volume: 0.8
    }
}
