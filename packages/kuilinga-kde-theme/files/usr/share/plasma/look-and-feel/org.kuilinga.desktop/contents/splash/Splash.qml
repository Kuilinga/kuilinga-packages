import QtQuick
import QtQuick.Window

Rectangle {
    id: root
    gradient: Gradient {
        GradientStop { position: 0.0; color: "#070c10" }
        GradientStop { position: 0.55; color: "#0b151a" }
        GradientStop { position: 1.0; color: "#081a15" }
    }

    Item {
        id: container
        anchors.centerIn: parent
        width: 320
        height: 340

        Image {
            id: logo
            source: "../images/logo.png"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: 152
            height: 152
            fillMode: Image.PreserveAspectFit

            SequentialAnimation on opacity {
                loops: Animation.Infinite
                NumberAnimation { from: 0.78; to: 1.0; duration: 1400; easing.type: Easing.InOutQuad }
                NumberAnimation { from: 1.0; to: 0.78; duration: 1400; easing.type: Easing.InOutQuad }
            }
        }

        Text {
            id: titleText
            text: "KuilingaOS"
            color: "#f8fafc"
            font.pointSize: 21
            font.weight: Font.DemiBold
            font.family: "Inter"
            anchors.top: logo.bottom
            anchors.topMargin: 22
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Rectangle {
            id: progressBg
            width: 220
            height: 4
            color: "#16252b"
            radius: 2
            anchors.top: titleText.bottom
            anchors.topMargin: 18
            anchors.horizontalCenter: parent.horizontalCenter

            Rectangle {
                id: progressBar
                height: parent.height
                color: "#10b981"
                radius: parent.radius

                width: {
                    var stages = [0, 44, 88, 132, 176, 220];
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
                switch (stage) {
                    case 0: return "Initialisation...";
                    case 1: return "Démarrage des services...";
                    case 2: return "Chargement des modules...";
                    case 3: return "Configuration graphique...";
                    case 4: return "Lancement du bureau...";
                    default: return "Bienvenue !";
                }
            }
            color: "#94a3b8"
            font.pointSize: 9
            font.family: "Inter"
            anchors.top: progressBg.bottom
            anchors.topMargin: 14
            anchors.horizontalCenter: parent.horizontalCenter
        }
    }
}
