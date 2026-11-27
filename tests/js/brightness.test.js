const test = require("node:test");
const assert = require("node:assert/strict");
const B = require("../../contents/ui/frosted/brightness.js");

test("pctFromBrightness converts 0-255 to 0-100", () => {
    assert.equal(B.pctFromBrightness(255), 100);
    assert.equal(B.pctFromBrightness(128), 50);
    assert.equal(B.pctFromBrightness(26), 10);
    assert.equal(B.pctFromBrightness(1), 1);
    assert.equal(B.pctFromBrightness(0), 0);
    assert.equal(B.pctFromBrightness(undefined), 0);
});

test("haPctOf reads on/off and brightness", () => {
    assert.equal(B.haPctOf({ state: "on", attributes: { brightness: 64 } }), 25);
    assert.equal(B.haPctOf({ state: "on", attributes: {} }), 100);
    assert.equal(B.haPctOf({ state: "off", attributes: { brightness: 64 } }), 0);
    assert.equal(B.haPctOf(null), 0);
});

test("isDimmable checks supported colour modes, then brightness", () => {
    assert.equal(B.isDimmable({ supported_color_modes: ["color_temp", "xy"] }), true);
    assert.equal(B.isDimmable({ supported_color_modes: ["brightness"] }), true);
    assert.equal(B.isDimmable({ supported_color_modes: ["onoff"] }), false);
    assert.equal(B.isDimmable({ brightness: 10 }), true);
    assert.equal(B.isDimmable({}), false);
    assert.equal(B.isDimmable(null), false);
});

test("wheelToNotches turns 120-unit deltas into notches and keeps the remainder", () => {
    assert.deepEqual(B.wheelToNotches(0, 120), { notches: 1, remainder: 0 });
    assert.deepEqual(B.wheelToNotches(0, -240), { notches: -2, remainder: 0 });
    assert.deepEqual(B.wheelToNotches(0, 60), { notches: 0, remainder: 60 });
    assert.deepEqual(B.wheelToNotches(0, -60), { notches: 0, remainder: -60 });
    assert.deepEqual(B.wheelToNotches(60, 60), { notches: 1, remainder: 0 });
    assert.deepEqual(B.wheelToNotches(-60, -90), { notches: -1, remainder: -30 });
});

test("applySteps moves by step and clamps to 0-100", () => {
    assert.equal(B.applySteps(50, 1, 5), 55);
    assert.equal(B.applySteps(50, -3, 5), 35);
    assert.equal(B.applySteps(3, -1, 5), 0);
    assert.equal(B.applySteps(98, 1, 5), 100);
    assert.equal(B.applySteps(0, 1, 5), 5);
});

test("pctFromFraction maps a 0-1 position to a percentage, with the bottom 2% meaning off", () => {
    assert.equal(B.pctFromFraction(0.5), 50);
    assert.equal(B.pctFromFraction(0.3), 30);
    assert.equal(B.pctFromFraction(1.2), 100);
    assert.equal(B.pctFromFraction(0.02), 2);
    assert.equal(B.pctFromFraction(0.01), 0);
    assert.equal(B.pctFromFraction(-1), 0);
});

test("pendingResolved clears on a close match or after the timeout", () => {
    assert.equal(B.pendingResolved(-1, 50, 0, 3000), true);
    assert.equal(B.pendingResolved(55, 54, 10, 3000), true);
    assert.equal(B.pendingResolved(55, 50, 10, 3000), false);
    assert.equal(B.pendingResolved(55, 50, 3000, 3000), true);
});

test("averagePct, toggleAllService and ringTint", () => {
    assert.equal(B.averagePct([50, 10, 0]), 20);
    assert.equal(B.averagePct([]), 0);
    assert.equal(B.toggleAllService([true, false]), "turn_on");
    assert.equal(B.toggleAllService([true, true]), "turn_off");
    assert.equal(B.toggleAllService([]), "turn_on");
    assert.equal(B.ringTint(0), 0);
    assert.equal(B.ringTint(50), 0.125);
    assert.equal(B.ringTint(100), 0.25);
    assert.equal(B.ringTint(150), 0.25);
});

test("stateText describes each kind of entity", () => {
    const S = { on: "On", off: "Off", unavailable: "Unavailable", run: "Run", running: "Running" };
    const e = (entity_id, state, attributes = {}) => ({ entity_id, state, attributes });
    assert.equal(B.stateText(null, S), "Unavailable");
    assert.equal(B.stateText(e("light.a", "unavailable"), S), "Unavailable");
    assert.equal(B.stateText(e("light.a", "on", { brightness: 128 }), S), "50%");
    assert.equal(B.stateText(e("light.a", "off"), S), "Off");
    assert.equal(B.stateText(e("input_boolean.p", "on"), S), "On");
    assert.equal(B.stateText(e("script.s", "off"), S), "Run");
    assert.equal(B.stateText(e("script.s", "on"), S), "Running");
    assert.equal(B.stateText(e("button.b", "unknown"), S), "Run");
    assert.equal(B.stateText(e("sensor.t", "unknown"), S), "Unavailable");
    assert.equal(B.stateText(e("sensor.t", "21.5", { unit_of_measurement: "°C" }), S), "21.5 °C");
    assert.equal(B.stateText(e("binary_sensor.d", "on"), {}), "On");
});

test("glass alpha constants are exported", () => {
    const B = require("../../contents/ui/frosted/brightness.js");
    assert.equal(B.GLASS_FILL_ALPHA, 0.07);
    assert.equal(B.GLASS_BORDER_ALPHA, 0.14);
});
