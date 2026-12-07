/*
 * SPDX-License-Identifier: MIT
 */

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

import "../../code/haApi.js" as HaApi

KCM.SimpleKCM {
    id: configEntities

    property string cfg_entitiesJson: "[]"
    property bool loadingEntities: false
    property string fetchError: ""
    property var serverEntities: []
    property bool showAllDomains: false

    readonly property var controlModes: [
        { value: "auto", label: i18n("Auto") },
        { value: "toggle", label: i18n("Toggle") },
        { value: "slider", label: i18n("Slider") },
        { value: "toggle_slider", label: i18n("Toggle + Slider") }
    ]

    ListModel {
        id: configuredModel
    }

    function controlModeIndex(mode) {
        for (let i = 0; i < controlModes.length; i++) {
            if (controlModes[i].value === mode) {
                return i;
            }
        }
        return 0;
    }

    function loadFromJson(jsonStr) {
        configuredModel.clear();
        try {
            const arr = JSON.parse(jsonStr || "[]");
            if (Array.isArray(arr)) {
                for (let i = 0; i < arr.length; i++) {
                    const item = arr[i];
                    if (item && item.entityId) {
                        configuredModel.append({
                            entityId: String(item.entityId),
                            name: item.name ? String(item.name) : "",
                            controlType: item.controlType ? String(item.controlType) : "auto",
                            icon: item.icon ? String(item.icon) : ""
                        });
                    }
                }
            }
        } catch (e) {
            // Ignore malformed JSON
        }
    }

    function saveToJson() {
        const arr = [];
        for (let i = 0; i < configuredModel.count; i++) {
            const item = configuredModel.get(i);
            arr.push({
                entityId: item.entityId,
                name: item.name,
                controlType: item.controlType,
                icon: item.icon
            });
        }
        cfg_entitiesJson = JSON.stringify(arr);
    }

    function hasEntity(entityId) {
        for (let i = 0; i < configuredModel.count; i++) {
            if (configuredModel.get(i).entityId === entityId) {
                return true;
            }
        }
        return false;
    }

    function addEntity(entityId, friendlyName) {
        const id = String(entityId || "").trim();
        if (!id || id.indexOf(".") === -1) {
            return;
        }
        if (hasEntity(id)) {
            return;
        }
        configuredModel.append({
            entityId: id,
            name: friendlyName ? String(friendlyName) : "",
            controlType: "auto",
            icon: ""
        });
        saveToJson();
    }

    function removeEntity(index) {
        if (index >= 0 && index < configuredModel.count) {
            configuredModel.remove(index);
            saveToJson();
        }
    }

    function moveEntity(fromIndex, toIndex) {
        if (fromIndex < 0 || toIndex < 0 || fromIndex >= configuredModel.count || toIndex >= configuredModel.count) {
            return;
        }
        configuredModel.move(fromIndex, toIndex, 1);
        saveToJson();
    }

    function fetchServerEntities() {
        const url = Plasmoid.configuration.serverUrl || "";
        const token = Plasmoid.configuration.accessToken || "";
        if (!HaApi.normalizeUrl(url) || !token.trim()) {
            fetchError = i18n("Save your Server URL and Access Token in the Connection tab first.");
            return;
        }
        loadingEntities = true;
        fetchError = "";
        HaApi.fetchAllStates(url, token, function (allStates) {
            loadingEntities = false;
            if (Array.isArray(allStates)) {
                allStates.sort(function (a, b) {
                    return String(a.entity_id).localeCompare(String(b.entity_id));
                });
                serverEntities = allStates;
            } else {
                serverEntities = [];
            }
        }, function (err) {
            loadingEntities = false;
            fetchError = err;
        });
    }

    function filteredServerEntities() {
        const query = filterField.text.trim().toLowerCase();
        const result = [];
        for (let i = 0; i < serverEntities.length; i++) {
            const st = serverEntities[i];
            if (!st || !st.entity_id) {
                continue;
            }
            const domain = HaApi.getDomain(st.entity_id);
            if (!showAllDomains && !HaApi.isControllableDomain(domain)) {
                continue;
            }
            const friendly = (st.attributes && st.attributes.friendly_name) ? String(st.attributes.friendly_name) : "";
            if (query.length > 0) {
                const hay = (st.entity_id + " " + friendly).toLowerCase();
                if (hay.indexOf(query) === -1) {
                    continue;
                }
            }
            result.push(st);
        }
        return result;
    }

    Component.onCompleted: {
        loadFromJson(cfg_entitiesJson);
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        Kirigami.Heading {
            level: 4
            text: i18n("Configured Entities")
        }

        QQC2.Label {
            visible: configuredModel.count === 0
            Layout.fillWidth: true
            opacity: 0.7
            text: i18n("No entities added yet. Add an entity ID below or fetch entities from your server.")
            wrapMode: Text.WordWrap
        }

        Repeater {
            model: configuredModel

            delegate: QQC2.Frame {
                id: entityCard
                required property int index
                required property string entityId
                required property string name
                required property string controlType

                Layout.fillWidth: true

                ColumnLayout {
                    anchors.fill: parent
                    spacing: Kirigami.Units.smallSpacing

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing

                        QQC2.Label {
                            Layout.fillWidth: true
                            text: entityCard.entityId
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        QQC2.ToolButton {
                            icon.name: "go-up"
                            enabled: entityCard.index > 0
                            onClicked: configEntities.moveEntity(entityCard.index, entityCard.index - 1)
                            QQC2.ToolTip.visible: hovered
                            QQC2.ToolTip.text: i18n("Move up")
                        }

                        QQC2.ToolButton {
                            icon.name: "go-down"
                            enabled: entityCard.index < configuredModel.count - 1
                            onClicked: configEntities.moveEntity(entityCard.index, entityCard.index + 1)
                            QQC2.ToolTip.visible: hovered
                            QQC2.ToolTip.text: i18n("Move down")
                        }

                        QQC2.ToolButton {
                            icon.name: "delete"
                            onClicked: configEntities.removeEntity(entityCard.index)
                            QQC2.ToolTip.visible: hovered
                            QQC2.ToolTip.text: i18n("Remove entity")
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing

                        QQC2.TextField {
                            Layout.fillWidth: true
                            placeholderText: i18n("Custom display name (optional)")
                            text: entityCard.name
                            onTextEdited: {
                                configuredModel.setProperty(entityCard.index, "name", text);
                                configEntities.saveToJson();
                            }
                        }

                        QQC2.ComboBox {
                            Layout.preferredWidth: Kirigami.Units.gridUnit * 8
                            model: configEntities.controlModes
                            textRole: "label"
                            currentIndex: configEntities.controlModeIndex(entityCard.controlType)
                            onActivated: idx => {
                                configuredModel.setProperty(entityCard.index, "controlType", configEntities.controlModes[idx].value);
                                configEntities.saveToJson();
                            }
                        }
                    }
                }
            }
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        Kirigami.Heading {
            level: 4
            text: i18n("Add Entity Manually")
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            QQC2.TextField {
                id: manualEntityField
                Layout.fillWidth: true
                placeholderText: i18n("e.g. light.living_room, switch.desk_lamp, input_number.volume")
                onAccepted: {
                    if (addManualButton.enabled) {
                        addManualButton.clicked();
                    }
                }
            }

            QQC2.Button {
                id: addManualButton
                text: i18n("Add")
                icon.name: "list-add"
                enabled: manualEntityField.text.trim().indexOf(".") > 0
                onClicked: {
                    configEntities.addEntity(manualEntityField.text.trim(), "");
                    manualEntityField.text = "";
                }
            }
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Heading {
                Layout.fillWidth: true
                level: 4
                text: i18n("Browse Server Entities")
            }

            QQC2.BusyIndicator {
                visible: configEntities.loadingEntities
                running: configEntities.loadingEntities
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
            }

            QQC2.Button {
                text: i18n("Fetch Entities")
                icon.name: "view-refresh"
                enabled: !configEntities.loadingEntities
                onClicked: configEntities.fetchServerEntities()
            }
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            type: Kirigami.MessageType.Error
            visible: configEntities.fetchError.length > 0
            text: configEntities.fetchError
        }

        RowLayout {
            Layout.fillWidth: true
            visible: configEntities.serverEntities.length > 0
            spacing: Kirigami.Units.smallSpacing

            Kirigami.SearchField {
                id: filterField
                Layout.fillWidth: true
                placeholderText: i18n("Filter entities by name or ID…")
            }

            QQC2.CheckBox {
                text: i18n("All domains")
                checked: configEntities.showAllDomains
                onToggled: configEntities.showAllDomains = checked
            }
        }

        QQC2.Frame {
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 14
            visible: configEntities.serverEntities.length > 0

            QQC2.ScrollView {
                anchors.fill: parent
                QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

                ListView {
                    id: serverListView
                    clip: true
                    model: {
                        // Re-evaluate when filter text, domain toggle, or configured list changes
                        void filterField.text;
                        void configEntities.showAllDomains;
                        void configEntities.serverEntities;
                        return configEntities.filteredServerEntities();
                    }

                    delegate: RowLayout {
                        required property var modelData
                        width: serverListView.width
                        spacing: Kirigami.Units.smallSpacing

                        readonly property string friendly: (modelData.attributes && modelData.attributes.friendly_name)
                            ? String(modelData.attributes.friendly_name)
                            : modelData.entity_id
                        readonly property bool alreadyAdded: {
                            void configEntities.cfg_entitiesJson;
                            return configEntities.hasEntity(modelData.entity_id);
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            QQC2.Label {
                                Layout.fillWidth: true
                                text: friendly
                                elide: Text.ElideRight
                            }
                            QQC2.Label {
                                Layout.fillWidth: true
                                text: modelData.entity_id + " (" + modelData.state + ")"
                                font: Kirigami.Theme.smallFont
                                opacity: 0.7
                                elide: Text.ElideRight
                            }
                        }

                        QQC2.Button {
                            text: alreadyAdded ? i18n("Added") : i18n("Add")
                            icon.name: alreadyAdded ? "checkmark" : "list-add"
                            enabled: !alreadyAdded
                            onClicked: configEntities.addEntity(modelData.entity_id, friendly)
                        }
                    }
                }
            }
        }
    }
}
