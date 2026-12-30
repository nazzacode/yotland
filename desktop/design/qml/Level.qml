// how loud the microphone is, 0..1 (bin/loud). Quick up, slow down. Heard only while active
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    property bool active: false
    property real level: 0
    onActiveChanged: if (!active) level = 0
    Process {
        running: root.active
        command: [(Quickshell.env("YOTLAND_DIR") || "/etc/yotland/root") + "/bin/loud"]
        stdout: SplitParser {
            onRead: line => {
                const v = Number(line) || 0;
                root.level = v > root.level ? v : root.level * 0.75 + v * 0.25;
            }
        }
    }
}
