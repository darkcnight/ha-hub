// Pure helpers for the doorbell camera feature. No QML types here, so node can test it.

var MODE_DIRECT = 0;
var MODE_HA = 1;
var HA_SNAPSHOTS = 0;
var HA_STREAM = 1;

// Corners, in settings order.
var CORNERS = ["top-left", "top-right", "bottom-left", "bottom-right"];

function cleanId(id) {
    return id === undefined || id === null ? "" : id.toString().trim();
}

function isOn(entity) {
    return !!entity && entity.state === "on";
}

function baseUrl(useSsl, host, port) {
    if (!host) return "";
    return (useSsl ? "https://" : "http://") + host + ":" + (port || 8123);
}

// Picture URL of a camera or image entity, from its own short-lived token
// (entity_picture). The account token never goes into a URL.
function pictureUrl(base, entity, tick) {
    var pic = entity && entity.attributes ? entity.attributes.entity_picture : "";
    if (!base || !pic) return "";
    return base + pic + (pic.indexOf("?") >= 0 ? "&" : "?") + "_t=" + (tick || 0);
}

function absoluteUrl(base, path) {
    if (!path) return "";
    if (/^[a-z][a-z0-9+.-]*:\/\//i.test(path)) return path;
    return base ? base + path : "";
}

// Sources to try, in order, for one viewing session. Snapshots need no player and are
// always the last resort; "snapshots" alone means no video is attempted at all.
function sourcePlan(mode, directUrl, haMethod) {
    var plan = [];
    if (mode === MODE_DIRECT && cleanId(directUrl).length > 0) plan.push("direct");
    if (haMethod === HA_STREAM) plan.push("hls");
    plan.push("snapshots");
    return plan;
}

// Delay before retrying a stream that dropped after it had been playing. -1: give up.
function retryDelayMs(attempt) {
    var steps = [2000, 5000];
    return attempt >= 0 && attempt < steps.length ? steps[attempt] : -1;
}

function popupWanted(s) {
    return !!(s.enabled && s.configured && s.eventActive && !s.dismissed && !s.privacy && !s.fullscreen);
}

// Screen edges a corner anchors to.
function cornerEdges(corner) {
    var name = CORNERS[corner] || CORNERS[1];
    return { top: name.indexOf("top") === 0, bottom: name.indexOf("bottom") === 0,
             left: name.indexOf("left") > 0, right: name.indexOf("right") > 0 };
}


if (typeof module !== "undefined") module.exports = {
    MODE_DIRECT: MODE_DIRECT, MODE_HA: MODE_HA, HA_SNAPSHOTS: HA_SNAPSHOTS, HA_STREAM: HA_STREAM,
    CORNERS: CORNERS, cleanId: cleanId, isOn: isOn, baseUrl: baseUrl, pictureUrl: pictureUrl,
    absoluteUrl: absoluteUrl, sourcePlan: sourcePlan, retryDelayMs: retryDelayMs,
    popupWanted: popupWanted, cornerEdges: cornerEdges
};
