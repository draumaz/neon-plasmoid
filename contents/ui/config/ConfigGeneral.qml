/*
 * SPDX-License-Identifier: MIT
 */

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

import "../../code/haApi.js" as HaApi

KCM.SimpleKCM {
    id: configGeneral

    property alias cfg_serverUrl: serverUrlField.text
    property alias cfg_accessToken: accessTokenField.text
    property alias cfg_pollInterval: pollIntervalSpinBox.value

    property bool testingConnection: false
    property string testStatusText: ""
    property int testStatusType: Kirigami.MessageType.Information

    Kirigami.FormLayout {
        QQC2.TextField {
            id: serverUrlField
            Kirigami.FormData.label: i18n("Server URL:")
            Layout.fillWidth: true
            placeholderText: i18n("http://homeassistant.local:8123")
            inputMethodHints: Qt.ImhUrlCharactersOnly
        }

        Kirigami.PasswordField {
            id: accessTokenField
            Kirigami.FormData.label: i18n("Access Token:")
            Layout.fillWidth: true
            placeholderText: i18n("Long-Lived Access Token")
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font: Kirigami.Theme.smallFont
            opacity: 0.75
            text: i18n("Generate a Long-Lived Access Token in Home Assistant under your Profile → Security.")
        }

        QQC2.SpinBox {
            id: pollIntervalSpinBox
            Kirigami.FormData.label: i18n("Refresh Interval:")
            from: 2
            to: 300
            stepSize: 1
            textFromValue: function (value) {
                return i18np("%1 second", "%1 seconds", value);
            }
            valueFromText: function (text) {
                return parseInt(text, 10) || 10;
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Connection:")
            spacing: Kirigami.Units.smallSpacing

            QQC2.Button {
                text: i18n("Test Connection")
                icon.name: "network-connect"
                enabled: !configGeneral.testingConnection
                    && HaApi.normalizeUrl(serverUrlField.text).length > 0
                    && accessTokenField.text.trim().length > 0
                onClicked: {
                    configGeneral.testingConnection = true;
                    configGeneral.testStatusText = "";
                    HaApi.testConnection(serverUrlField.text, accessTokenField.text, function (res) {
                        configGeneral.testingConnection = false;
                        configGeneral.testStatusType = Kirigami.MessageType.Positive;
                        configGeneral.testStatusText = (res && res.message)
                            ? i18n("Connected: %1", res.message)
                            : i18n("Connected to Home Assistant.");
                    }, function (err) {
                        configGeneral.testingConnection = false;
                        configGeneral.testStatusType = Kirigami.MessageType.Error;
                        configGeneral.testStatusText = err;
                    });
                }
            }

            QQC2.BusyIndicator {
                visible: configGeneral.testingConnection
                running: configGeneral.testingConnection
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
            }
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: configGeneral.testStatusText.length > 0
            type: configGeneral.testStatusType
            text: configGeneral.testStatusText
        }
    }
}
