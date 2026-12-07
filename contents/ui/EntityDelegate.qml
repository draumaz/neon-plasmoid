/*
 * SPDX-License-Identifier: MIT
 */

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

import "../code/haApi.js" as HaApi

Item {
    id: delegateRoot

    required property var entityConfig
    required property var entityState
    property bool busy: false

    onBusyChanged: {
        if (!busy) {
            entitySlider.pendingSliderCommit = false;
        }
    }

    signal toggleRequested(var entityConfig, bool targetOn)
    signal sliderCommitted(var entityConfig, real value)

    readonly property var controls: HaApi.resolveControls(entityConfig, entityState)
    readonly property string friendlyName: HaApi.getFriendlyName(entityConfig, entityState)
    readonly property string iconName: HaApi.getIconName(entityConfig, entityState, controls.isOn)
    readonly property var iconSource: iconName.endsWith(".svg")
        ? Qt.resolvedUrl("../icons/" + iconName)
        : iconName

    implicitHeight: contentColumn.implicitHeight + Kirigami.Units.smallSpacing * 4

    // Subtle card background
    Rectangle {
        anchors {
            fill: parent
            leftMargin: Kirigami.Units.smallSpacing
            rightMargin: Kirigami.Units.smallSpacing
            topMargin: Math.round(Kirigami.Units.smallSpacing / 2)
            bottomMargin: Math.round(Kirigami.Units.smallSpacing / 2)
        }
        radius: Kirigami.Units.cornerRadius
        color: Kirigami.Theme.backgroundColor
        border.width: 1
        border.color: controls.isOn && !controls.isUnavailable
            ? Qt.alpha(Kirigami.Theme.highlightColor, 0.45)
            : Qt.alpha(Kirigami.Theme.textColor, 0.12)
        opacity: controls.isUnavailable ? 0.65 : 1.0
    }

    ColumnLayout {
        id: contentColumn
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing
            rightMargin: Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing
        }
        spacing: Kirigami.Units.smallSpacing

        // Top row: Icon, Name + State, Toggle / Action button
        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.mediumSpacing

            Kirigami.Icon {
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                source: delegateRoot.iconSource
                fallback: "go-home-symbolic"
                isMask: true
                color: delegateRoot.controls.isUnavailable
                    ? Kirigami.Theme.disabledTextColor
                    : (delegateRoot.controls.isOn ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor)
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    text: delegateRoot.friendlyName
                    elide: Text.ElideRight
                    font.weight: Font.Medium
                }

                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    text: {
                        if (delegateRoot.controls.hasSlider && (entitySlider.pressed || entitySlider.pendingSliderCommit)) {
                            const unit = delegateRoot.controls.sliderUnit;
                            const suffix = unit ? (unit === "%" || unit === "°" ? unit : " " + unit) : "";
                            return HaApi.formatNumber(entitySlider.value, delegateRoot.controls.sliderStep) + suffix;
                        }
                        return delegateRoot.controls.stateText;
                    }
                    elide: Text.ElideRight
                    font: Kirigami.Theme.smallFont
                    opacity: 0.7
                }
            }

            PlasmaComponents3.BusyIndicator {
                visible: delegateRoot.busy
                running: delegateRoot.busy
                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                Layout.preferredHeight: Kirigami.Units.iconSizes.small
            }

            PlasmaComponents3.Button {
                visible: delegateRoot.controls.isActionButton
                enabled: !delegateRoot.controls.isUnavailable && !delegateRoot.busy
                text: delegateRoot.controls.domain === "scene" ? i18n("Activate") : i18n("Run")
                onClicked: delegateRoot.toggleRequested(delegateRoot.entityConfig, true)
            }

            PlasmaComponents3.Switch {
                visible: delegateRoot.controls.hasToggle
                enabled: !delegateRoot.controls.isUnavailable && !delegateRoot.busy
                checked: delegateRoot.controls.isOn
                onToggled: delegateRoot.toggleRequested(delegateRoot.entityConfig, checked)
            }
        }

        // Bottom row: Slider (for dimmable lights, fans, covers, input_number, climate, media_player, etc.)
        RowLayout {
            visible: delegateRoot.controls.hasSlider
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.Slider {
                id: entitySlider
                Layout.fillWidth: true
                enabled: !delegateRoot.controls.isUnavailable && !delegateRoot.busy
                from: delegateRoot.controls.sliderMin
                to: delegateRoot.controls.sliderMax
                stepSize: delegateRoot.controls.sliderStep
                live: true

                property bool userInteracting: false
                property bool pendingSliderCommit: false

                // Keep slider synced with server state when user is not dragging or waiting for a commit
                Binding {
                    target: entitySlider
                    property: "value"
                    value: delegateRoot.controls.sliderValue
                    when: !entitySlider.pressed && !entitySlider.userInteracting && !entitySlider.pendingSliderCommit && !keyboardCommitTimer.running && !delegateRoot.busy
                }

                Timer {
                    id: keyboardCommitTimer
                    interval: 250
                    repeat: false
                    onTriggered: {
                        entitySlider.pendingSliderCommit = true;
                        delegateRoot.sliderCommitted(delegateRoot.entityConfig, entitySlider.value);
                        entitySlider.userInteracting = false;
                    }
                }

                onPressedChanged: {
                    if (pressed) {
                        userInteracting = true;
                        keyboardCommitTimer.stop();
                    } else if (userInteracting) {
                        pendingSliderCommit = true;
                        delegateRoot.sliderCommitted(delegateRoot.entityConfig, value);
                        userInteracting = false;
                    }
                }

                onMoved: {
                    // Handle keyboard/wheel adjustments when not mouse-dragging
                    if (!pressed) {
                        userInteracting = true;
                        keyboardCommitTimer.restart();
                    }
                }
            }

            PlasmaComponents3.Label {
                Layout.minimumWidth: Kirigami.Units.gridUnit * 2.5
                horizontalAlignment: Text.AlignRight
                font: Kirigami.Theme.smallFont
                opacity: 0.8
                text: {
                    const unit = delegateRoot.controls.sliderUnit;
                    const suffix = unit ? (unit === "%" || unit === "°" ? unit : " " + unit) : "";
                    return HaApi.formatNumber(entitySlider.value, delegateRoot.controls.sliderStep) + suffix;
                }
            }
        }
    }
}
