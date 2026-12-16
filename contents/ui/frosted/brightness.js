// Pure helpers for the frosted styles. No QML dependencies, so node can test them.
// QML loads this with `import "brightness.js" as Bright`; node uses module.exports.

var AMBER = "#ffb347";
var ON_TEXT = "#1c1c1e";
var GROUP_ORDER = ["lights", "fans", "climate", "toggles", "actions", "other"];
// Tiles rows, top to bottom. "small" is toggles and actions together, in favourites order.
var TILE_SECTIONS = ["lights", "fans", "climate", "small", "other"];
var FAN_LIGHT_DOMAINS = ["light", "button", "input_button", "switch"];

function cleanId(id) {
    if (id === undefined || id === null) return "";
    return id.toString().replace(/['"\[\]]/g, "").trim();
}

function parseFavourites(raw) {
    var text = raw ? raw.toString().trim() : "";
    if (!text || text === "[]") return [];
    var items;
    try {
        var parsed = JSON.parse(text);
        items = Array.isArray(parsed) ? parsed : [parsed];
    } catch (e) {
        items = text.split(",");
    }
    var seen = {};
    var out = [];
    for (var i = 0; i < items.length; i++) {
        var id = cleanId(items[i]);
        if (id.length > 0 && !seen[id]) {
            seen[id] = true;
            out.push(id);
        }
    }
    return out;
}

function domainOf(entityId) {
    var id = cleanId(entityId);
    var dot = id.indexOf(".");
    return dot > 0 ? id.substring(0, dot) : "";
}

function groupFor(domain) {
    if (domain === "light") return "lights";
    if (domain === "fan") return "fans";
    if (domain === "climate") return "climate";
    if (["input_boolean", "switch"].indexOf(domain) !== -1) return "toggles";
    if (["script", "scene", "button", "input_button", "automation"].indexOf(domain) !== -1) return "actions";
    return "other";
}

function _objectId(id) {
    var c = cleanId(id);
    return c.substring(c.indexOf(".") + 1);
}

// A favourite named <fan>_light (light, button, input_button or switch) belongs to that
// fan's tile instead of getting its own. Returns {fanId: lightId}.
function pairFanLights(ids) {
    var pairs = {};
    ids.forEach(function (fanId) {
        if (domainOf(fanId) !== "fan") return;
        var want = _objectId(fanId) + "_light";
        for (var i = 0; i < ids.length; i++) {
            if (FAN_LIGHT_DOMAINS.indexOf(domainOf(ids[i])) !== -1 && _objectId(ids[i]) === want) {
                pairs[fanId] = ids[i];
                return;
            }
        }
    });
    return pairs;
}

function groupFavourites(ids) {
    var groups = { lights: [], climate: [], fans: [], toggles: [], actions: [], other: [], small: [], fanLights: pairFanLights(ids) };
    var attached = {};
    Object.keys(groups.fanLights).forEach(function (f) { attached[groups.fanLights[f]] = true; });
    for (var i = 0; i < ids.length; i++) {
        if (attached[ids[i]]) continue;
        var g = groupFor(domainOf(ids[i]));
        groups[g].push(ids[i]);
        if (g === "toggles" || g === "actions") groups.small.push(ids[i]);
    }
    return groups;
}

// The service a plain tap runs, matching DeviceCard. null means "open the detail page".
function tapCall(entityId) {
    var id = cleanId(entityId);
    var domain = domainOf(id);
    var group = groupFor(domain);
    if (group === "lights") return { domain: "light", service: "toggle" };
    if (group === "toggles" || group === "fans") return { domain: "homeassistant", service: "toggle" };
    if (domain === "script") return { domain: "script", service: id.substring(id.indexOf(".") + 1) };
    if (domain === "scene") return { domain: "scene", service: "turn_on" };
    if (domain === "automation") return { domain: "automation", service: "trigger" };
    if (domain === "button" || domain === "input_button") return { domain: domain, service: "press" };
    return null;
}

function _words(s) {
    return (s || "").toString().trim().split(/\s+/).filter(function (w) { return w.length > 0; });
}

function _isPunct(w) {
    return /^[-–—:|·•]+$/.test(w);
}

// Drops whole words shared at the start or end of every name, always leaving one word.
function stripAffixes(names) {
    var result = { labels: (names || []).slice(), prefix: "" };
    if (!names || names.length < 2) return result;
    var split = names.map(_words);
    var minLen = Math.min.apply(null, split.map(function (w) { return w.length; }));
    var pre = 0;
    while (pre < minLen - 1 && split.every(function (w) { return w[pre] === split[0][pre]; })) pre++;
    var suf = 0;
    while (suf < minLen - 1 - pre && split.every(function (w) {
        return w[w.length - 1 - suf] === split[0][split[0].length - 1 - suf];
    })) suf++;
    if (pre === 0 && suf === 0) return result;
    result.prefix = split[0].slice(0, pre).filter(function (w) { return !_isPunct(w); }).join(" ");
    result.labels = split.map(function (w) {
        var rest = w.slice(pre, w.length - suf);
        while (rest.length > 1 && _isPunct(rest[0])) rest = rest.slice(1);
        while (rest.length > 1 && _isPunct(rest[rest.length - 1])) rest = rest.slice(0, -1);
        var label = rest.join(" ");
        return label.charAt(0).toUpperCase() + label.slice(1);
    });
    return result;
}

// Drops the title's words from the start of a name ("Alex Bedroom - Reset to Default"),
// and its first word from the end ("Privacy Alex"), always leaving one word.
function stripTitle(name, title) {
    var w = _words(name);
    var t = _words(title).map(function (x) { return x.toLowerCase(); });
    if (t.length === 0 || w.length < 2) return name;
    var pre = 0;
    while (pre < t.length && pre < w.length - 1 && w[pre].toLowerCase() === t[pre]) pre++;
    w = w.slice(pre);
    while (w.length > 1 && _isPunct(w[0])) w = w.slice(1);
    if (w.length > 1 && w[w.length - 1].toLowerCase() === t[0]) w = w.slice(0, -1);
    var label = w.join(" ");
    return label.charAt(0).toUpperCase() + label.slice(1);
}

function labelsByGroup(groups, nameOf) {
    var labels = {};
    var title = "";
    GROUP_ORDER.forEach(function (key) {
        var ids = groups[key] || [];
        var stripped = stripAffixes(ids.map(nameOf));
        for (var i = 0; i < ids.length; i++) labels[ids[i]] = stripped.labels[i];
        if (!title && stripped.prefix) title = stripped.prefix;
    });
    var fanLights = groups.fanLights || {};
    Object.keys(fanLights).forEach(function (f) { labels[fanLights[f]] = nameOf(fanLights[f]); });
    if (title) Object.keys(labels).forEach(function (id) { labels[id] = stripTitle(labels[id], title); });
    return { labels: labels, title: title };
}

function iconFor(entityId, name, isOn) {
    var domain = domainOf(entityId);
    var text = (cleanId(entityId) + " " + (name || "")).toLowerCase();
    if (domain === "light") return isOn ? "brightness-high-symbolic" : "brightness-low-symbolic";
    if (/doorbell|bell|notif/.test(text)) return isOn ? "notifications" : "notifications-disabled";
    if (/privacy|private/.test(text)) return isOn ? "view-private-symbolic" : "view-visible-symbolic";
    if (/sunrise|sunset|wake/.test(text)) return "weather-clear-symbolic";
    if (/reset|default|restore/.test(text)) return "edit-undo-symbolic";
    var group = groupFor(domain);
    if (group === "actions") return "media-playback-start-symbolic";
    if (group === "toggles") return "system-run-symbolic";
    return "documentinfo";
}

// How many tiles go in each row: up to `max` per row, never leaving one tile alone
// on a last row when it can share (4 lights in rows of 3 become 2 + 2).
function rowSizes(n, max) {
    var rows = [];
    var left = n;
    while (left > 0) {
        var take = Math.min(max, left);
        if (left - take === 1 && take > 2) take--;
        rows.push(take);
        left -= take;
    }
    return rows;
}

// Flat tile list for the Tiles layout. cols is how many tiles share that tile's row.
// Lights go three to a row, fans get a full row each, everything else two to a row.
// extras: widget buttons that are not entities (the door camera), added to the end of
// the round-button row as { kind, id }. The row then holds five instead of four.
function tileModel(groups, sections, extras) {
    var more = extras || [];
    var out = [];
    (sections || TILE_SECTIONS).forEach(function (key) {
        var ids = groups[key] || [];
        if (key === "climate") {
            ids.forEach(function (id) { out.push({ entityId: id, kind: "climate", cols: 1, lightId: "" }); });
            return;
        }
        if (key === "fans") {
            ids.forEach(function (id) {
                out.push({ entityId: id, kind: "fan", cols: 1, lightId: (groups.fanLights || {})[id] || "" });
            });
            return;
        }
        if (key === "small") {
            // Toggles and actions: round icon-only buttons, four to a row.
            var perRow = more.length > 0 ? 5 : 4;
            ids.forEach(function (id) { out.push({ entityId: id, kind: "round", cols: perRow, lightId: "" }); });
            more.forEach(function (x) { out.push({ entityId: x.id || "", kind: x.kind, cols: perRow, lightId: "" }); });
            return;
        }
        var i = 0;
        rowSizes(ids.length, key === "lights" ? 3 : 2).forEach(function (size) {
            for (var k = 0; k < size; k++) out.push({ entityId: ids[i++], kind: "tile", cols: size, lightId: "" });
        });
    });
    return out;
}

// Speeds a fan has, from percentage_step (6 for a step of 16.67). 0 when it has no
// fixed speeds worth showing as buttons.
function fanSpeedCount(attrs) {
    var step = attrs ? Number(attrs.percentage_step) : 0;
    if (!(step > 0)) return 0;
    var n = Math.round(100 / step);
    return n >= 2 && n <= 10 ? n : 0;
}

function fanSpeedOf(percentage, count) {
    if (!count || !(percentage > 0)) return 0;
    return clamp(Math.round(percentage * count / 100), 1, count);
}

function fanPercentFor(speed, count) {
    return Math.round(speed * 100 / count);
}

// HVAC modes shown as buttons: the entity's own modes minus "off" (the header toggles that).
function climateModes(attrs) {
    return ((attrs && attrs.hvac_modes) || []).filter(function (m) { return m !== "off"; });
}

function climateModeName(mode) {
    var names = { cool: "Cool", heat: "Heat", dry: "Dry", fan_only: "Fan", auto: "Auto", heat_cool: "Auto" };
    return names[mode] || String(mode).charAt(0).toUpperCase() + String(mode).slice(1);
}

// New target after a -/+ press, in steps of the entity's target_temp_step (default 1), kept in range.
function climateTarget(attrs, dir) {
    var a = attrs || {};
    if (a.temperature === undefined || a.temperature === null) return null;
    var step = Number(a.target_temp_step) > 0 ? Number(a.target_temp_step) : 1;
    var lo = a.min_temp !== undefined ? Number(a.min_temp) : -Infinity;
    var hi = a.max_temp !== undefined ? Number(a.max_temp) : Infinity;
    return clamp(Math.round((Number(a.temperature) + dir * step) * 10) / 10, lo, hi);
}

// Aircon pill: the entity's range and step (defaults 16-31, 1), a value snapped onto it, where the fill
// stops (0..1), and the target after dragging dx pixels across a pill `width` pixels wide (the whole pill
// spans the whole range, measured from the value at the press).
function climateRange(attrs) {
    var a = attrs || {};
    var lo = Number(a.min_temp), hi = Number(a.max_temp), step = Number(a.target_temp_step);
    lo = isFinite(lo) ? lo : 16;
    hi = isFinite(hi) && hi > lo ? hi : lo + 15;
    return { min: lo, max: hi, step: step > 0 ? step : 1 };
}

function climateSnap(attrs, v) {
    var r = climateRange(attrs);
    var c = clamp(Number(v), r.min, r.max);
    return Math.round((Math.round((c - r.min) / r.step) * r.step + r.min) * 10) / 10;
}

function climateStart(attrs) {
    var a = attrs || {};
    if (a.temperature !== undefined && a.temperature !== null) return climateSnap(a, a.temperature);
    var r = climateRange(a);
    return climateSnap(a, (r.min + r.max) / 2);
}

function climateFraction(attrs, v) {
    var r = climateRange(attrs);
    return clamp((Number(v) - r.min) / (r.max - r.min), 0, 1);
}

function climateDrag(attrs, start, dx, width) {
    var r = climateRange(attrs);
    return climateSnap(attrs, Number(start) + (Number(dx) / Math.max(1, Number(width))) * (r.max - r.min));
}

function chunk(list, size) {
    var out = [];
    for (var i = 0; i < list.length; i += size) out.push(list.slice(i, i + size));
    return out;
}

function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v));
}

function pctFromBrightness(b) {
    if (b === undefined || b === null || isNaN(b) || b <= 0) return 0;
    return clamp(Math.round(b / 255 * 100), 1, 100);
}

function haPctOf(entity) {
    if (!entity || entity.state !== "on") return 0;
    var attrs = entity.attributes || {};
    if (attrs.brightness === undefined || attrs.brightness === null) return 100;
    return Math.max(1, pctFromBrightness(attrs.brightness));
}

function isDimmable(attrs) {
    var a = attrs || {};
    var modes = a.supported_color_modes;
    if (Array.isArray(modes) && modes.length > 0) return !(modes.length === 1 && modes[0] === "onoff");
    return a.brightness !== undefined && a.brightness !== null;
}

// One notch is 120 units of angleDelta. Touchpads send smaller deltas, which add up.
function wheelToNotches(remainder, angleDeltaY) {
    var total = (remainder || 0) + (angleDeltaY || 0);
    var notches = total > 0 ? Math.floor(total / 120) : Math.ceil(total / 120);
    notches = notches || 0;
    return { notches: notches, remainder: total - notches * 120 };
}

function applySteps(pct, notches, step) {
    return clamp(pct + notches * step, 0, 100);
}

function pctFromFraction(f) {
    var pct = Math.round(clamp(f, 0, 1) * 100);
    return pct < 2 ? 0 : pct;
}

function pendingResolved(pendingPct, haPct, ageMs, timeoutMs) {
    if (pendingPct < 0) return true;
    if (ageMs >= timeoutMs) return true;
    return Math.abs(pendingPct - haPct) <= 2;
}

// Ring (archived, see archive/ring/): averagePct, toggleAllService, ringTint and the ring
// geometry below are only used by the archived Ring style; kept with their tests.
function averagePct(pcts) {
    if (!pcts || pcts.length === 0) return 0;
    var sum = 0;
    for (var i = 0; i < pcts.length; i++) sum += pcts[i];
    return Math.round(sum / pcts.length);
}

function toggleAllService(isOnList) {
    for (var i = 0; i < isOnList.length; i++) if (!isOnList[i]) return "turn_on";
    return isOnList.length === 0 ? "turn_on" : "turn_off";
}

function ringTint(avgPct) {
    return clamp(avgPct, 0, 100) / 100 * 0.25;
}

function stateText(entity, strings) {
    var s = strings || {};
    if (!entity || entity.state === "unavailable") return s.unavailable || "Unavailable";
    var domain = domainOf(entity.entity_id);
    if (groupFor(domain) === "actions") return entity.state === "on" ? (s.running || "Running") : (s.run || "Run");
    if (entity.state === "unknown") return s.unavailable || "Unavailable";
    if (domain === "light") return entity.state === "on" ? haPctOf(entity) + "%" : (s.off || "Off");
    if (entity.state === "on") return s.on || "On";
    if (entity.state === "off") return s.off || "Off";
    var unit = entity.attributes && entity.attributes.unit_of_measurement;
    return unit ? entity.state + " " + unit : entity.state;
}

// Ring geometry. 0° is 3 o'clock and angles grow clockwise (screen y points down),
// which matches PathAngleArc. The sweep starts lower left and leaves its gap at the bottom.
var RING_START = 120;
var RING_SWEEP = 300;
var RING_GAP = 15;

function ringSegments(count) {
    if (count <= 0) return [];
    var len = (RING_SWEEP - (count - 1) * RING_GAP) / count;
    var out = [];
    for (var i = 0; i < count; i++) {
        var start = RING_START + i * (len + RING_GAP);
        out.push({ start: start, end: start + len });
    }
    return out;
}

function normAngle(deg) {
    return ((deg - RING_START) % 360 + 360) % 360 + RING_START;
}

function pointAngle(x, y, cx, cy) {
    return normAngle(Math.atan2(y - cy, x - cx) * 180 / Math.PI);
}

function hitTest(x, y, g) {
    var dx = x - g.cx;
    var dy = y - g.cy;
    var dist = Math.sqrt(dx * dx + dy * dy);
    if (dist <= g.centreRadius) return { kind: "centre", index: -1 };
    if (Math.abs(dist - g.radius) > g.thickness / 2 + (g.slop || 0)) return { kind: "none", index: -1 };
    var a = pointAngle(x, y, g.cx, g.cy);
    for (var i = 0; i < g.segments.length; i++) {
        if (a >= g.segments[i].start && a <= g.segments[i].end) return { kind: "arc", index: i };
    }
    return { kind: "none", index: -1 };
}

function _circDist(a, b) {
    var d = Math.abs(a - b) % 360;
    return d > 180 ? 360 - d : d;
}

function angleToFraction(deg, seg) {
    var a = normAngle(deg);
    if (a >= seg.start && a <= seg.end) return (a - seg.start) / (seg.end - seg.start);
    return _circDist(a, seg.start) <= _circDist(a, seg.end) ? 0 : 1;
}

function anyLightOn(ids, getEntity) {
    for (var i = 0; i < ids.length; i++) {
        if (domainOf(ids[i]) !== "light") continue;
        var e = getEntity(ids[i]);
        if (e && e.state === "on") return true;
    }
    return false;
}

// ---- Light colour (detail page) ----

// Colour swatches as HA hs_color [hue, saturation].
var COLOUR_SWATCHES = [[0, 100], [30, 100], [50, 100], [120, 75], [178, 100], [215, 100], [280, 70]];

function _byte(v) {
    return Math.round(clamp(v, 0, 255));
}

// Approximate RGB of a white light at this colour temperature (Tanner Helland's fit).
function kelvinToRgb(k) {
    var t = k / 100;
    var r = t <= 66 ? 255 : 329.698727446 * Math.pow(t - 60, -0.1332047592);
    var g = t <= 66 ? 99.4708025861 * Math.log(t) - 161.1195681661 : 288.1221695283 * Math.pow(t - 60, -0.0755148492);
    var b = t >= 66 ? 255 : (t <= 19 ? 0 : 138.5177312231 * Math.log(t - 10) - 305.0447927307);
    return [_byte(r), _byte(g), _byte(b)];
}

function hsToRgb(h, s) {
    var hh = ((h % 360) + 360) % 360 / 60;
    var sat = clamp(s, 0, 100) / 100;
    var x = 1 - Math.abs(hh % 2 - 1);
    var rgb = [[1, x, 0], [x, 1, 0], [0, 1, x], [0, x, 1], [x, 0, 1], [1, 0, x]][Math.floor(hh) % 6];
    return rgb.map(function (c) { return _byte(255 * (1 - sat * (1 - c))); });
}

function rgbHex(rgb) {
    return "#" + rgb.map(function (c) { return (c < 16 ? "0" : "") + _byte(c).toString(16); }).join("");
}

function supportsColour(modes) {
    return (modes || []).some(function (m) { return ["hs", "xy", "rgb", "rgbw", "rgbww"].indexOf(m) !== -1; });
}

function supportsWhite(modes) {
    return (modes || []).indexOf("color_temp") !== -1;
}

// What the light is showing now, as a hex colour; "" when off or unknown.
function lightColour(attrs, isOn) {
    if (!isOn || !attrs) return "";
    if (attrs.color_mode === "color_temp" && attrs.color_temp_kelvin) return rgbHex(kelvinToRgb(attrs.color_temp_kelvin));
    if (attrs.hs_color && attrs.hs_color.length > 1) return rgbHex(hsToRgb(attrs.hs_color[0], attrs.hs_color[1]));
    if (attrs.rgb_color && attrs.rgb_color.length > 2) return rgbHex(attrs.rgb_color);
    return "";
}

// n evenly spaced colour temperatures across the bulb's range, warm first.
function kelvinSteps(minK, maxK, n) {
    var out = [];
    for (var i = 0; i < n; i++) out.push(Math.round(minK + i * (maxK - minK) / (n - 1)));
    return out;
}

function hueDistance(a, b) {
    var d = Math.abs(a - b) % 360;
    return d > 180 ? 360 - d : d;
}

// Index of the swatch matching the light's colour, or -1.
function matchColourSwatch(attrs) {
    if (!attrs || attrs.color_mode === "color_temp" || !attrs.hs_color || attrs.hs_color[1] < 40) return -1;
    var best = -1;
    var bestD = 15;
    COLOUR_SWATCHES.forEach(function (sw, i) {
        var d = hueDistance(sw[0], attrs.hs_color[0]);
        if (d < bestD) { bestD = d; best = i; }
    });
    return best;
}

// Index of the white step nearest the light's colour temperature, or -1.
function matchKelvin(steps, attrs) {
    if (!attrs || attrs.color_mode !== "color_temp" || !attrs.color_temp_kelvin) return -1;
    var gap = steps.length > 1 ? (steps[1] - steps[0]) / 2 : 1;
    for (var i = 0; i < steps.length; i++) if (Math.abs(steps[i] - attrs.color_temp_kelvin) <= gap) return i;
    return -1;
}

// Effect choices for the detail page: a leading "None" (value "") and readable names.
function effectOptions(list, noneText) {
    var out = [{ text: noneText || "None", value: "" }];
    (list || []).forEach(function (e) {
        var t = String(e).replace(/_/g, " ");
        out.push({ text: t.charAt(0).toUpperCase() + t.slice(1), value: e });
    });
    return out;
}

var GLASS_FILL_ALPHA = 0.07;
var GLASS_BORDER_ALPHA = 0.14;

if (typeof module !== "undefined") module.exports = {
    GLASS_FILL_ALPHA: GLASS_FILL_ALPHA, GLASS_BORDER_ALPHA: GLASS_BORDER_ALPHA,
    AMBER: AMBER, ON_TEXT: ON_TEXT, GROUP_ORDER: GROUP_ORDER, TILE_SECTIONS: TILE_SECTIONS,
    pairFanLights: pairFanLights, effectOptions: effectOptions, COLOUR_SWATCHES: COLOUR_SWATCHES, kelvinToRgb: kelvinToRgb, hsToRgb: hsToRgb,
    rgbHex: rgbHex, supportsColour: supportsColour, supportsWhite: supportsWhite, lightColour: lightColour,
    kelvinSteps: kelvinSteps, hueDistance: hueDistance, matchColourSwatch: matchColourSwatch, matchKelvin: matchKelvin, stripTitle: stripTitle, rowSizes: rowSizes,
    climateModes: climateModes, climateModeName: climateModeName, climateTarget: climateTarget,
    climateRange: climateRange, climateSnap: climateSnap, climateStart: climateStart, climateFraction: climateFraction, climateDrag: climateDrag,
    fanSpeedCount: fanSpeedCount, fanSpeedOf: fanSpeedOf, fanPercentFor: fanPercentFor,
    cleanId: cleanId, parseFavourites: parseFavourites, domainOf: domainOf, groupFor: groupFor,
    groupFavourites: groupFavourites, tapCall: tapCall, stripAffixes: stripAffixes,
    labelsByGroup: labelsByGroup, iconFor: iconFor, tileModel: tileModel, chunk: chunk,
    clamp: clamp, pctFromBrightness: pctFromBrightness, haPctOf: haPctOf, isDimmable: isDimmable,
    wheelToNotches: wheelToNotches, applySteps: applySteps, pctFromFraction: pctFromFraction,
    pendingResolved: pendingResolved, averagePct: averagePct, toggleAllService: toggleAllService,
    ringTint: ringTint, stateText: stateText,
    RING_START: RING_START, RING_SWEEP: RING_SWEEP, RING_GAP: RING_GAP,
    ringSegments: ringSegments, normAngle: normAngle, pointAngle: pointAngle,
    hitTest: hitTest, angleToFraction: angleToFraction,
    anyLightOn: anyLightOn
};
