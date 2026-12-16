import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Qt.labs.folderlistmodel

Rectangle {
    id: root
    width: 1280
    height: 720
    color: "#060b0f"

    property string accent: (config && config.accentColor) ? config.accentColor : "#10b981"
    property string accentSoft: (config && config.accentSecondary) ? config.accentSecondary : "#34d399"
    property string fontName: (config && config.fontFamily) ? config.fontFamily : "Inter"
    readonly property bool softwareRendering: GraphicsInfo.api === GraphicsInfo.Software
    readonly property bool useRandomWallpaper: config && (config.useRandomWallpaper === true || String(config.useRandomWallpaper).toLowerCase() === "true")
    property string selectedWallpaper: (config && config.background && String(config.background).length > 0)
                                       ? ("file://" + config.background)
                                       : ((config && config.fallbackBackground) ? ("file://" + config.fallbackBackground) : "")
    property int currentUserIdx: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int currentSessionIdx: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string statusMessage: ""
    property bool hasError: false

    // Sélection aléatoire d'un fond d'écran depuis /usr/share/wallpapers/kuilinga-collection (si useRandomWallpaper=true)
    FolderListModel {
        id: wallModel
        folder: (config && config.wallpaperDir) ? ("file://" + config.wallpaperDir) : "file:///usr/share/wallpapers/kuilinga-collection"
        nameFilters: ["*.webp", "*.jpg", "*.jpeg", "*.png", "*.svg"]
        showDirs: false
        onCountChanged: {
            if (root.useRandomWallpaper && count > 0) {
                var idx = Math.floor(Math.random() * count)
                root.selectedWallpaper = wallModel.get(idx, "fileUrl")
            }
        }
    }

    // Image de fond plein écran + flou verre dépoli façon Hyprlock (compatible GPU + rendu logiciel VM)
    Image {
        id: bgSource
        anchors.fill: parent
        source: root.selectedWallpaper
        fillMode: Image.PreserveAspectCrop
        smooth: true
        visible: root.softwareRendering
        opacity: root.softwareRendering ? 0.65 : 1.0
        asynchronous: false
    }

    MultiEffect {
        anchors.fill: bgSource
        source: bgSource
        visible: !root.softwareRendering
        blurEnabled: true
        blurMax: 64
        blur: 0.72
        brightness: -0.06
        saturation: 0.08
    }

    // Voile dégradé subtil pour garantir un contraste WCAG AA sur tout fond aléatoire
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#5204080c" }
            GradientStop { position: 0.5; color: "#3d060c11" }
            GradientStop { position: 1.0; color: "#6804080c" }
        }
    }

    // Mise à jour de l'horloge toutes les secondes (format français garanti)
    Timer {
        id: clockTimer
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var now = new Date()
            var fr = Qt.locale("fr_FR")
            timeLabel.text = fr.toString(now, "HH:mm")
            var day = fr.toString(now, "dddd")
            var rest = fr.toString(now, "dd MMMM")
            dateLabel.text = day.charAt(0).toUpperCase() + day.slice(1) + "  ·  " + rest
        }
    }

    // Connexions SDDM
    Connections {
        target: sddm
        function onLoginFailed() {
            root.hasError = true
            root.statusMessage = "Échec de l'authentification"
            passwordField.text = ""
            passwordField.forceActiveFocus()
            shakeAnim.restart()
        }
        function onLoginSucceeded() {
            root.hasError = false
            root.statusMessage = ""
        }
    }

    function selectedUserName() {
        if (userModel.count > 0) {
            var n = userModel.data(userModel.index(root.currentUserIdx, 0), Qt.UserRole + 1)
            if (n && n.length > 0) return n
        }
        return userModel.lastUser || "kuilinga"
    }

    function submitLogin() {
        root.hasError = false
        root.statusMessage = ""
        sddm.login(selectedUserName(), passwordField.text, root.currentSessionIdx)
    }

    // Bloc central minimaliste façon Hyprlock (horloge + date + pill mot de passe)
    Column {
        id: centerColumn
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -24
        spacing: 0
        width: 380

        Text {
            id: timeLabel
            anchors.horizontalCenter: parent.horizontalCenter
            text: "12:00"
            font.family: root.fontName
            font.pixelSize: 82
            font.weight: Font.Light
            font.letterSpacing: -2
            color: "#f8fafc"
        }

        Text {
            id: dateLabel
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 2
            text: "Mercredi  ·  16 décembre"
            font.family: root.fontName
            font.pixelSize: 16
            font.weight: Font.Normal
            color: "#cbd5e1"
            opacity: 0.88
        }

        Item { width: 1; height: 42 }

        // Badge utilisateur discret (sans gros cercle Breeze)
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Rectangle {
                width: 8
                height: 8
                radius: 4
                color: root.accent
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                id: userLabel
                text: (userModel.count > 0)
                      ? (userModel.data(userModel.index(root.currentUserIdx, 0), Qt.UserRole + 2)
                         || userModel.data(userModel.index(root.currentUserIdx, 0), Qt.UserRole + 1))
                      : "Kuilinga"
                font.family: root.fontName
                font.pixelSize: 14
                font.weight: Font.Medium
                color: "#e2e8f0"
            }
        }

        Item { width: 1; height: 14 }

        // Champ mot de passe pill arrondi (300x52, radius 14, bordure émeraude au focus)
        Rectangle {
            id: inputContainer
            anchors.horizontalCenter: parent.horizontalCenter
            width: 316
            height: 52
            radius: 14
            color: "#bf0c141b"
            border.width: 2
            border.color: root.hasError ? "#ef4444" : (passwordField.activeFocus ? root.accent : "#3894a3b8")

            Behavior on border.color { ColorAnimation { duration: 180 } }

            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: inputContainer; property: "anchors.horizontalCenterOffset"; to: -10; duration: 55 }
                NumberAnimation { target: inputContainer; property: "anchors.horizontalCenterOffset"; to: 10; duration: 55 }
                NumberAnimation { target: inputContainer; property: "anchors.horizontalCenterOffset"; to: -6; duration: 55 }
                NumberAnimation { target: inputContainer; property: "anchors.horizontalCenterOffset"; to: 0; duration: 55 }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 8
                spacing: 8

                TextField {
                    id: passwordField
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    placeholderText: "Saisir le mot de passe"
                    placeholderTextColor: "#80cbd5e1"
                    color: "#f8fafc"
                    font.family: root.fontName
                    font.pixelSize: 14
                    verticalAlignment: TextInput.AlignVCenter
                    background: Item {}
                    focus: true
                    Keys.onReturnPressed: root.submitLogin()
                    Keys.onEnterPressed: root.submitLogin()
                }

                Rectangle {
                    width: 36
                    height: 36
                    radius: 10
                    color: submitMouse.containsMouse ? root.accentSoft : root.accent

                    Behavior on color { ColorAnimation { duration: 140 } }

                    Text {
                        anchors.centerIn: parent
                        text: "→"
                        font.pixelSize: 16
                        font.weight: Font.Bold
                        color: "#04100c"
                    }

                    MouseArea {
                        id: submitMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.submitLogin()
                    }
                }
            }
        }

        Item { width: 1; height: 12 }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.statusMessage
            font.family: root.fontName
            font.pixelSize: 12
            color: root.hasError ? "#f87171" : "#94a3b8"
            visible: text.length > 0
        }
    }

    // Marque discrète en bas à gauche
    Row {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 28
        anchors.bottomMargin: 22
        spacing: 8
        opacity: 0.72

        Rectangle {
            width: 8
            height: 8
            radius: 4
            color: root.accent
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: "KuilingaOS"
            font.family: root.fontName
            font.pixelSize: 13
            font.weight: Font.Medium
            color: "#e2e8f0"
        }
    }

    // Actions d'alimentation minimalistes en bas à droite (pills verre dépoli)
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 28
        anchors.bottomMargin: 20
        spacing: 8

        Repeater {
            model: [
                { label: "Veille", action: "suspend", enabled: sddm.canSuspend },
                { label: "Redémarrer", action: "reboot", enabled: sddm.canReboot },
                { label: "Éteindre", action: "poweroff", enabled: sddm.canPowerOff }
            ]

            Rectangle {
                visible: modelData.enabled
                height: 32
                width: btnLbl.implicitWidth + 24
                radius: 10
                color: pMouse.containsMouse ? "#4010b981" : "#900f1720"
                border.width: 1
                border.color: pMouse.containsMouse ? root.accent : "#3094a3b8"

                Behavior on color { ColorAnimation { duration: 140 } }

                Text {
                    id: btnLbl
                    anchors.centerIn: parent
                    text: modelData.label
                    font.family: root.fontName
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: pMouse.containsMouse ? "#f8fafc" : "#cbd5e1"
                }

                MouseArea {
                    id: pMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (modelData.action === "suspend") sddm.suspend()
                        else if (modelData.action === "reboot") sddm.reboot()
                        else if (modelData.action === "poweroff") sddm.powerOff()
                    }
                }
            }
        }
    }

    Component.onCompleted: {
        passwordField.forceActiveFocus()
    }
}
