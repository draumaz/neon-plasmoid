/*
 * SPDX-License-Identifier: MIT
 */

import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Connection")
        icon: "network-server"
        source: "config/ConfigGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Entities")
        icon: "view-list-details"
        source: "config/ConfigEntities.qml"
    }
}
