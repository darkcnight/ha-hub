const test = require("node:test");
const assert = require("node:assert/strict");
const B = require("../../contents/ui/frosted/brightness.js");

const at = (deg, r, cx = 100, cy = 100) =>
    [cx + r * Math.cos(deg * Math.PI / 180), cy + r * Math.sin(deg * Math.PI / 180)];
const near = (a, b) => assert.ok(Math.abs(a - b) < 1e-9, `${a} != ${b}`);

test("ringSegments splits a 300° sweep with 15° gaps, starting lower left", () => {
    assert.deepEqual(B.ringSegments(3), [{ start: 120, end: 210 }, { start: 225, end: 315 }, { start: 330, end: 420 }]);
    assert.deepEqual(B.ringSegments(1), [{ start: 120, end: 420 }]);
    assert.deepEqual(B.ringSegments(0), []);
    const four = B.ringSegments(4);
    assert.equal(four.length, 4);
    assert.equal(four[3].end, 420);
    assert.equal(four[1].start - four[0].end, 15);
});

test("normAngle maps any angle into [120, 480)", () => {
    assert.equal(B.normAngle(0), 360);
    assert.equal(B.normAngle(90), 450);
    assert.equal(B.normAngle(-90), 270);
    assert.equal(B.normAngle(120), 120);
    assert.equal(B.normAngle(480), 120);
});

test("pointAngle measures clockwise from 3 o'clock in screen coordinates", () => {
    near(B.pointAngle(...at(165, 66), 100, 100), 165);
    near(B.pointAngle(...at(300, 66), 100, 100), 300);
    near(B.pointAngle(...at(375, 66), 100, 100), 375);
});

test("hitTest finds the centre, each arc, and misses gaps", () => {
    const g = { cx: 100, cy: 100, radius: 66, thickness: 14, centreRadius: 42, segments: B.ringSegments(3), slop: 4 };
    assert.deepEqual(B.hitTest(...at(165, 66), g), { kind: "arc", index: 0 });
    assert.deepEqual(B.hitTest(...at(270, 66), g), { kind: "arc", index: 1 });
    assert.deepEqual(B.hitTest(...at(375, 70), g), { kind: "arc", index: 2 });
    assert.deepEqual(B.hitTest(...at(217.5, 66), g), { kind: "none", index: -1 });
    assert.deepEqual(B.hitTest(...at(90, 66), g), { kind: "none", index: -1 });
    assert.deepEqual(B.hitTest(...at(165, 30), g), { kind: "centre", index: -1 });
    assert.deepEqual(B.hitTest(...at(165, 95), g), { kind: "none", index: -1 });
});

test("angleToFraction runs along the segment and snaps outside it to the nearer end", () => {
    const seg = { start: 120, end: 210 };
    near(B.angleToFraction(165, seg), 0.5);
    assert.equal(B.angleToFraction(120, seg), 0);
    assert.equal(B.angleToFraction(210, seg), 1);
    assert.equal(B.angleToFraction(100, seg), 0);
    assert.equal(B.angleToFraction(230, seg), 1);
    assert.equal(B.angleToFraction(60, { start: 330, end: 420 }), 1);
});
