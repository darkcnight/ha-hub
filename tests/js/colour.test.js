const test = require("node:test");
const assert = require("node:assert/strict");
const B = require("../../contents/ui/frosted/brightness.js");

test("kelvinToRgb runs warm orange to cool blue-white", () => {
    const warm = B.kelvinToRgb(2200), cool = B.kelvinToRgb(6500);
    assert.equal(warm[0], 255);
    assert.ok(warm[2] < 100);
    assert.ok(cool[2] > 240 && cool[0] > 240);
});

test("hsToRgb and rgbHex", () => {
    assert.deepEqual(B.hsToRgb(0, 100), [255, 0, 0]);
    assert.deepEqual(B.hsToRgb(120, 100), [0, 255, 0]);
    assert.deepEqual(B.hsToRgb(0, 0), [255, 255, 255]);
    assert.equal(B.rgbHex([255, 8, 0]), "#ff0800");
});

test("colour mode support", () => {
    assert.ok(B.supportsColour(["color_temp", "xy"]));
    assert.ok(!B.supportsColour(["color_temp"]));
    assert.ok(B.supportsWhite(["color_temp", "xy"]));
    assert.ok(!B.supportsWhite(["onoff"]));
});

test("lightColour follows the active colour mode and is blank when off", () => {
    assert.equal(B.lightColour({ color_mode: "xy", hs_color: [0, 100], rgb_color: [1, 2, 3] }, true), "#ff0000");
    assert.equal(B.lightColour({ color_mode: "color_temp", color_temp_kelvin: 2700, hs_color: [0, 100] }, true),
        B.rgbHex(B.kelvinToRgb(2700)));
    assert.equal(B.lightColour({ color_mode: "xy", hs_color: [0, 100] }, false), "");
    assert.equal(B.lightColour({}, true), "");
});

test("kelvinSteps spreads the bulb's range", () => {
    assert.deepEqual(B.kelvinSteps(2000, 6500, 6), [2000, 2900, 3800, 4700, 5600, 6500]);
});

test("matchColourSwatch finds the nearest saturated swatch", () => {
    assert.equal(B.matchColourSwatch({ color_mode: "xy", hs_color: [27, 95] }), 1);
    assert.equal(B.matchColourSwatch({ color_mode: "xy", hs_color: [355, 90] }), 0);
    assert.equal(B.matchColourSwatch({ color_mode: "xy", hs_color: [90, 90] }), -1);
    assert.equal(B.matchColourSwatch({ color_mode: "xy", hs_color: [27, 10] }), -1);
    assert.equal(B.matchColourSwatch({ color_mode: "color_temp", hs_color: [27, 95] }), -1);
});

test("matchKelvin picks the nearest white step in colour temperature mode", () => {
    const steps = B.kelvinSteps(2000, 6500, 6);
    assert.equal(B.matchKelvin(steps, { color_mode: "color_temp", color_temp_kelvin: 3000 }), 1);
    assert.equal(B.matchKelvin(steps, { color_mode: "color_temp", color_temp_kelvin: 6500 }), 5);
    assert.equal(B.matchKelvin(steps, { color_mode: "xy", color_temp_kelvin: 3000 }), -1);
});

test("effectOptions leads with None and tidies names", () => {
    assert.deepEqual(B.effectOptions(["colorloop", "stop_effect"], "None"), [
        { text: "None", value: "" }, { text: "Colorloop", value: "colorloop" }, { text: "Stop effect", value: "stop_effect" }]);
    assert.deepEqual(B.effectOptions(undefined), [{ text: "None", value: "" }]);
});
