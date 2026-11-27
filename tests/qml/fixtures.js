// The Alex Bedroom favourites, in the order the widget stores them.
var BEDROOM_FAVOURITES = JSON.stringify([
    "light.alex_bedroom_lights", "light.alex_bedroom_downlights", "light.alex_bedroom_led_strip_01",
    "script.alex_bedroom_reset_default", "input_boolean.doorbell_notify_alex",
    "input_boolean.privacy_alex", "script.alex_bedroom_sunrise"
]);

function bedroom(ha) {
    var modes = ["color_temp", "xy"];
    ha.reset();
    ha.setEntity("light.alex_bedroom_lights", "on", { friendly_name: "Alex Bedroom Lights", brightness: 26, supported_color_modes: modes });
    ha.setEntity("light.alex_bedroom_downlights", "on", { friendly_name: "Alex Bedroom Downlights", brightness: 64, supported_color_modes: modes });
    ha.setEntity("light.alex_bedroom_led_strip_01", "off", { friendly_name: "Alex Bedroom LED Strip 01", supported_color_modes: modes });
    ha.setEntity("script.alex_bedroom_reset_default", "off", { friendly_name: "Alex Bedroom - Reset to Default" });
    ha.setEntity("input_boolean.doorbell_notify_alex", "on", { friendly_name: "Doorbell Notify Alex" });
    ha.setEntity("input_boolean.privacy_alex", "off", { friendly_name: "Privacy Alex" });
    ha.setEntity("script.alex_bedroom_sunrise", "off", { friendly_name: "Alex Bedroom - Sunrise" });
}

// Study fan (6 RF speeds, at speed 3) and its stateless light button.
function studyFan(ha) {
    ha.setEntity("fan.study_fan", "on", { friendly_name: "Study Fan", percentage: 50, percentage_step: 16.666666666666668 });
    ha.setEntity("button.study_fan_light", "2026-10-13T14:26:22+00:00", { friendly_name: "Study Fan Light" });
}

// The panel's favourites as Alex arranged them (2026-10-14), study fan included.
var PANEL_FAVOURITES = JSON.stringify([
    "light.alex_bedroom_lights", "light.alex_bedroom_downlights", "light.alex_bedroom_led_strip_01",
    "fan.study_fan", "button.study_fan_light",
    "script.alex_bedroom_sunrise", "input_boolean.privacy_alex",
    "script.alex_bedroom_reset_default", "input_boolean.doorbell_notify_alex"
]);
