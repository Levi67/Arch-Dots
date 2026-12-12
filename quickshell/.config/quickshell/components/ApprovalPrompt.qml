// components/ApprovalPrompt.qml
// Yes/no prompt for the voice assistant (written by ~/bin/approval-mcp.py). When Claude wants to
// edit or delete one of your files, this appears next to the voice bubble, plays a sound and
// reads the request aloud. Hidden (zero width) when nothing is pending.
import QtQuick
import Quickshell
import "../theme"

Item {
    id: root

    // ---- settings ----
    property string iconFont: "JetBrainsMono Nerd Font"
    property color yesColor: "#98C379"
    property color noColor: "#E06C75"

    // ---- current request (watched once in BarData, which also announces it) ----
    readonly property string title: BarData.approvalTitle
    readonly property bool pending: BarData.approvalPending

    visible: pending
    implicitHeight: Theme.bubbleHeight
    implicitWidth: pending ? row.implicitWidth : 0


    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.title
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize + 1
            font.weight: Font.Bold
            elide: Text.ElideRight
            width: Math.min(implicitWidth, 220)
        }

        Repeater {
            model: [
                { reply: "yes", glyph: 0xf012c, color: root.yesColor },
                { reply: "no", glyph: 0xf0156, color: root.noColor }
            ]

            Rectangle {
                required property var modelData
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.bubbleHeight - 8
                height: width
                radius: width / 2
                color: mouse.containsMouse ? modelData.color : Qt.alpha(modelData.color, 0.25)

                Behavior on color {
                    ColorAnimation { duration: 120 }
                }

                Text {
                    anchors.centerIn: parent
                    text: String.fromCodePoint(parent.modelData.glyph)
                    font.family: root.iconFont
                    font.pixelSize: 14
                    color: mouse.containsMouse ? Theme.background : parent.modelData.color
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: BarData.answerApproval(parent.modelData.reply)
                }
            }
        }
    }
}
