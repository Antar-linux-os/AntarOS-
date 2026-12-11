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

    Kicker.RunnerModel {
        id: searchResults
        appletInterface: root
        mergeResults: true
        runners: ["krunner_services"]
    }
    Kicker.SimpleFavoritesModel {
        id: powerActions
        favorites: ["lock-screen", "reboot", "shutdown"]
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
        PC3.TextField {
            id: searchField
            placeholderText: "ابحث عن تطبيق"
            Accessible.name: placeholderText
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.rightMargin: Kirigami.Units.largeSpacing
            onTextChanged: searchResults.query = text.trim()
            onAccepted: {
                const matches = searchResults.modelForRow(0)
                if (matches && matches.trigger(0, "", null)) root.expanded = false
            }
            Connections {
                target: root
                function onExpandedChanged() {
                    if (root.expanded) {
                        searchField.clear()
                        searchField.forceActiveFocus()
                    }
                }
            }
        }
        ListView {
            id: resultsView
            // The runner builds its results model asynchronously, so asking for
            // row 0 the moment the field becomes non-empty answers null and the
            // box stayed empty under the typed word. The binding now depends on
            // the runner's own count, which changes when the model appears, and
            // the list hides itself while it has nothing to show, so the pinned
            // grid stays visible instead of a blank rectangle.
            visible: searchField.text.trim().length > 0 && count > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 8
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.rightMargin: Kirigami.Units.largeSpacing
            clip: true
            model: searchResults.count > 0 ? searchResults.modelForRow(0) : null
            delegate: PC3.Button {
                required property int index
                required property var model
                width: ListView.view.width
                text: model.display
                onClicked: {
                    if (resultsView.model.trigger(index, "", null)) root.expanded = false
                }
            }
        }
        PC3.Label {
            visible: !resultsView.visible
            text: "التطبيقات المثبّتة"
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.rightMargin: Kirigami.Units.largeSpacing
        }
        GridLayout {
            visible: !resultsView.visible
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
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.rightMargin: Kirigami.Units.largeSpacing
            Layout.bottomMargin: Kirigami.Units.largeSpacing
            Repeater {
                model: powerActions
                delegate: PC3.Button {
                    required property int index
                    required property var model
                    Layout.fillWidth: true
                    text: model.display
                    icon.name: typeof model.decoration === "string" ? model.decoration : "system-shutdown"
                    onClicked: {
                        if (powerActions.trigger(index, "", null)) root.expanded = false
                    }
                }
            }
        }
    }
}
