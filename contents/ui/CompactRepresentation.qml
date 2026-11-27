import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import "frosted/brightness.js" as Bright

Item {
    id: compactRoot

    property var haManager: null
    signal clicked()

    readonly property bool isOnline: haManager && haManager.isConnected

    readonly property bool anyLightOn: {
        var rev = haManager ? haManager.entitiesRevision : 0;
        if (!isOnline) return false;
        var ha = haManager;
        return Bright.anyLightOn(Bright.parseFavourites(Plasmoid.configuration.favoriteEntities),
                                 function (id) { return ha.getEntity(id); });
    }

    readonly property real sideLength: {
        if (!parent) return Kirigami.Units.iconSizes.medium;
        var pWidth = parent.width > 0 ? parent.width : Kirigami.Units.iconSizes.medium;
        var pHeight = parent.height > 0 ? parent.height : Kirigami.Units.iconSizes.medium;
        return Math.min(pWidth, pHeight);
    }

    Layout.preferredWidth: sideLength
    Layout.preferredHeight: sideLength
    Layout.minimumWidth: Kirigami.Units.iconSizes.small
    Layout.minimumHeight: Kirigami.Units.iconSizes.small

    // House outline in the theme text colour; the window glows amber while any
    // favourite light is on, and the whole icon dims when Home Assistant is offline.
    Item {
        anchors.centerIn: parent
        width: Kirigami.Units.iconSizes.roundedIconSize(compactRoot.sideLength * 0.8)
        height: width
        opacity: compactRoot.isOnline ? 1.0 : 0.45

        Kirigami.Icon {
            anchors.fill: parent
            source: Qt.resolvedUrl("../icons/home-outline.svg")
            isMask: true
            color: Kirigami.Theme.textColor
        }

        Kirigami.Icon {
            anchors.fill: parent
            visible: compactRoot.isOnline
            source: Qt.resolvedUrl("../icons/home-window.svg")
            isMask: true
            color: compactRoot.anyLightOn ? Bright.AMBER : Kirigami.Theme.textColor
            opacity: compactRoot.anyLightOn ? 1.0 : 0.35
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: compactRoot.clicked()
    }
}
