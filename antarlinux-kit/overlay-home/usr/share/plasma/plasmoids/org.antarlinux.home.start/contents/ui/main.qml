// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker

PlasmoidItem {
    id: root
    Plasmoid.icon: "antar-start"
    preferredRepresentation: compactRepresentation

    Kicker.SimpleFavoritesModel {
        id: pinned
        favorites: ["org.kde.dolphin.desktop", "firefox.desktop", "org.kde.konsole.desktop",
                    "antar-settings.desktop", "antar-store.desktop", "org.kde.kate.desktop"]
    }

    compactRepresentation: PC3.ToolButton {
        Layout.minimumWidth: Kirigami.Units.iconSizes.medium
        Layout.minimumHeight: Kirigami.Units.iconSizes.medium
        icon.name: "antar-start"
        Accessible.name: "ابدأ"
        onClicked: root.expanded = !root.expanded
    }

    fullRepresentation: ColumnLayout {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 23
        Layout.minimumHeight: Kirigami.Units.gridUnit * 13
        spacing: Kirigami.Units.largeSpacing
        LayoutMirroring.enabled: true
        LayoutMirroring.childrenInherit: true

        PC3.Label {
            text: "ابدأ"
            font.bold: true
            font.pointSize: 16
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.rightMargin: Kirigami.Units.largeSpacing
            Layout.topMargin: Kirigami.Units.largeSpacing
        }
        PC3.Label {
            text: "التطبيقات المثبّتة"
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.rightMargin: Kirigami.Units.largeSpacing
        }
        GridLayout {
            columns: 3
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.rightMargin: Kirigami.Units.largeSpacing
            Layout.bottomMargin: Kirigami.Units.largeSpacing
            rowSpacing: Kirigami.Units.smallSpacing
            columnSpacing: Kirigami.Units.smallSpacing
            Repeater {
                model: pinned
                delegate: PC3.Button {
                    required property int index
                    required property var model
                    Layout.fillWidth: true
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 7
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 3
                    text: model.display
                    icon.name: typeof model.decoration === "string" ? model.decoration : "application-x-executable"
                    display: PC3.Button.TextBesideIcon
                    onClicked: {
                        if (pinned.trigger(index, "", null)) root.expanded = false
                    }
                }
            }
        }
        Item { Layout.fillHeight: true }
    }
}
