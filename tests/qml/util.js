// Recursively collects items with the given objectName (Repeater and Loader children included).
function findAll(item, name, out) {
    out = out || [];
    if (!item) return out;
    if (item.objectName === name) out.push(item);
    var kids = item.children || [];
    for (var i = 0; i < kids.length; i++) findAll(kids[i], name, out);
    return out;
}
