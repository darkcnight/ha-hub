import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import "../../contents/ui" as Ui
import "../../tests/qml" as Mock

// Renders the real popup (FullRepresentation) with made-up entities in a chosen appearance
// and saves a PNG. No Home Assistant needed; service calls go to the mock and are dropped.
// Run (no window appears):
//   QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=kde /usr/lib/qt6/bin/qml appearance.qml -- <appearance 0|1> <style 1|2> <view> <out.png>
// view: - (main view), an entity id (its detail page), wizard (sign-in view), empty (no favourites),
//   door-main (main view with the door camera button), door-main-active (someone at the door),
//   door-page (the door camera page) or door-popup (the doorbell pop-up window).
// The door camera picture is the drawing in mock-door.svg; nothing is fetched.
// The theme and doorbell parts are loaded by name only when asked for, so this same file
// also runs against an older copy of the widget for before/after comparisons.
Window {
    id: win
    readonly property var args: Qt.application.arguments
    readonly property int appearance: Number(args[args.length - 4]) || 0
    readonly property int style: Number(args[args.length - 3]) || 2
    readonly property string detail: args[args.length - 2] === "-" ? "" : args[args.length - 2]
    readonly property string out: args[args.length - 1]

    // i18n only exists inside plasmashell.
    function i18n(text, a, b) {
        return String(text).replace("%1", a === undefined ? "" : a).replace("%2", b === undefined ? "" : b);
    }

    width: popup.width + Kirigami.Units.gridUnit * 2
    height: popup.height + Kirigami.Units.gridUnit * 2
    visible: true
    color: "transparent"
    title: "HA-Hub appearance demo"

    Mock.MockHaManager {
        id: ha
        property string serverName: "Home"
        property string connectionStatus: "Connected"
        property string host: "example.local"
        property int port: 8123
        property var entityToDeviceMap: ({})
        property var entityToAreaMap: ({})
        property var deviceToEntitiesMap: ({})
        property var entityRegistryMap: ({})
        property var areasList: []
        function getDeviceRaw(id) { return null; }
        function sendCommand() { return -1; }
    }

    readonly property var favourites: [
        "light.alex_bedroom_lights", "light.alex_bedroom_downlights", "light.alex_bedroom_led_strip",
        "light.alex_bedroom_bedside_lamp", "fan.alex_study_fan", "button.alex_study_fan_light",
        "climate.alex_bedroom_aircon", "script.alex_bedroom_sunrise", "input_boolean.privacy_alex",
        "script.alex_bedroom_reset_default", "input_boolean.doorbell_notify_alex", "switch.alex_desk_plug"
    ]

    readonly property bool door: detail.indexOf("door-") === 0
    property var doorCtl: null
    property var doorPopup: null

    function make(file, parent, props) {
        var c = Qt.createComponent(Qt.resolvedUrl(file));
        if (c.status !== Component.Ready) {
            console.warn(c.errorString());
            return null;
        }
        return c.createObject(parent, props || {});
    }

    // The picture area asks for a snapshot address; hand it the drawing instead.
    function mockPicture(item) {
        if (!item) return;
        if (item.urlFor !== undefined && item.pictureSize !== undefined) {
            item.urlFor = function (tick) { return Qt.resolvedUrl("mock-door.svg"); };
            item._next();
            return;
        }
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) mockPicture(kids[i]);
    }

    function setUpDoor() {
        ha.setEntity("camera.front_door", "idle", { friendly_name: "Front Door", entity_picture: "" });
        ha.setEntity("binary_sensor.front_door_person", win.detail === "door-main" ? "off" : "on", {});
        ha.setEntity("binary_sensor.front_door_button", "off", {});
        doorCtl = make("../../contents/ui/doorbell/DoorbellController.qml", win.contentItem, {
            haManager: ha, cameraEntity: "camera.front_door", personEntity: "binary_sensor.front_door_person",
            visitorEntity: "binary_sensor.front_door_button", popupEnabled: win.detail === "door-popup", closeDelay: 0 });
        // Four round buttons plus the door camera button.
        full.favoriteEntities = JSON.stringify(win.favourites.filter(function (id) { return id !== "switch.alex_desk_plug"; }));
        full.doorbell = doorCtl;
        full.doorbellButton = true;
        if (win.detail === "door-page") {
            full.doorbellPageOpen = true;
            mockTimer.target = full;
        } else if (win.detail === "door-popup") {
            doorPopup = make("../../contents/ui/doorbell/DoorbellPopup.qml", null, { controller: doorCtl, popupWidth: 420, shown: true });
            mockTimer.target = doorPopup.contentItem;
        }
    }

    Timer {
        id: mockTimer
        property var target: null
        interval: 300
        running: target !== null
        onTriggered: win.mockPicture(target)
    }

    Component.onCompleted: {
        if (win.appearance !== 0) {
            Qt.createQmlObject('import QtQuick; import "../../contents/ui/theme" as Theme; '
                + 'QtObject { Component.onCompleted: Theme.Skin.appearance = ' + win.appearance + ' }',
                win, Qt.resolvedUrl("appearance-skin.qml"));
        }
        var modes = ["color_temp", "xy"];
        ha.setEntity("person.alex", "home", { friendly_name: "Alex" });
        ha.setEntity("light.alex_bedroom_lights", "on", { friendly_name: "Alex Bedroom Lights", brightness: 153, supported_color_modes: modes, color_temp_kelvin: 3000, min_color_temp_kelvin: 2200, max_color_temp_kelvin: 6500, effect_list: ["blink", "colorloop"] });
        ha.setEntity("light.alex_bedroom_downlights", "on", { friendly_name: "Alex Bedroom Downlights", brightness: 204, supported_color_modes: modes, color_temp_kelvin: 3000 });
        ha.setEntity("light.alex_bedroom_led_strip", "off", { friendly_name: "Alex Bedroom LED Strip", supported_color_modes: modes });
        ha.setEntity("light.alex_bedroom_bedside_lamp", "unavailable", { friendly_name: "Alex Bedroom Bedside Lamp", supported_color_modes: modes });
        ha.setEntity("fan.alex_study_fan", "on", { friendly_name: "Alex Study Fan", percentage: 50, percentage_step: 16.666666666666668 });
        ha.setEntity("button.alex_study_fan_light", "2026-11-27T10:00:00+00:00", { friendly_name: "Alex Study Fan Light" });
        ha.setEntity("climate.alex_bedroom_aircon", "cool", { friendly_name: "Alex Bedroom Aircon", temperature: 24, current_temperature: 27,
            min_temp: 16, max_temp: 31, target_temp_step: 1, hvac_modes: ["off", "cool", "dry", "fan_only"], fan_modes: ["auto", "low", "high"], fan_mode: "auto" });
        ha.setEntity("script.alex_bedroom_sunrise", "off", { friendly_name: "Alex Bedroom - Sunrise" });
        ha.setEntity("input_boolean.privacy_alex", "off", { friendly_name: "Privacy Alex" });
        ha.setEntity("script.alex_bedroom_reset_default", "off", { friendly_name: "Alex Bedroom - Reset to Default" });
        ha.setEntity("input_boolean.doorbell_notify_alex", "on", { friendly_name: "Doorbell Notify Alex" });
        ha.setEntity("switch.alex_desk_plug", "unavailable", { friendly_name: "Alex Desk Plug" });
        if (win.detail === "wizard") {          // not connected, nothing loaded: the sign-in view
            ha.reset();
            ha.isConnected = false;
        } else if (win.detail === "empty") {    // connected, no favourites yet
            full.favoriteEntities = "[]";
        } else if (win.door) {
            setUpDoor();
        } else {
            full.activeDetailEntityId = win.detail;
        }
        shot.start();
    }

    // Stand-in for the desktop behind the popup.
    Rectangle {
        id: stage
        width: popup.width + Kirigami.Units.gridUnit * 2
        height: popup.height + Kirigami.Units.gridUnit * 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#2b3a55" }
            GradientStop { position: 0.55; color: "#3b2f4f" }
            GradientStop { position: 1.0; color: "#1f4a4a" }
        }
    }

    // The popup: the Plasma dialog background (a translucent dark style is assumed).
    Rectangle {
        id: popup
        parent: stage
        anchors.centerIn: parent
        width: Math.round(Kirigami.Units.gridUnit * 22) + 12
        height: Math.round(Kirigami.Units.gridUnit * 29) + 12
        radius: Kirigami.Units.gridUnit * 0.6
        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.62)
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.12)

        Ui.FullRepresentation {
            id: full
            anchors.fill: parent
            anchors.margins: 6
            haManager: ha
            favoriteEntities: JSON.stringify(win.favourites)
            layoutStyle: win.style
            greetPerson: "person.alex"
        }
    }

    Timer {
        id: shot
        interval: 1800
        // The stage item is grabbed, not the window, so a window manager that resizes the
        // window cannot crop the picture.
        onTriggered: (win.doorPopup ? win.doorPopup.contentItem : stage).grabToImage(function (result) {
            result.saveToFile(win.out);
            console.log("saved", win.out);
            Qt.quit();
        }, win.doorPopup ? Qt.size(win.doorPopup.width * 2, win.doorPopup.height * 2) : Qt.size(stage.width * 2, stage.height * 2))
    }
}
