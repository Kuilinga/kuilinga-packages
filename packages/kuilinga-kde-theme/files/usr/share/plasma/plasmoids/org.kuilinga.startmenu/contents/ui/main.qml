import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.private.kicker as Kicker

PlasmoidItem {
    id: root

    property bool menuOpen: false
    property bool showAllApps: false
    property string searchQuery: ""

    readonly property color bgCard: "#F00B1220"
    readonly property color bgSurface: "#22FFFFFF"
    readonly property color bgTile: "#12FFFFFF"
    readonly property color bgTileHover: "#2810B981"
    readonly property color borderSubtle: "#1FFFFFFF"
    readonly property color borderAccent: "#8010B981"
    readonly property color accent: "#10B981"
    readonly property color accentLight: "#34D399"
    readonly property color textMain: "#F3F4F6"
    readonly property color textMuted: "#9CA3AF"

    preferredRepresentation: compactRepresentation

    // Permet au raccourci système Meta/Super d'ouvrir/fermer le menu
    onExpandedChanged: {
        if (expanded) {
            root.toggleMenu()
            root.expanded = false
        }
    }

    function toggleMenu() {
        if (menuOpen) {
            closeMenu()
        } else {
            openMenu()
        }
    }

    function openMenu() {
        searchQuery = ""
        searchField.text = ""
        showAllApps = false
        menuOpen = true
        overlay.show()
        overlay.requestActivate()
        focusTimer.restart()
    }

    function closeMenu() {
        menuOpen = false
        searchQuery = ""
        searchField.text = ""
        overlay.hide()
    }

    function launchAppOrCommand(desktopId, displayHint) {
        if (allAppsModel) {
            var needleId = String(desktopId || "").toLowerCase()
            var needleName = String(displayHint || "").toLowerCase()
            for (var i = 0; i < allAppsModel.count; i++) {
                var idx = allAppsModel.index(i, 0)
                var url = String(allAppsModel.data(idx, Qt.UserRole + 4) || "").toLowerCase()
                var favId = String(allAppsModel.data(idx, Qt.UserRole + 10) || "").toLowerCase()
                var disp = String(allAppsModel.data(idx, Qt.DisplayRole) || "").toLowerCase()
                if ((needleId && (url.indexOf(needleId) !== -1 || favId.indexOf(needleId) !== -1))
                    || (needleName && disp.indexOf(needleName) !== -1)) {
                    allAppsModel.trigger(i, "", null)
                    closeMenu()
                    return
                }
            }
        }
        // Repli : ouvrir la recherche pré-remplie si l'identifiant .desktop varie
        searchField.text = displayHint
        root.searchQuery = displayHint
        searchField.forceActiveFocus()
    }

    function triggerSystemAction(matchText) {
        if (!systemModel) return
        var needle = matchText.toLowerCase()
        for (var i = 0; i < systemModel.count; i++) {
            var idx = systemModel.index(i, 0)
            var label = String(systemModel.data(idx, Qt.DisplayRole) || "").toLowerCase()
            var actionId = String(systemModel.data(idx, Qt.UserRole + 10) || "").toLowerCase()
            if (label.indexOf(needle) !== -1 || actionId.indexOf(needle) !== -1) {
                systemModel.trigger(i, "", null)
                closeMenu()
                return
            }
        }
    }

    Timer {
        id: focusTimer
        interval: 40
        onTriggered: searchField.forceActiveFocus()
    }

    KCoreAddons.KUser {
        id: kuser
    }

    Kicker.RootModel {
        id: rootModel
        appNameFormat: 0
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: true
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: true
        showRecentDocs: false
        showPowerSession: false
    }

    readonly property var allAppsModel: rootModel.modelForRow(rootModel.count > 0 ? 0 : -1)

    Kicker.SystemModel {
        id: systemModel
    }

    Kicker.RunnerModel {
        id: runnerModel
        query: root.searchQuery
        mergeResults: true
        runners: ["krunner_services", "krunner_systemsettings", "krunner_sessions", "krunner_places"]
    }

    readonly property var pinnedApps: [
        { name: "Kuilinga Office", icon: "kuilinga-office", desktop: "kuilinga-office.desktop", cmd: "kuilinga-office" },
        { name: "Word",            icon: "kuilinga-word",   desktop: "kuilinga-word.desktop",   cmd: "kuilinga-word" },
        { name: "Excel",           icon: "kuilinga-excel",  desktop: "kuilinga-excel.desktop",  cmd: "kuilinga-excel" },
        { name: "PowerPoint",      icon: "kuilinga-powerpoint", desktop: "kuilinga-powerpoint.desktop", cmd: "kuilinga-powerpoint" },
        { name: "Navigateur",      icon: "firefox",         desktop: "firefox.desktop",         cmd: "firefox" },
        { name: "Fichiers",        icon: "system-file-manager", desktop: "org.kde.dolphin.desktop", cmd: "dolphin" },
        { name: "Terminal",        icon: "utilities-terminal", desktop: "org.kde.konsole.desktop", cmd: "konsole" },
        { name: "Centre contrôle", icon: "kuilinga-control-center", desktop: "kuilinga-control-center.desktop", cmd: "kuilinga-control-center" }
    ]

    // ── Bouton Démarrer fixé à gauche dans la barre des tâches ──────────────
    compactRepresentation: Item {
        id: compactItem
        implicitWidth: 44
        implicitHeight: 44

        Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            radius: 10
            color: root.menuOpen
                ? "#3310B981"
                : (buttonMouse.containsMouse ? "#22FFFFFF" : "transparent")
            border.width: root.menuOpen ? 1 : 0
            border.color: root.borderAccent

            Behavior on color { ColorAnimation { duration: 140 } }

            Image {
                anchors.centerIn: parent
                width: 26
                height: 26
                source: "file:///usr/share/pixmaps/kuilinga-logo.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleMenu()
        }
    }

    // ── Overlay plein écran transparent : menu flottant centré ──────────────
    Window {
        id: overlay
        visible: false
        color: "transparent"
        // Wayland requires a transient parent for Plasma applet popups.
        transientParent: root.Window.window
        flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
        x: Screen.virtualX
        y: Screen.virtualY
        width: Screen.width
        height: Screen.height

        onActiveChanged: {
            if (!active && root.menuOpen) {
                root.closeMenu()
            }
        }

        // Voile léger assombri ; clic en dehors = fermer
        Rectangle {
            anchors.fill: parent
            color: "#55000000"

            MouseArea {
                anchors.fill: parent
                onClicked: root.closeMenu()
            }
        }

        // Carte centrale KuilingaOS (style Windows 11 raffiné)
        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(680, parent.width - 48)
            height: Math.min(610, parent.height - 96)
            radius: 22
            color: root.bgCard
            border.width: 1
            border.color: root.borderSubtle
            clip: true

            // Empêcher la propagation du clic vers le fond
            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            // Lueur émeraude subtile en haut à gauche
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                width: 340
                height: 180
                radius: 170
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: "#2810B981" }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            Keys.onEscapePressed: root.closeMenu()

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 18

                // ── En-tête Kuilinga + onglets ──────────────────────────────
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Image {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        source: "file:///usr/share/pixmaps/kuilinga-logo.png"
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                    }

                    ColumnLayout {
                        spacing: 0
                        QQC2.Label {
                            text: "KuilingaOS"
                            color: root.textMain
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                        }
                        QQC2.Label {
                            text: "Menu Démarrer"
                            color: root.textMuted
                            font.pixelSize: 11
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Sélecteur Accueil / Toutes les apps
                    Rectangle {
                        height: 34
                        width: tabRow.implicitWidth + 8
                        radius: 17
                        color: "#14FFFFFF"
                        border.width: 1
                        border.color: root.borderSubtle

                        Row {
                            id: tabRow
                            anchors.centerIn: parent
                            spacing: 4

                            Rectangle {
                                width: homeLbl.implicitWidth + 24
                                height: 26
                                radius: 13
                                color: !root.showAllApps ? root.accent : "transparent"
                                Behavior on color { ColorAnimation { duration: 140 } }

                                QQC2.Label {
                                    id: homeLbl
                                    anchors.centerIn: parent
                                    text: "Accueil"
                                    color: !root.showAllApps ? "#03150E" : root.textMuted
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.showAllApps = false
                                        root.searchQuery = ""
                                        searchField.text = ""
                                    }
                                }
                            }

                            Rectangle {
                                width: allLbl.implicitWidth + 24
                                height: 26
                                radius: 13
                                color: root.showAllApps ? root.accent : "transparent"
                                Behavior on color { ColorAnimation { duration: 140 } }

                                QQC2.Label {
                                    id: allLbl
                                    anchors.centerIn: parent
                                    text: "Applications"
                                    color: root.showAllApps ? "#03150E" : root.textMuted
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.showAllApps = true
                                        root.searchQuery = ""
                                        searchField.text = ""
                                    }
                                }
                            }
                        }
                    }
                }

                // ── Barre de recherche ──────────────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    height: 44
                    radius: 22
                    color: "#16FFFFFF"
                    border.width: 1
                    border.color: searchField.activeFocus ? root.borderAccent : root.borderSubtle

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 10

                        Kirigami.Icon {
                            Layout.preferredWidth: 18
                            Layout.preferredHeight: 18
                            source: "search"
                            color: searchField.activeFocus ? root.accentLight : root.textMuted
                        }

                        TextInput {
                            id: searchField
                            Layout.fillWidth: true
                            color: root.textMain
                            font.pixelSize: 14
                            selectionColor: root.accent
                            selectedTextColor: "#03150E"
                            verticalAlignment: TextInput.AlignVCenter
                            onTextChanged: root.searchQuery = text
                            Keys.onEscapePressed: {
                                if (text.length > 0) {
                                    text = ""
                                } else {
                                    root.closeMenu()
                                }
                            }
                            Keys.onReturnPressed: {
                                if (root.searchQuery.length > 0 && runnerList.count > 0) {
                                    runnerModel.trigger(0, "", null)
                                    root.closeMenu()
                                }
                            }

                            QQC2.Label {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                text: "Rechercher une application, un fichier ou un paramètre…"
                                color: root.textMuted
                                font.pixelSize: 13
                                visible: searchField.text.length === 0
                            }
                        }

                        Kirigami.Icon {
                            Layout.preferredWidth: 16
                            Layout.preferredHeight: 16
                            source: "edit-clear"
                            color: root.textMuted
                            visible: searchField.text.length > 0
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    searchField.text = ""
                                    searchField.forceActiveFocus()
                                }
                            }
                        }
                    }
                }

                // ── Corps principal ─────────────────────────────────────────
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // 1. Résultats de recherche (KRunner)
                    ListView {
                        id: runnerList
                        anchors.fill: parent
                        visible: root.searchQuery.trim().length > 0
                        model: runnerModel
                        clip: true
                        spacing: 4

                        delegate: Rectangle {
                            width: runnerList.width
                            height: 48
                            radius: 12
                            color: itemMouse.containsMouse ? root.bgTileHover : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 12

                                Kirigami.Icon {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    source: model.decoration
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: model.display || ""
                                        color: root.textMain
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        elide: Text.ElideRight
                                    }
                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: model.description || ""
                                        color: root.textMuted
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                        visible: text.length > 0
                                    }
                                }
                            }

                            MouseArea {
                                id: itemMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    runnerModel.trigger(index, "", null)
                                    root.closeMenu()
                                }
                            }
                        }

                        QQC2.Label {
                            anchors.centerIn: parent
                            text: "Aucun résultat pour « " + root.searchQuery + " »"
                            color: root.textMuted
                            font.pixelSize: 13
                            visible: runnerList.count === 0
                        }
                    }

                    // 2. Vue Accueil : Épinglées + Raccourcis utiles
                    ColumnLayout {
                        anchors.fill: parent
                        visible: root.searchQuery.trim().length === 0 && !root.showAllApps
                        spacing: 18

                        RowLayout {
                            Layout.fillWidth: true
                            QQC2.Label {
                                text: "Épinglées"
                                color: root.textMain
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                            Item { Layout.fillWidth: true }
                            QQC2.Label {
                                text: "Tout afficher →"
                                color: root.accentLight
                                font.pixelSize: 12
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.showAllApps = true
                                }
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 4
                            rowSpacing: 12
                            columnSpacing: 12

                            Repeater {
                                model: root.pinnedApps

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 92
                                    radius: 14
                                    color: tileMouse.containsMouse ? root.bgTileHover : root.bgTile
                                    border.width: 1
                                    border.color: tileMouse.containsMouse ? root.borderAccent : root.borderSubtle

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    ColumnLayout {
                                        anchors.centerIn: parent
                                        spacing: 8
                                        Kirigami.Icon {
                                            Layout.alignment: Qt.AlignHCenter
                                            Layout.preferredWidth: 38
                                            Layout.preferredHeight: 38
                                            source: modelData.icon
                                        }
                                        QQC2.Label {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: modelData.name
                                            color: root.textMain
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                        }
                                    }

                                    MouseArea {
                                        id: tileMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.launchAppOrCommand(modelData.desktop, modelData.name)
                                    }
                                }
                            }
                        }

                        QQC2.Label {
                            text: "Accès rapide"
                            color: root.textMain
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            Layout.topMargin: 4
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            rowSpacing: 8
                            columnSpacing: 12

                            Repeater {
                                model: [
                                    { name: "Paramètres système", desc: "Écran, souris, pavé tactile", icon: "preferences-system", desktop: "systemsettings.desktop", cmd: "systemsettings" },
                                    { name: "Kuilinga PDF",       desc: "Lecture et annotation",       icon: "kuilinga-pdf",       desktop: "kuilinga-pdf.desktop",   cmd: "kuilinga-pdf" },
                                    { name: "Dossier personnel",  desc: "Documents et téléchargements", icon: "user-home",         desktop: "org.kde.dolphin.desktop", cmd: "dolphin" },
                                    { name: "Moniteur système",   desc: "CPU, mémoire et processus",   icon: "utilities-system-monitor", desktop: "org.kde.plasma-systemmonitor.desktop", cmd: "plasma-systemmonitor" }
                                ]

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 54
                                    radius: 12
                                    color: quickMouse.containsMouse ? root.bgTileHover : "transparent"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        spacing: 12

                                        Kirigami.Icon {
                                            Layout.preferredWidth: 28
                                            Layout.preferredHeight: 28
                                            source: modelData.icon
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            QQC2.Label {
                                                text: modelData.name
                                                color: root.textMain
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                            }
                                            QQC2.Label {
                                                text: modelData.desc
                                                color: root.textMuted
                                                font.pixelSize: 11
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: quickMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.launchAppOrCommand(modelData.desktop, modelData.name)
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }

                    // 3. Vue « Toutes les applications »
                    ListView {
                        id: allAppsList
                        anchors.fill: parent
                        visible: root.searchQuery.trim().length === 0 && root.showAllApps
                        model: root.allAppsModel
                        clip: true
                        spacing: 4

                        delegate: Rectangle {
                            width: allAppsList.width
                            height: 44
                            radius: 10
                            color: appMouse.containsMouse ? root.bgTileHover : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 12

                                Kirigami.Icon {
                                    Layout.preferredWidth: 26
                                    Layout.preferredHeight: 26
                                    source: model.decoration
                                }

                                QQC2.Label {
                                    Layout.fillWidth: true
                                    text: model.display || ""
                                    color: root.textMain
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: appMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.allAppsModel.trigger(index, "", null)
                                    root.closeMenu()
                                }
                            }
                        }
                    }
                }

                // ── Pied de menu : Utilisateur + Alimentation ───────────────
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: root.borderSubtle
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        width: 34
                        height: 34
                        radius: 17
                        color: "#2210B981"
                        border.width: 1
                        border.color: root.borderAccent
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 18
                            height: 18
                            source: "user-identity"
                            color: root.accentLight
                        }
                    }

                    QQC2.Label {
                        text: kuser.fullName && kuser.fullName.length > 0 ? kuser.fullName : kuser.loginName
                        color: root.textMain
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }

                    Item { Layout.fillWidth: true }

                    Repeater {
                        model: [
                            { icon: "system-lock-screen", tip: "Verrouiller", key: "lock" },
                            { icon: "system-reboot",      tip: "Redémarrer",  key: "reboot" },
                            { icon: "system-shutdown",    tip: "Éteindre",    key: "shutdown" }
                        ]

                        Rectangle {
                            width: 36
                            height: 36
                            radius: 10
                            color: pwrMouse.containsMouse ? root.bgTileHover : "transparent"

                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: 18
                                height: 18
                                source: modelData.icon
                                color: modelData.key === "shutdown" && pwrMouse.containsMouse ? "#F87171" : root.textMain
                            }

                            MouseArea {
                                id: pwrMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.triggerSystemAction(modelData.key)
                            }

                            QQC2.ToolTip.visible: pwrMouse.containsMouse
                            QQC2.ToolTip.text: modelData.tip
                        }
                    }
                }
            }
        }
    }
}
