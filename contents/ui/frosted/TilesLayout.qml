import QtQuick
import org.kde.kirigami as Kirigami
import "brightness.js" as Bright

// Home-app style grid: lights three to a row, a full-width tile per fan, then
// toggles and actions as round icon-only buttons, four to a row, in favourites order.
Flow {
    id: tiles
    objectName: "tilesLayout"

    property var haManager: null
    property var groups: ({})
    property var labels: ({})
    property var strings: ({})
    property var order: Bright.TILE_SECTIONS
    signal detailsRequested(string entityId)

    function widthFor(cols) {
        return Math.floor((width - (cols - 1) * spacing) / cols);
    }

    spacing: Kirigami.Units.smallSpacing * 1.5

    Repeater {
        model: Bright.tileModel(tiles.groups, tiles.order)

        delegate: Loader {
            required property var modelData
            width: tiles.widthFor(modelData.cols)
            sourceComponent: modelData.kind === "fan" ? fanComp : modelData.kind === "climate" ? climateComp
                : modelData.kind === "round" ? roundComp : tileComp

            Component {
                id: tileComp
                GlassTile {
                    haManager: tiles.haManager
                    entityId: modelData.entityId
                    compact: modelData.cols >= 3
                    label: tiles.labels[modelData.entityId] || ""
                    strings: tiles.strings
                    onDetailsRequested: function (id) { tiles.detailsRequested(id); }
                }
            }

            Component {
                id: roundComp
                RoundButton {
                    haManager: tiles.haManager
                    entityId: modelData.entityId
                    label: tiles.labels[modelData.entityId] || ""
                    strings: tiles.strings
                    showCaption: false
                    onDetailsRequested: function (id) { tiles.detailsRequested(id); }
                }
            }

            Component {
                id: climateComp
                ClimateTile {
                    haManager: tiles.haManager
                    entityId: modelData.entityId
                    label: tiles.labels[modelData.entityId] || ""
                    strings: tiles.strings
                    onDetailsRequested: function (id) { tiles.detailsRequested(id); }
                }
            }

            Component {
                id: fanComp
                FanTile {
                    haManager: tiles.haManager
                    entityId: modelData.entityId
                    lightId: modelData.lightId
                    label: tiles.labels[modelData.entityId] || ""
                    strings: tiles.strings
                    onDetailsRequested: function (id) { tiles.detailsRequested(id); }
                }
            }
        }
    }
}
