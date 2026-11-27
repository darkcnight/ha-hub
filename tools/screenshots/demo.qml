import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../../contents/ui/frosted" as Frosted
import "../../tests/qml" as Mock

// Renders the frosted popup with made-up entities and saves a PNG, for the README.
// Run: tools/screenshots/make.sh   (or: qml demo.qml -- <style 1|2> <out.png>)
Window {
    id: win
    readonly property var args: Qt.application.arguments
    readonly property int style: Number(args[args.length - 2]) || 2
    readonly property string out: args[args.length - 1]

    width: popup.width + Kirigami.Units.gridUnit * 4
    height: popup.height + Kirigami.Units.gridUnit * 4
    visible: true
    color: "transparent"
    title: "HA-Hub demo"

    Mock.MockHaManager { id: ha }

    readonly property var favourites: [
        "light.alex_bedroom_lights", "light.alex_bedroom_downlights", "light.alex_bedroom_led_strip",
        "light.alex_bedroom_bedside_lamp", "fan.alex_study_fan", "button.alex_study_fan_light",
        "climate.alex_bedroom_aircon", "script.alex_bedroom_sunrise", "input_boolean.privacy_alex",
        "script.alex_bedroom_reset_default", "input_boolean.doorbell_notify_alex"
    ]

    Component.onCompleted: {
        var modes = ["color_temp", "xy"];
        ha.setEntity("light.alex_bedroom_lights", "on", { friendly_name: "Alex Bedroom Lights", brightness: 153, supported_color_modes: modes, color_temp_kelvin: 3000 });
        ha.setEntity("light.alex_bedroom_downlights", "on", { friendly_name: "Alex Bedroom Downlights", brightness: 204, supported_color_modes: modes, color_temp_kelvin: 3000 });
        ha.setEntity("light.alex_bedroom_led_strip", "on", { friendly_name: "Alex Bedroom LED Strip", brightness: 90, supported_color_modes: modes, hs_color: [265, 70] });
        ha.setEntity("light.alex_bedroom_bedside_lamp", "off", { friendly_name: "Alex Bedroom Bedside Lamp", supported_color_modes: modes });
        ha.setEntity("fan.alex_study_fan", "on", { friendly_name: "Alex Study Fan", percentage: 50, percentage_step: 16.666666666666668 });
        ha.setEntity("button.alex_study_fan_light", "2026-11-27T10:00:00+00:00", { friendly_name: "Alex Study Fan Light" });
        ha.setEntity("climate.alex_bedroom_aircon", "cool", { friendly_name: "Alex Bedroom Aircon", temperature: 24, current_temperature: 27,
            min_temp: 16, max_temp: 31, target_temp_step: 1, hvac_modes: ["off", "cool", "dry", "fan_only"] });
        ha.setEntity("script.alex_bedroom_sunrise", "off", { friendly_name: "Alex Bedroom - Sunrise" });
        ha.setEntity("input_boolean.privacy_alex", "off", { friendly_name: "Privacy Alex" });
        ha.setEntity("script.alex_bedroom_reset_default", "off", { friendly_name: "Alex Bedroom - Reset to Default" });
        ha.setEntity("input_boolean.doorbell_notify_alex", "on", { friendly_name: "Doorbell Notify Alex" });
        shot.start();
    }

    // Stand-in for the desktop behind the popup: soft colour fields, so the glass shows.
    Rectangle {
        anchors.fill: parent
        radius: Kirigami.Units.gridUnit
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#2b3a55" }
            GradientStop { position: 0.55; color: "#3b2f4f" }
            GradientStop { position: 1.0; color: "#1f4a4a" }
        }
    }

    // The popup: the Plasma dialog background at Ant-Dark Frost's 0.42 opacity.
    Rectangle {
        id: popup
        anchors.centerIn: parent
        width: Math.round(Kirigami.Units.gridUnit * 22)
        height: Math.round(Kirigami.Units.gridUnit * (win.style === 1 ? 31 : 28.5))
        radius: Kirigami.Units.gridUnit * 0.6
        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.62)
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.12)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing * 1.5
            spacing: Kirigami.Units.smallSpacing

            Frosted.FrostedHeader {
                Layout.fillWidth: true
                greeting: "Good evening, Alex"
                subtitle: "Home Assistant • Connected"
                connected: true
            }

            Frosted.FrostedView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                haManager: ha
                favoriteEntities: JSON.stringify(win.favourites)
                layoutStyle: win.style
            }
        }
    }

    Timer {
        id: shot
        interval: 1500
        onTriggered: win.contentItem.grabToImage(function (result) {
            result.saveToFile(win.out);
            console.log("saved", win.out, result.image.width + "x" + result.image.height);
            Qt.quit();
        }, Qt.size(win.width * 2, win.height * 2))
    }
}
