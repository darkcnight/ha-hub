const test = require("node:test");
const assert = require("node:assert/strict");
const D = require("../../contents/ui/doorbell/doorbell.js");
const B = require("../../contents/ui/frosted/brightness.js");

test("sourcePlan: direct first, then what Home Assistant offers, snapshots last", () => {
    assert.deepEqual(D.sourcePlan(D.MODE_DIRECT, "rtsp://cam.example/door", D.HA_SNAPSHOTS), ["direct", "snapshots"]);
    assert.deepEqual(D.sourcePlan(D.MODE_DIRECT, "rtsp://cam.example/door", D.HA_STREAM), ["direct", "hls", "snapshots"]);
    assert.deepEqual(D.sourcePlan(D.MODE_DIRECT, "  ", D.HA_STREAM), ["hls", "snapshots"]);
    assert.deepEqual(D.sourcePlan(D.MODE_HA, "rtsp://cam.example/door", D.HA_SNAPSHOTS), ["snapshots"]);
    assert.deepEqual(D.sourcePlan(D.MODE_HA, "", D.HA_STREAM), ["hls", "snapshots"]);
});

test("retryDelayMs gives two retries, then gives up", () => {
    assert.equal(D.retryDelayMs(0), 2000);
    assert.equal(D.retryDelayMs(1), 5000);
    assert.equal(D.retryDelayMs(2), -1);
});

test("popupWanted needs an undismissed visit and no privacy or fullscreen", () => {
    const base = { enabled: true, configured: true, eventActive: true, dismissed: false, privacy: false, fullscreen: false };
    assert.equal(D.popupWanted(base), true);
    for (const key of ["enabled", "configured", "eventActive"])
        assert.equal(D.popupWanted(Object.assign({}, base, { [key]: false })), false, key);
    for (const key of ["dismissed", "privacy", "fullscreen"])
        assert.equal(D.popupWanted(Object.assign({}, base, { [key]: true })), false, key);
});

test("pictureUrl uses the entity's own token and never invents one", () => {
    const cam = { attributes: { entity_picture: "/api/camera_proxy/camera.door?token=abc" } };
    assert.equal(D.pictureUrl("http://ha.example:8123", cam, 7), "http://ha.example:8123/api/camera_proxy/camera.door?token=abc&_t=7");
    assert.equal(D.pictureUrl("http://ha.example:8123", { attributes: {} }, 1), "");
    assert.equal(D.pictureUrl("", cam, 1), "");
    assert.equal(D.pictureUrl("http://ha.example:8123", null, 1), "");
});

test("baseUrl, absoluteUrl and cornerEdges", () => {
    assert.equal(D.baseUrl(false, "ha.example", 8123), "http://ha.example:8123");
    assert.equal(D.baseUrl(true, "ha.example", 443), "https://ha.example:443");
    assert.equal(D.baseUrl(false, "", 8123), "");
    assert.equal(D.absoluteUrl("http://ha.example:8123", "/api/hls/x/master_playlist.m3u8"), "http://ha.example:8123/api/hls/x/master_playlist.m3u8");
    assert.equal(D.absoluteUrl("http://ha.example:8123", "https://other.example/a.m3u8"), "https://other.example/a.m3u8");
    assert.deepEqual(D.cornerEdges(0), { top: true, bottom: false, left: true, right: false });
    assert.deepEqual(D.cornerEdges(3), { top: false, bottom: true, left: false, right: true });
    assert.deepEqual(D.cornerEdges(9), D.cornerEdges(1));
});

test("isOn only for the state on", () => {
    assert.equal(D.isOn({ state: "on" }), true);
    assert.equal(D.isOn({ state: "unavailable" }), false);
    assert.equal(D.isOn(null), false);
});

test("tileModel puts the door camera button in the round row, five across", () => {
    const g = B.groupFavourites(["script.a", "input_boolean.b"]);
    assert.deepEqual(B.tileModel(g).map((t) => [t.kind, t.cols]), [["round", 4], ["round", 4]]);
    assert.deepEqual(B.tileModel(g, null, [{ kind: "doorbell", id: "" }]).map((t) => [t.kind, t.cols]),
        [["round", 5], ["round", 5], ["doorbell", 5]]);
    assert.deepEqual(B.tileModel(B.groupFavourites([]), null, [{ kind: "doorbell", id: "" }]).map((t) => t.kind), ["doorbell"]);
});
