import QtQuick
import "brightness.js" as Bright

// One favourite's state, label, icon and default tap action.
QtObject {
    id: ec

    property var haManager: null
    property string entityId: ""
    property var strings: ({})

    readonly property var entity: {
        var rev = haManager ? haManager.entitiesRevision : 0;
        return haManager && entityId ? haManager.getEntity(entityId) : null;
    }
    readonly property string domain: Bright.domainOf(entityId)
    readonly property string group: Bright.groupFor(domain)
    readonly property bool available: !!entity && entity.state !== "unavailable"
    readonly property bool isOn: available && entity.state === "on"
    readonly property string name: entity && entity.attributes && entity.attributes.friendly_name
        ? entity.attributes.friendly_name : entityId
    readonly property string stateText: Bright.stateText(entity, strings)
    readonly property string iconName: Bright.iconFor(entityId, name, isOn)

    // Runs the tap service. Returns false when this entity has none, so the caller
    // opens the detail page instead.
    function activate() {
        var call = Bright.tapCall(entityId);
        if (!call) return false;
        if (available && haManager) haManager.callService(call.domain, call.service, entityId, {});
        return true;
    }
}
