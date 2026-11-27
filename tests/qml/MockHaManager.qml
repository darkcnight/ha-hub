import QtQuick

// Stands in for services/HAManager.qml: same getEntity/callService/entitiesRevision
// surface, and records every service call instead of sending it.
QtObject {
    property var entities: ({})
    property int entitiesRevision: 0
    property bool isConnected: true
    property var calls: []

    function getEntity(id) {
        return entities[id] || null;
    }

    function setEntity(id, state, attributes) {
        var copy = Object.assign({}, entities);
        copy[id] = { entity_id: id, state: state, attributes: attributes || {} };
        entities = copy;
        entitiesRevision++;
    }

    function callService(domain, service, entityId, serviceData) {
        calls = calls.concat([{ domain: domain, service: service, entityId: entityId, data: serviceData || {} }]);
    }

    function reset() {
        entities = ({});
        calls = [];
        entitiesRevision++;
    }
}
