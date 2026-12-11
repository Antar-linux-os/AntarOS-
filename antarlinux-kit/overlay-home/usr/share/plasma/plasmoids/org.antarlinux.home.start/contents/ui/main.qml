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

    // The menu shows the pins; this switches the same footprint to the full list
    // of installed programs. It goes back to the pins on every open, so the menu
    // always starts where a person expects it to.
    property bool browsing: false

    Kicker.SimpleFavoritesModel {
        id: pinned
        favorites: ["org.kde.dolphin.desktop", "firefox.desktop", "org.kde.konsole.desktop",
                    "antar-settings.desktop", "antar-store.desktop", "org.kde.kate.desktop"]
    }

    // Everything installed, not only the six pins. The pins answer "the programs
    // I use every day"; this answers "what else is on this computer", which the
    // search field cannot: a beginner who has never heard of VLC cannot type it.
    // RootModel with flat and showAllApps is the same model kickoff's dashboard
    // uses for its All Applications view.
    Kicker.RootModel {
        id: allApps
        autoPopulate: false
        appNameFormat: 0
        flat: true
        sorted: true
        showAllApps: true
        showAllAppsCategorized: false
        showTopLevelItems: false
        showSeparators: false
        showRecentApps: false
        appletInterface: root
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
                        root.browsing = false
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
        RowLayout {
            visible: !resultsView.visible
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.rightMargin: Kirigami.Units.largeSpacing
            PC3.Label {
                Layout.fillWidth: true
                text: root.browsing ? "كل التطبيقات" : "التطبيقات المثبّتة"
                horizontalAlignment: Text.AlignRight
            }
            PC3.Button {
                text: root.browsing ? "رجوع" : "كل التطبيقات"
                icon.name: root.browsing ? "go-previous" : "view-applications"
                display: PC3.Button.TextBesideIcon
                flat: true
                onClicked: {
                    root.browsing = !root.browsing
                    if (root.browsing) {
                        allApps.refresh()
                    }
                }
            }
        }
        ListView {
            id: appListView
            visible: root.browsing && !resultsView.visible
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.rightMargin: Kirigami.Units.largeSpacing
            Layout.preferredHeight: Kirigami.Units.gridUnit * 8
            clip: true
            model: allApps
            delegate: PC3.Button {
                required property int index
                required property var model
                width: ListView.view.width
                text: model.display ?? ""
                icon.name: (typeof model.decoration === "string" && model.decoration.length > 0)
                    ? model.decoration : "application-x-executable"
                display: PC3.Button.TextBesideIcon
                flat: true
                onClicked: {
                    // A flat model has no children, so a row is a program. The
                    // guard stays for the case where the model answers with a
                    // category: opening it is not something this menu does, and a
                    // silent no-op is better than a click that does nothing visible
                    // while claiming to launch.
                    if (model.hasChildren === true) {
                        return
                    }
                    if (allApps.trigger(index, "", null)) {
                        root.expanded = false
                    }
                }
            }
        }
        PC3.Label {
            visible: root.browsing && appListView.count === 0 && !resultsView.visible
            text: "لا توجد تطبيقات"
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.rightMargin: Kirigami.Units.largeSpacing
        }
        GridLayout {
            visible: !resultsView.visible && !root.browsing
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
