import QtQuick
import QtQuick.Window

Rectangle {
    id: root
    color: "#0c1017"

    Image {
        id: bg
        source: "../images/background.jpg"
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        opacity: 0.25
    }

    Item {
        id: container
        anchors.centerIn: parent
        width: 320
        height: 360

        Image {
            id: logo
            source: "../images/logo.png"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: 160
            height: 160
            fillMode: Image.PreserveAspectFit

            SequentialAnimation on opacity {
                loops: Animation.Infinite
                NumberAnimation { from: 0.7; to: 1.0; duration: 1500; easing.type: Easing.InOutQuad }
                NumberAnimation { from: 1.0; to: 0.7; duration: 1500; easing.type: Easing.InOutQuad }
            }
        }

        Text {
            id: titleText
            text: "KuilingaOS"
            color: "#ffffff"
            font.pointSize: 22
            font.bold: true
            font.family: "Inter"
            anchors.top: logo.bottom
            anchors.topMargin: 25
            anchors.horizontalCenter: parent.horizontalCenter
        }

        // Beautiful glow cyan progress bar
        Rectangle {
            id: progressBg
            width: 240
            height: 4
            color: "#1c2230"
            radius: 2
            anchors.top: titleText.bottom
            anchors.topMargin: 20
            anchors.horizontalCenter: parent.horizontalCenter

            Rectangle {
                id: progressBar
                height: parent.height
                color: "#10b981"
                radius: parent.radius
                
                // stage is a global variable injected by ksplashqml showing the startup step (0 to 5)
                width: {
                    var stages = [0, 48, 96, 144, 192, 240];
                    var s = Math.min(Math.max(0, stage), 5);
                    return stages[s];
                }
                
                Behavior on width {
                    NumberAnimation { duration: 250; easing.type: Easing.OutQuad }
                }
            }
        }

        Text {
            text: {
                switch(stage) {
                    case 0: return "Initialisation...";
                    case 1: return "Démarrage des services...";
                    case 2: return "Chargement des modules...";
                    case 3: return "Configuration graphique...";
                    case 4: return "Lancement du bureau...";
                    default: return "Bienvenue !";
                }
            }
            color: "#8a99ad"
            font.pointSize: 9
            font.family: "Inter"
            anchors.top: progressBg.bottom
            anchors.topMargin: 15
            anchors.horizontalCenter: parent.horizontalCenter
        }
    }
}
