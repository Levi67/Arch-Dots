// Galaxy Buds handoff (seuil): on = the PC takes the Buds from the phone when it plays audio
// (seuil.service) and the default output follows them (buds-autosink.service). The toggle
// enables/disables seuil.service (buds-autosink follows it), so the choice survives a reboot.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // buds-autosink.service is BindsTo= + WantedBy=seuil.service, so it follows seuil
    readonly property var units: ["seuil.service"]
    property bool on: false
    property bool available: false        // seuil.service is installed

    function toggle() {
        setOn(!on);
    }
    function setOn(v) {
        on = v;               // optimistic; the next poll confirms it
        worker.command = ["systemctl", "--user", v ? "enable" : "disable", "--now"].concat(units);
        worker.running = true;
    }

    Process {
        id: worker
        onExited: poll.restart()
    }

    Process {
        id: statusProc
        // prints "active"/"inactive"/... for seuil, or nothing when the unit file is missing
        command: ["sh", "-c", "systemctl --user cat seuil.service >/dev/null 2>&1 && systemctl --user is-active seuil.service"]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = text.trim();
                root.available = s !== "";
                if (!worker.running)
                    root.on = s === "active" || s === "activating";
            }
        }
    }

    Timer {
        id: poll
        interval: 5000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: statusProc.running = true
    }
}
