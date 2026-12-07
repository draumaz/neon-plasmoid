/*
 * SPDX-License-Identifier: MIT
 */

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

Item {
    id: compactRoot

    required property bool hasError
    required property int activeCount
    required property bool expanded

    signal toggleExpanded()

    readonly property bool inPanel: [
        PlasmaCore.Types.TopEdge,
        PlasmaCore.Types.RightEdge,
        PlasmaCore.Types.BottomEdge,
        PlasmaCore.Types.LeftEdge,
    ].includes(Plasmoid.location)

    Layout.minimumWidth: Kirigami.Units.iconSizes.small
    Layout.minimumHeight: Kirigami.Units.iconSizes.small

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton

        onClicked: {
            compactRoot.toggleExpanded();
        }
    }

    Kirigami.Icon {
        id: trayIcon
        anchors.fill: parent
        source: compactRoot.inPanel ? "go-home-symbolic" : "go-home"
        active: mouseArea.containsMouse || compactRoot.expanded
        roundToIconSize: false
    }

    // Subtle badge dot for error or active entities
    Rectangle {
        visible: compactRoot.hasError || compactRoot.activeCount > 0
        width: Math.max(6, Math.round(parent.width * 0.24))
        height: width
        radius: width / 2
        anchors {
            right: parent.right
            bottom: parent.bottom
            margins: 1
        }
        color: compactRoot.hasError ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.highlightColor
        border.width: 1
        border.color: Kirigami.Theme.backgroundColor
    }
}
