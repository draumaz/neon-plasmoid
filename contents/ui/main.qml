/*
 * SPDX-License-Identifier: MIT
 */

import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

import "../code/haApi.js" as HaApi

PlasmoidItem {
    id: root

    readonly property string serverUrl: Plasmoid.configuration.serverUrl || ""
    readonly property string serverName: HaApi.getServerDisplayName(serverUrl)
    readonly property string accessToken: Plasmoid.configuration.accessToken || ""
    readonly property int pollIntervalSeconds: Math.max(2, Plasmoid.configuration.pollInterval || 10)
    readonly property bool isConfigured: HaApi.normalizeUrl(serverUrl).length > 0 && accessToken.trim().length > 0

    property var configuredEntities: []
    property var entityStates: ({})
    property var busyEntities: ({})
    property bool isLoading: false
    property string errorMessage: ""
    property int activeCount: 0

    readonly property bool inPanel: [
        PlasmaCore.Types.TopEdge,
        PlasmaCore.Types.RightEdge,
        PlasmaCore.Types.BottomEdge,
        PlasmaCore.Types.LeftEdge,
    ].includes(Plasmoid.location)

    // Keep visible in the System Tray so users can left-click for the flyout
    Plasmoid.status: PlasmaCore.Types.ActiveStatus
    Plasmoid.busy: isLoading
    Plasmoid.icon: inPanel ? "go-home-symbolic" : "go-home"
    Plasmoid.title: serverName.length > 0 ? serverName : i18n("Home Assistant")

    switchWidth: Kirigami.Units.gridUnit * 12
    switchHeight: Kirigami.Units.gridUnit * 12

    toolTipMainText: serverName.length > 0 ? serverName : i18n("Home Assistant")
    toolTipSubText: {
        if (!isConfigured) {
            return i18n("Click to configure Home Assistant");
        }
        if (errorMessage.length > 0) {
            return errorMessage;
        }
        if (configuredEntities.length === 0) {
            return i18n("No entities configured");
        }
        return i18np("%1 of %2 entity active", "%1 of %2 entities active", activeCount, configuredEntities.length);
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh Entities")
            icon.name: "view-refresh-symbolic"
            enabled: root.isConfigured
            onTriggered: root.refreshStates()
        }
    ]

    function parseConfiguredEntities() {
        let parsed = [];
        try {
            const raw = Plasmoid.configuration.entitiesJson || "[]";
            const arr = JSON.parse(raw);
            if (Array.isArray(arr)) {
                parsed = arr.filter(function (item) {
                    return item && item.entityId && String(item.entityId).trim().length > 0;
                });
            }
        } catch (e) {
            parsed = [];
        }
        configuredEntities = parsed;
        recomputeActiveCount();
    }

    function recomputeActiveCount() {
        let count = 0;
        for (let i = 0; i < configuredEntities.length; i++) {
            const cfg = configuredEntities[i];
            const st = entityStates[cfg.entityId] || null;
            const ctrl = HaApi.resolveControls(cfg, st);
            if (!ctrl.isUnavailable && ctrl.isOn) {
                count++;
            }
        }
        activeCount = count;
    }

    function setEntityBusy(entityId, isBusy) {
        const next = Object.assign({}, busyEntities);
        if (isBusy) {
            next[entityId] = true;
        } else {
            delete next[entityId];
        }
        busyEntities = next;
    }

    function updateEntityStateFromServer(entityId) {
        HaApi.fetchEntityState(serverUrl, accessToken, entityId, function (stateObj) {
            setEntityBusy(entityId, false);
            if (stateObj && stateObj.entity_id) {
                const next = Object.assign({}, entityStates);
                next[stateObj.entity_id] = stateObj;
                entityStates = next;
                recomputeActiveCount();
            }
        }, function (err) {
            setEntityBusy(entityId, false);
            errorMessage = err;
        });
    }

    function refreshStates(silent) {
        if (!isConfigured) {
            return;
        }
        if (!silent) {
            isLoading = true;
        }
        HaApi.fetchAllStates(serverUrl, accessToken, function (allStates) {
            if (!silent) {
                isLoading = false;
            }
            errorMessage = "";
            if (Array.isArray(allStates)) {
                const map = {};
                for (let i = 0; i < allStates.length; i++) {
                    const st = allStates[i];
                    if (st && st.entity_id) {
                        map[st.entity_id] = st;
                    }
                }
                entityStates = map;
                recomputeActiveCount();
            }
        }, function (err) {
            if (!silent) {
                isLoading = false;
            }
            errorMessage = err;
        });
    }

    function handleToggle(entityConfig, targetOn) {
        const entityId = entityConfig.entityId;
        const currentState = entityStates[entityId] || null;
        setEntityBusy(entityId, true);

        HaApi.toggleEntity(serverUrl, accessToken, entityConfig, currentState, targetOn, function (changedStates) {
            errorMessage = "";
            if (Array.isArray(changedStates) && changedStates.length > 0) {
                const next = Object.assign({}, entityStates);
                let updatedTarget = false;
                for (let i = 0; i < changedStates.length; i++) {
                    const st = changedStates[i];
                    if (st && st.entity_id) {
                        next[st.entity_id] = st;
                        if (st.entity_id === entityId) {
                            updatedTarget = true;
                        }
                    }
                }
                entityStates = next;
                recomputeActiveCount();
                if (updatedTarget) {
                    setEntityBusy(entityId, false);
                    return;
                }
            }
            // Fallback: fetch latest state directly if service response didn't include it
            updateEntityStateFromServer(entityId);
        }, function (err) {
            setEntityBusy(entityId, false);
            errorMessage = err;
        });
    }

    function handleSliderCommit(entityConfig, value) {
        const entityId = entityConfig.entityId;
        const currentState = entityStates[entityId] || null;
        setEntityBusy(entityId, true);

        HaApi.setEntitySliderValue(serverUrl, accessToken, entityConfig, currentState, value, function (changedStates) {
            errorMessage = "";
            if (Array.isArray(changedStates) && changedStates.length > 0) {
                const next = Object.assign({}, entityStates);
                let updatedTarget = false;
                for (let i = 0; i < changedStates.length; i++) {
                    const st = changedStates[i];
                    if (st && st.entity_id) {
                        next[st.entity_id] = st;
                        if (st.entity_id === entityId) {
                            updatedTarget = true;
                        }
                    }
                }
                entityStates = next;
                recomputeActiveCount();
                if (updatedTarget) {
                    setEntityBusy(entityId, false);
                    return;
                }
            }
            updateEntityStateFromServer(entityId);
        }, function (err) {
            setEntityBusy(entityId, false);
            errorMessage = err;
        });
    }

    // Refresh immediately whenever the System Tray flyout opens
    onExpandedChanged: {
        if (expanded && isConfigured) {
            refreshStates(true);
        }
    }

    Connections {
        target: Plasmoid.configuration

        function onEntitiesJsonChanged() {
            root.parseConfiguredEntities();
            if (root.isConfigured) {
                root.refreshStates();
            }
        }

        function onServerUrlChanged() {
            if (root.isConfigured) {
                root.refreshStates();
            }
        }

        function onAccessTokenChanged() {
            if (root.isConfigured) {
                root.refreshStates();
            }
        }
    }

    Timer {
        id: pollTimer
        interval: root.pollIntervalSeconds * 1000
        repeat: true
        running: root.isConfigured && root.configuredEntities.length > 0
        onTriggered: root.refreshStates(true)
    }

    Component.onCompleted: {
        parseConfiguredEntities();
        if (isConfigured) {
            refreshStates();
        }
    }

    compactRepresentation: CompactRepresentation {
        hasError: root.errorMessage.length > 0
        activeCount: root.activeCount
        expanded: root.expanded
        onToggleExpanded: root.expanded = !root.expanded
    }

    fullRepresentation: FullRepresentation {
        isConfigured: root.isConfigured
        serverName: root.serverName
        isLoading: root.isLoading
        errorMessage: root.errorMessage
        configuredEntities: root.configuredEntities
        entityStates: root.entityStates
        busyEntities: root.busyEntities
        activeCount: root.activeCount

        onRefreshRequested: root.refreshStates()
        onConfigureRequested: Plasmoid.internalAction("configure").trigger()
        onClearErrorRequested: root.errorMessage = ""
        onToggleRequested: (cfg, targetOn) => root.handleToggle(cfg, targetOn)
        onSliderCommitted: (cfg, val) => root.handleSliderCommit(cfg, val)
    }
}
