const test = require("node:test");
const assert = require("node:assert/strict");
const B = require("../../contents/ui/frosted/brightness.js");

test("parseFavourites reads a JSON array, cleans and de-duplicates ids", () => {
    assert.deepEqual(B.parseFavourites('["light.a", " \'light.b\' ", "light.a"]'), ["light.a", "light.b"]);
});

test("parseFavourites falls back to comma lists and handles empty input", () => {
    assert.deepEqual(B.parseFavourites("light.a, script.b"), ["light.a", "script.b"]);
    assert.deepEqual(B.parseFavourites(""), []);
    assert.deepEqual(B.parseFavourites("[]"), []);
    assert.deepEqual(B.parseFavourites(undefined), []);
});

test("groupFor sorts domains into the five groups", () => {
    assert.equal(B.groupFor("light"), "lights");
    assert.equal(B.groupFor("fan"), "fans");
    for (const d of ["input_boolean", "switch"]) assert.equal(B.groupFor(d), "toggles");
    for (const d of ["script", "scene", "button", "input_button", "automation"]) assert.equal(B.groupFor(d), "actions");
    assert.equal(B.groupFor("sensor"), "other");
    assert.equal(B.groupFor(""), "other");
});

test("groupFavourites keeps favourites order within each group", () => {
    const g = B.groupFavourites(["script.s", "light.b", "sensor.t", "light.a", "input_boolean.p"]);
    assert.deepEqual(g, { lights: ["light.b", "light.a"], climate: [], fans: [], toggles: ["input_boolean.p"], actions: ["script.s"],
        other: ["sensor.t"], small: ["script.s", "input_boolean.p"], fanLights: {} });
});

test("groupFavourites attaches a <fan>_light favourite to its fan", () => {
    const g = B.groupFavourites(["fan.study_fan", "button.study_fan_light", "light.study_fan_light_x", "script.s", "fan.other"]);
    assert.deepEqual(g.fans, ["fan.study_fan", "fan.other"]);
    assert.deepEqual(g.fanLights, { "fan.study_fan": "button.study_fan_light" });
    assert.deepEqual(g.actions, ["script.s"]);
    assert.deepEqual(g.lights, ["light.study_fan_light_x"]);
});

test("tapCall maps each domain to its service", () => {
    assert.deepEqual(B.tapCall("light.a"), { domain: "light", service: "toggle" });
    assert.deepEqual(B.tapCall("input_boolean.p"), { domain: "homeassistant", service: "toggle" });
    assert.deepEqual(B.tapCall("fan.f"), { domain: "homeassistant", service: "toggle" });
    assert.deepEqual(B.tapCall("script.alex_bedroom_sunrise"), { domain: "script", service: "alex_bedroom_sunrise" });
    assert.deepEqual(B.tapCall("scene.movie"), { domain: "scene", service: "turn_on" });
    assert.deepEqual(B.tapCall("automation.x"), { domain: "automation", service: "trigger" });
    assert.deepEqual(B.tapCall("button.b"), { domain: "button", service: "press" });
    assert.deepEqual(B.tapCall("input_button.b"), { domain: "input_button", service: "press" });
    assert.equal(B.tapCall("sensor.t"), null);
});

test("stripAffixes removes shared leading words", () => {
    assert.deepEqual(
        B.stripAffixes(["Alex Bedroom Lights", "Alex Bedroom Downlights", "Alex Bedroom LED Strip 01"]),
        { labels: ["Lights", "Downlights", "LED Strip 01"], prefix: "Alex Bedroom" });
});

test("stripAffixes drops a dangling dash", () => {
    assert.deepEqual(
        B.stripAffixes(["Alex Bedroom - Reset to Default", "Alex Bedroom - Sunrise"]),
        { labels: ["Reset to Default", "Sunrise"], prefix: "Alex Bedroom" });
});

test("stripAffixes removes shared trailing words", () => {
    assert.deepEqual(B.stripAffixes(["Doorbell Notify Alex", "Privacy Alex"]),
        { labels: ["Doorbell Notify", "Privacy"], prefix: "" });
});

test("stripAffixes capitalises what is left", () => {
    assert.deepEqual(B.stripAffixes(["Room fan", "Room heater"]), { labels: ["Fan", "Heater"], prefix: "Room" });
});

test("stripAffixes always leaves at least one word and skips single names", () => {
    assert.deepEqual(B.stripAffixes(["Desk", "Desk Lamp"]), { labels: ["Desk", "Desk Lamp"], prefix: "" });
    assert.deepEqual(B.stripAffixes(["Alex Bedroom Lights"]), { labels: ["Alex Bedroom Lights"], prefix: "" });
    assert.deepEqual(B.stripAffixes([]), { labels: [], prefix: "" });
});

test("labelsByGroup labels every id and takes the title from the first stripped prefix", () => {
    const names = {
        "light.a": "Alex Bedroom Lights",
        "light.b": "Alex Bedroom Downlights",
        "input_boolean.p": "Privacy Alex",
        "sensor.t": "Temperature",
    };
    const r = B.labelsByGroup(B.groupFavourites(Object.keys(names)), (id) => names[id]);
    assert.deepEqual(r.labels, { "light.a": "Lights", "light.b": "Downlights", "input_boolean.p": "Privacy", "sensor.t": "Temperature" });
    assert.equal(r.title, "Alex Bedroom");
});

test("labelsByGroup trims the title from every label and labels fan lights", () => {
    const names = {
        "light.a": "Alex Bedroom Lights",
        "light.b": "Alex Bedroom Downlights",
        "input_boolean.d": "Doorbell Notify Alex",
        "script.r": "Alex Bedroom - Reset to Default",
        "fan.study_fan": "Study Fan",
        "button.study_fan_light": "Study Fan Light",
    };
    const r = B.labelsByGroup(B.groupFavourites(Object.keys(names)), (id) => names[id]);
    assert.deepEqual(r.labels, { "light.a": "Lights", "light.b": "Downlights", "input_boolean.d": "Doorbell Notify",
        "script.r": "Reset to Default", "fan.study_fan": "Study Fan", "button.study_fan_light": "Study Fan Light" });
});

test("stripTitle keeps at least one word and leaves unrelated names alone", () => {
    assert.equal(B.stripTitle("Alex", "Alex Bedroom"), "Alex");
    assert.equal(B.stripTitle("Alex Bedroom", "Alex Bedroom"), "Bedroom");
    assert.equal(B.stripTitle("Study Fan", "Alex Bedroom"), "Study Fan");
    assert.equal(B.stripTitle("Privacy Alex", ""), "Privacy Alex");
});

test("iconFor picks icons by domain and name", () => {
    assert.equal(B.iconFor("light.a", "Lights", true), "brightness-high-symbolic");
    assert.equal(B.iconFor("light.a", "Lights", false), "brightness-low-symbolic");
    assert.equal(B.iconFor("input_boolean.doorbell_notify_alex", "Doorbell Notify", true), "notifications");
    assert.equal(B.iconFor("input_boolean.doorbell_notify_alex", "Doorbell Notify", false), "notifications-disabled");
    assert.equal(B.iconFor("input_boolean.privacy_alex", "Privacy", true), "view-private-symbolic");
    assert.equal(B.iconFor("input_boolean.privacy_alex", "Privacy", false), "view-visible-symbolic");
    assert.equal(B.iconFor("script.alex_bedroom_sunrise", "Sunrise", false), "weather-clear-symbolic");
    assert.equal(B.iconFor("script.alex_bedroom_reset_default", "Reset to Default", false), "edit-undo-symbolic");
    assert.equal(B.iconFor("scene.movie", "Movie", false), "media-playback-start-symbolic");
    assert.equal(B.iconFor("switch.kettle", "Kettle", false), "system-run-symbolic");
    assert.equal(B.iconFor("sensor.t", "Temperature", false), "documentinfo");
});

test("rowSizes fills rows without stranding a single tile", () => {
    assert.deepEqual(B.rowSizes(3, 3), [3]);
    assert.deepEqual(B.rowSizes(4, 3), [2, 2]);
    assert.deepEqual(B.rowSizes(5, 3), [3, 2]);
    assert.deepEqual(B.rowSizes(7, 3), [3, 2, 2]);
    assert.deepEqual(B.rowSizes(5, 2), [2, 2, 1]);
    assert.deepEqual(B.rowSizes(0, 3), []);
});

test("tileModel: lights three across, a full row per fan, then round buttons four to a row", () => {
    const g = B.groupFavourites(["light.l1", "light.l2", "light.l3", "script.a", "input_boolean.t",
        "fan.f", "button.f_light", "script.b"]);
    const m = B.tileModel(g);
    assert.deepEqual(m.map((t) => [t.entityId, t.kind, t.cols, t.lightId]), [
        ["light.l1", "tile", 3, ""], ["light.l2", "tile", 3, ""], ["light.l3", "tile", 3, ""],
        ["fan.f", "fan", 1, "button.f_light"],
        ["script.a", "round", 4, ""], ["input_boolean.t", "round", 4, ""], ["script.b", "round", 4, ""]]);
});

test("tileModel honours custom sections and missing groups", () => {
    assert.deepEqual(B.tileModel({ other: ["s1"] }, ["lights", "other"]).map((t) => t.entityId), ["s1"]);
});

test("fan speed helpers map percentage_step to buttons", () => {
    assert.equal(B.fanSpeedCount({ percentage_step: 16.666666666666668 }), 6);
    assert.equal(B.fanSpeedCount({ percentage_step: 33.333333333333336 }), 3);
    assert.equal(B.fanSpeedCount({ percentage_step: 1 }), 0);
    assert.equal(B.fanSpeedCount({}), 0);
    assert.equal(B.fanSpeedOf(50, 6), 3);
    assert.equal(B.fanSpeedOf(16.67, 6), 1);
    assert.equal(B.fanSpeedOf(0, 6), 0);
    assert.deepEqual([1, 2, 3, 4, 5, 6].map((n) => B.fanPercentFor(n, 6)), [17, 33, 50, 67, 83, 100]);
});

test("chunk splits a list into rows", () => {
    assert.deepEqual(B.chunk([1, 2, 3, 4, 5], 4), [[1, 2, 3, 4], [5]]);
    assert.deepEqual(B.chunk([], 4), []);
});

test("anyLightOn is true only when a favourite light is on", () => {
    const states = { "light.a": { state: "off" }, "light.b": { state: "on" }, "input_boolean.p": { state: "on" } };
    const get = (id) => states[id] || null;
    assert.equal(B.anyLightOn(["light.a", "light.b"], get), true);
    assert.equal(B.anyLightOn(["light.a", "input_boolean.p"], get), false);
    assert.equal(B.anyLightOn(["light.missing"], get), false);
    assert.equal(B.anyLightOn([], get), false);
});

test("climate favourites get their own group and a full-width tile", () => {
    assert.equal(B.groupFor("climate"), "climate");
    const g = B.groupFavourites(["light.a", "climate.ac", "script.s"]);
    assert.deepEqual(g.climate, ["climate.ac"]);
    assert.deepEqual(B.tileModel(g).map((t) => [t.entityId, t.kind, t.cols]),
        [["light.a", "tile", 1], ["climate.ac", "climate", 1], ["script.s", "round", 4]]);
    assert.equal(B.tapCall("climate.ac"), null);
});

test("climateModes drops off, climateTarget steps within range", () => {
    assert.deepEqual(B.climateModes({ hvac_modes: ["off", "cool", "dry", "fan_only"] }), ["cool", "dry", "fan_only"]);
    assert.deepEqual(B.climateModes(null), []);
    assert.equal(B.climateModeName("fan_only"), "Fan");
    assert.equal(B.climateTarget({ temperature: 24, target_temp_step: 1, min_temp: 16, max_temp: 30 }, 1), 25);
    assert.equal(B.climateTarget({ temperature: 16, min_temp: 16, max_temp: 30 }, -1), 16);
    assert.equal(B.climateTarget({ temperature: 24.5, target_temp_step: 0.5 }, -1), 24);
    assert.equal(B.climateTarget({}, 1), null);
});

test("aircon pill: range, snapping, start value and drag", () => {
    const alex = { temperature: 27, min_temp: 16, max_temp: 31, target_temp_step: 1 };
    const sam = { temperature: null, min_temp: 16, max_temp: 31, target_temp_step: 0.5 };
    assert.deepEqual(B.climateRange({}), { min: 16, max: 31, step: 1 });
    assert.equal(B.climateSnap(alex, 22.6), 23);
    assert.equal(B.climateSnap(sam, 22.6), 22.5);
    assert.equal(B.climateSnap(alex, 40), 31);
    assert.equal(B.climateStart(alex), 27);
    assert.equal(B.climateStart(sam), 23.5);
    assert.equal(B.climateFraction(alex, 16), 0);
    assert.equal(B.climateFraction(alex, 31), 1);
    assert.equal(B.climateDrag(alex, 27, -100, 300), 22);
    assert.equal(B.climateDrag(alex, 27, 1000, 300), 31);
    assert.equal(B.climateDrag(sam, 23.5, 10, 300), 24);
});
