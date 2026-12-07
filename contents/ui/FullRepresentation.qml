/*
 * SPDX-License-Identifier: MIT
 */

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid

PlasmaExtras.Representation {
    id: fullRoot

    required property bool isConfigured
    required property string serverName
    required property bool isLoading
    required property string errorMessage
    required property var configuredEntities
    required property var entityStates
    required property var busyEntities
    required property int activeCount

    signal refreshRequested()
    signal configureRequested()
    signal clearErrorRequested()
    signal toggleRequested(var entityConfig, bool targetOn)
    signal sliderCommitted(var entityConfig, real value)

    Layout.minimumWidth: Kirigami.Units.gridUnit * 18
    Layout.minimumHeight: Kirigami.Units.gridUnit * 12
    Layout.preferredWidth: Kirigami.Units.gridUnit * 22
    Layout.preferredHeight: Kirigami.Units.gridUnit * 24

    collapseMarginsHint: true

    readonly property bool containmentDrawsHeading: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentDrawsPlasmoidHeading) !== 0

    header: PlasmaExtras.PlasmoidHeading {
        visible: !fullRoot.containmentDrawsHeading || (fullRoot.isConfigured && fullRoot.configuredEntities.length > 0)
        contentItem: RowLayout {
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Icon {
                visible: !fullRoot.containmentDrawsHeading
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                source: "go-home-symbolic"
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Kirigami.Heading {
                    visible: !fullRoot.containmentDrawsHeading
                    Layout.fillWidth: true
                    level: 3
                    text: fullRoot.serverName.length > 0 ? fullRoot.serverName : i18n("Home Assistant")
                    elide: Text.ElideRight
                }

                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    visible: fullRoot.isConfigured && fullRoot.configuredEntities.length > 0
                    font: Kirigami.Theme.smallFont
                    opacity: 0.7
                    text: i18np("%1 of %2 active", "%1 of %2 active", fullRoot.activeCount, fullRoot.configuredEntities.length)
                }
            }

            PlasmaComponents3.ToolButton {
                icon.name: "view-refresh-symbolic"
                enabled: fullRoot.isConfigured && !fullRoot.isLoading
                onClicked: fullRoot.refreshRequested()
                PlasmaComponents3.ToolTip.visible: hovered
                PlasmaComponents3.ToolTip.text: i18n("Refresh states")
            }

            PlasmaComponents3.ToolButton {
                visible: !fullRoot.containmentDrawsHeading
                icon.name: "configure-symbolic"
                onClicked: fullRoot.configureRequested()
                PlasmaComponents3.ToolTip.visible: hovered
                PlasmaComponents3.ToolTip.text: i18n("Configure Home Assistant…")
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Kirigami.InlineMessage {
            id: errorBanner
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
            type: Kirigami.MessageType.Error
            visible: fullRoot.errorMessage.length > 0
            text: fullRoot.errorMessage
            showCloseButton: true
            onVisibleChanged: {
                if (!visible && fullRoot.errorMessage.length > 0) {
                    fullRoot.clearErrorRequested();
                }
            }
        }

        // Unconfigured state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !fullRoot.isConfigured

            PlasmaExtras.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.largeSpacing * 4
                iconName: "network-server"
                text: i18n("Home Assistant Not Configured")
                explanation: i18n("Set your Home Assistant server URL and Long-Lived Access Token to start controlling entities.")
                helpfulAction: Kirigami.Action {
                    icon.name: "configure"
                    text: i18n("Configure…")
                    onTriggered: fullRoot.configureRequested()
                }
            }
        }

        // Configured, but no entities added yet
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: fullRoot.isConfigured && fullRoot.configuredEntities.length === 0

            PlasmaExtras.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.largeSpacing * 4
                iconName: "view-list-details"
                text: i18n("No Entities Added")
                explanation: i18n("Add lights, switches, fans, covers, or number sliders from your Home Assistant server.")
                helpfulAction: Kirigami.Action {
                    icon.name: "list-add"
                    text: i18n("Add Entities…")
                    onTriggered: fullRoot.configureRequested()
                }
            }
        }

        // Entity controls list
        PlasmaComponents3.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: fullRoot.isConfigured && fullRoot.configuredEntities.length > 0

            PlasmaComponents3.ScrollBar.horizontal.policy: PlasmaComponents3.ScrollBar.AlwaysOff

            ListView {
                id: entityListView
                clip: true
                topMargin: Kirigami.Units.smallSpacing
                bottomMargin: Kirigami.Units.smallSpacing
                spacing: 0
                model: fullRoot.configuredEntities

                delegate: EntityDelegate {
                    required property var modelData
                    width: entityListView.width
                    entityConfig: modelData
                    entityState: fullRoot.entityStates[modelData.entityId] || null
                    busy: Boolean(fullRoot.busyEntities[modelData.entityId])

                    onToggleRequested: (cfg, targetOn) => {
                        fullRoot.toggleRequested(cfg, targetOn);
                    }
                    onSliderCommitted: (cfg, val) => {
                        fullRoot.sliderCommitted(cfg, val);
                    }
                }
            }
        }
    }
}
