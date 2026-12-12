// components/SystemStats.qml
import QtQuick
import "../theme"

Row {
    id: root
    spacing: 12

    // ---- settings ----
    // from the settings window (Theme -> Bar -> System stats)
    readonly property int hotTemp: Config.bar.get("stats.hotTemp", 80)          // temps at/above this turn accent colored
    readonly property bool showGpuTemp: Config.bar.get("stats.gpuTemp", false)  // false = GPU usage %, true = GPU temperature
    property string iconFont: ShellState.iconFont   // always the Nerd Font, so the icons keep their size whatever Theme.fontFamily is
    property int textSize: Theme.textSize

    // ---- values (one shared loop in BarData) ----
    readonly property int cpu: BarData.cpu
    readonly property int cpuTemp: BarData.cpuTemp
    readonly property real ramGb: BarData.ramGb
    readonly property int gpu: BarData.gpu
    readonly property int gpuTemp: BarData.gpuTemp

    // ---- one "icon + value" item ----
    component Stat: Row {
        property string icon
        property string value
        property color valueColor: Theme.text
        spacing: 5
        anchors.verticalCenter: parent.verticalCenter

        Text {
            text: parent.icon
            color: Theme.accent
            font.pixelSize: root.textSize - 2
            font.family: root.iconFont
            height: Theme.bubbleHeight
            verticalAlignment: Text.AlignVCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 0      // nudge icon: negative = up, positive = down
        }
        Text {
            text: parent.value
            color: parent.valueColor
            font.pixelSize: root.textSize - 2
            font.family: Theme.fontFamily
            font.weight: Font.Bold
            height: Theme.bubbleHeight
            verticalAlignment: Text.AlignVCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 0      // nudge text: negative = up, positive = down
        }
    }

    // CPU usage
    Stat {
        visible: Config.bar.get("stats.cpu", true)
        icon: "\uf2db"
        value: root.cpu + "%"
    }

    // CPU temperature
    Stat {
        visible: Config.bar.get("stats.cpuTemp", true)
        icon: "\uf2c9"
        value: root.cpuTemp + "°C"
        valueColor: root.cpuTemp >= root.hotTemp ? Theme.accent : Theme.text
    }

    // RAM used (gauge icon)
    Stat {
        visible: Config.bar.get("stats.ram", true)
        icon: "\udb81\udcc5"
        value: root.ramGb.toFixed(1) + "GB"
    }

    // GPU (usage % or temperature)
    Stat {
        visible: Config.bar.get("stats.gpu", true)
        icon: root.showGpuTemp ? "\uf2c9" : "\uf26c"
        value: root.showGpuTemp ? root.gpuTemp + "°C" : root.gpu + "%"
        valueColor: (root.showGpuTemp && root.gpuTemp >= root.hotTemp) ? Theme.accent : Theme.text
    }
}
