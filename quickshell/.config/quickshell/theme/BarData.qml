// theme/BarData.qml
// Data sources shared by every bar. Each bar (one per monitor) used to run its own copy of these
// loops, so with 3 monitors everything ran 3x (nvidia-smi, cava, file polls). Now each runs once
// and the bars only bind to the values here.
// The voice-assistant files are watched with inotify instead of polling every few 100 ms.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Singleton {
    id: root

    // Shell loop: run `emit` now and again whenever a file in `dir` matching `regex` is written,
    // moved or deleted, or after `timeout` s of quiet. Waits for `dir` if it doesn't exist yet.
    function watchLoop(dir, regex, timeout, emit) {
        return `
            emit() {
                ${emit}
            }
            while :; do
                emit
                if [ -d "${dir}" ]; then
                    inotifywait -mq -e close_write,moved_to,moved_from,delete --include '${regex}' "${dir}" 2>/dev/null |
                    while :; do
                        read -r -t ${timeout} _; rc=$?
                        [ $rc -eq 0 ] || [ $rc -gt 128 ] || break   # EOF: watch is gone (dir deleted)
                        emit
                    done
                else
                    sleep 2   # dir not created yet
                fi
            done`;
    }

    // ================= system stats (SystemStats.qml) =================
    readonly property int statsSeconds: Math.max(1, Config.bar.get("stats.updateSeconds", 2))
    property int cpu: 0
    property int cpuTemp: 0
    property real ramGb: 0
    property int gpu: 0
    property int gpuTemp: 0

    // a new interval only takes effect in a fresh loop
    onStatsSecondsChanged: {
        statsProc.running = false;
        statsProc.running = true;
    }

    // One long-running shell loop that prints: cpu|cpuTemp|ramGB|gpu%|gpuTemp
    Process {
        id: statsProc
        running: true
        command: ["sh", "-c", `
            tempfile=""
            for h in /sys/class/hwmon/hwmon*; do
                case "$(cat $h/name 2>/dev/null)" in
                    k10temp|coretemp|zenpower) tempfile="$h/temp1_input"; break ;;
                esac
            done

            prev_t=0; prev_i=0
            while true; do
                # CPU % from /proc/stat deltas
                read -r _ u n s i w irq sirq st _ < /proc/stat
                t=$((u+n+s+i+w+irq+sirq+st)); idle=$((i+w))
                dt=$((t-prev_t)); di=$((idle-prev_i))
                cpu=0
                [ "$dt" -gt 0 ] && cpu=$(( (100*(dt-di))/dt ))
                prev_t=$t; prev_i=$idle

                # CPU temp in C
                temp=0
                [ -n "$tempfile" ] && temp=$(( $(cat $tempfile) / 1000 ))

                # RAM used in GB (total - available)
                ram=$(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{printf "%.2f", (t-a)/1048576}' /proc/meminfo)

                # NVIDIA GPU: usage and temperature
                g=$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -d ' ')
                gpu=$(echo "$g" | cut -d, -f1)
                gputemp=$(echo "$g" | cut -d, -f2)
                [ -z "$gpu" ] && gpu=0
                [ -z "$gputemp" ] && gputemp=0

                echo "$cpu|$temp|$ram|$gpu|$gputemp"
                sleep ${root.statsSeconds}
            done
        `]
        stdout: SplitParser {
            onRead: line => {
                const p = line.trim().split("|").map(Number);
                if (p.length < 5 || p.some(isNaN))
                    return;
                root.cpu = p[0];
                root.cpuTemp = p[1];
                root.ramGb = p[2];
                root.gpu = p[3];
                root.gpuTemp = p[4];
            }
        }
    }

    // ================= voice assistant: shared settings =================
    readonly property string sayCommand: "/home/claude-agent/bin/voice-say"

    // ================= voice status (VoiceStatus.qml) =================
    // written by wake-listener.py as "<state> <pid> <speak-until>" (atomic replace)
    readonly property string voiceStateFile: "/tmp/voice-assistant-state"
    property string voiceState: "off"
    property int voicePid: 0
    property real voiceSpeakUntil: 0

    // Prints only on change. A stale file from a crashed listener reads as "off" because its pid is
    // gone from /proc; the 2 s timeout is what notices that.
    Process {
        running: true
        command: ["sh", "-c", 'prev=""\n' + root.watchLoop("/tmp", "/voice-assistant-state$", 2, `
                line="off 0 0"
                if read -r st pid until < "${root.voiceStateFile}" 2>/dev/null && [ -n "$pid" ] && [ -d "/proc/$pid" ]; then
                    line="$st $pid $until"
                fi
                [ "$line" != "$prev" ] && echo "$line" && prev=$line`)]

        stdout: SplitParser {
            onRead: data => {
                const p = data.trim().split(" ");
                const st = p[0] || "off";
                if (st === root.voiceState && (Number(p[1]) || 0) === root.voicePid && (Number(p[2]) || 0) === root.voiceSpeakUntil)
                    return; // duplicate (the loop restarted)
                root.voicePid = Number(p[1]) || 0;
                root.voiceSpeakUntil = Number(p[2]) || 0;
                root.voiceState = st; // last, so handlers see a consistent pid/speakUntil
            }
        }
    }

    // ================= approval prompt (ApprovalPrompt.qml) =================
    // written by ~/bin/approval-mcp.py as <id>.req (one JSON line, atomic replace)
    readonly property string approvalDir: "/tmp/voice-assistant-approvals"
    readonly property string approvalSound: "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga"
    property string approvalId: ""
    property string approvalTitle: ""
    property string approvalSpeech: ""
    property string approvalAnswered: ""
    readonly property bool approvalPending: approvalId !== "" && approvalAnswered !== approvalId

    // Oldest pending request ("{}" = none)
    Process {
        running: true
        command: ["sh", "-c", root.watchLoop(root.approvalDir, "\\.req$", 5, `
                f=$(ls -1 "${root.approvalDir}"/*.req 2>/dev/null | head -n1)
                if [ -n "$f" ]; then tr -d '\\n' < "$f"; echo; else echo "{}"; fi`)]

        stdout: SplitParser {
            onRead: data => {
                let r = {};
                try {
                    r = JSON.parse(data);
                } catch (e) {}
                const id = r.id ?? "";
                if (id === root.approvalId)
                    return; // unchanged
                const wasPending = root.approvalPending;
                root.approvalTitle = r.title ?? "";
                root.approvalSpeech = r.speech ?? "";
                root.approvalId = id;
                if (root.approvalPending)
                    Quickshell.execDetached([root.sayCommand, "--sound", root.approvalSound, root.approvalSpeech]);
                else if (wasPending)
                    root.stopSpeaking(); // request timed out or was answered elsewhere
            }
        }
    }

    function stopSpeaking() {
        Quickshell.execDetached([root.sayCommand, "--stop"]);
    }

    function answerApproval(reply) {
        root.stopSpeaking(); // cut the announcement off the moment you click
        const file = root.approvalDir + "/" + root.approvalId + ".answer";
        root.approvalAnswered = root.approvalId;
        Quickshell.execDetached(["sh", "-c", 'printf %s "$1" > "$2.tmp" && mv -f "$2.tmp" "$2"', "sh", reply, file]);
    }

    // ================= timers (Timers.qml) =================
    // written by ~/bin/voice-tools.py (atomic replace)
    readonly property string timerFile: "/tmp/voice-assistant/timers.json"
    property var timers: []
    property string timersRaw: ""

    Process {
        running: true
        command: ["sh", "-c", root.watchLoop("/tmp/voice-assistant", "/timers\\.json$", 30, `
                cur=$(tr -d '\\n' < "${root.timerFile}" 2>/dev/null)
                [ -z "$cur" ] && cur="[]"
                echo "$cur"`)]

        stdout: SplitParser {
            onRead: data => {
                if (data === root.timersRaw)
                    return;
                root.timersRaw = data;
                try {
                    const list = JSON.parse(data);
                    root.timers = Array.isArray(list) ? list : [];
                } catch (e) {}
            }
        }
    }

    // Rewrite the file without this id (atomic replace, same as voice-tools.py does).
    function removeTimer(id) {
        const rest = root.timers.filter(t => t.id !== id);
        root.timers = rest;
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\n" "$1" > "$2.$$.tmp" && mv -f "$2.$$.tmp" "$2"',
            "sh", JSON.stringify(rest), root.timerFile]);
    }

    // ================= music player + cava (MediaPlayer.qml) =================
    // first match wins: spotifast, then the official Spotify client
    readonly property var musicPlayerNames: ["spotifast", "spotify"]
    readonly property var musicPlayer: {
        const list = Mpris.players.values;
        for (const name of root.musicPlayerNames) {
            for (let i = 0; i < list.length; i++) {
                const p = list[i];
                if ((p.identity ?? "").toLowerCase().includes(name) || (p.dbusName ?? "").toLowerCase().includes(name))
                    return p;
            }
        }
        return null;
    }
    readonly property bool musicPlaying: musicPlayer !== null && musicPlayer.isPlaying
    readonly property int cavaBands: 48 // cava's internal frequency resolution
    property var cavaLevels: []

    Process {
        running: root.musicPlaying
        command: ["sh", "-c", "cat > /tmp/qs_cava.conf <<'EOF'\n" + "[general]\nbars = " + root.cavaBands + "\nframerate = 30\n" + "[output]\nmethod = raw\nraw_target = /dev/stdout\n" + "data_format = ascii\nascii_max_range = 100\n" + "bar_delimiter = 59\nframe_delimiter = 10\n" + "EOF\nexec cava -p /tmp/qs_cava.conf"]

        stdout: SplitParser {
            onRead: data => root.cavaLevels = data.split(";").map(Number)
        }
    }
}
