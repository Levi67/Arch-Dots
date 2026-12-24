// AgenticOS quick capture (SUPER+N, V4 #25): a short note -> the AgenticOS inbox (POST /api/inbox).
// Its own instance (qs --no-duplicate -p ~/.config/quickshell/aos-inbox.qml), so the main shell is never reloaded.
// Enter sends, Shift+Enter adds a line, Esc closes. Sending is done by scripts/aos-inbox-send (token file, curl).
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "theme"

ShellRoot {
    id: root
    readonly property string tokenFile: Quickshell.env("AOS_TOKEN_FILE") || ((Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/agenticos/web-token")
    property string status: ""        // feedback line under the field
    property bool sending: false
    property bool done: false

    FileView {
        id: tokenCheck
        path: root.tokenFile
        printErrors: false
        // only checks that the file is there; the token itself is read by the send script
        onLoadFailed: root.status = "Kein Token: " + root.tokenFile + " fehlt"
    }

    Process {
        id: sender
        property string out: ""
        stdout: StdioCollector { onStreamFinished: sender.out = text.trim() }
        onExited: (code) => {
            root.sending = false;
            if (code === 0) {
                root.done = true;
                root.status = "✓ im Inbox";
                closeTimer.start();
            } else if (code === 2) root.status = "Leer: nichts gesendet";
            else if (code === 3) root.status = "Kein Token: " + root.tokenFile + " fehlt";
            else if (code === 4) root.status = "AgenticOS nicht erreichbar";
            else root.status = "Abgelehnt (" + (sender.out || code) + ")";
        }
    }

    // scripts (and the end-to-end test) can fill + send: qs ipc -p ~/.config/quickshell/aos-inbox.qml call aosinbox send "text"
    IpcHandler {
        target: "aosinbox"
        function send(text: string): void {
            input.text = text;
            root.send();
        }
    }

    Timer { id: closeTimer; interval: 700; onTriggered: Qt.quit() }

    function send() {
        const text = input.text.trim();
        if (!text || sending || done) return;
        sending = true;
        status = "Sende …";
        sender.command = [Quickshell.shellDir + "/scripts/aos-inbox-send", text];
        sender.running = true;
    }

    PanelWindow {
        id: win
        implicitWidth: 560
        implicitHeight: card.height
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "aos-inbox"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle {
            id: card
            width: parent.width
            height: column.implicitHeight + 2 * 16
            color: Theme.barBackground
            radius: 20
            border.color: Qt.darker(Theme.accent, 1.6)
            border.width: 1

            Column {
                id: column
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                Text {
                    text: "Ins AgenticOS-Inbox"
                    color: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }

                TextArea {
                    id: input
                    width: parent.width
                    focus: true
                    wrapMode: TextEdit.Wrap
                    enabled: !root.done
                    placeholderText: "Was soll rein? (Enter sendet, Esc schließt)"
                    placeholderTextColor: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.45)
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.textSize
                    padding: 10
                    background: Rectangle {
                        color: Theme.background
                        radius: 12
                        border.width: 1
                        border.color: input.activeFocus ? Qt.darker(Theme.accent, 1.5) : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.1)
                    }
                    Component.onCompleted: forceActiveFocus()
                    Keys.onPressed: (e) => {
                        if (e.key === Qt.Key_Escape) {
                            Qt.quit();
                            e.accepted = true;
                        } else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier)) {
                            root.send();
                            e.accepted = true;
                        }
                    }
                }

                Text {
                    visible: root.status !== ""
                    text: root.status
                    color: root.done ? Theme.accent : Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }
            }
        }
    }
}
