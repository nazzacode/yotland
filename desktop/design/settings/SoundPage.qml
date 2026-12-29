// what plays, what listens: one loudness each, and which device
import QtQuick
import Quickshell.Services.Pipewire
import qs.DankCommon.Common
import qs.DankCommon.Ds
import qs.Common
import qs.Services
import qs.Widgets

Column {
    id: s
    spacing: Tokens.rim
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio && !n.isStream)
    component Side: Box {
        id: b
        required property bool plays
        readonly property var node: plays ? AudioService.sink : AudioService.source
        readonly property bool off: node?.audio?.muted ?? false
        SettingRow {
            text: b.off ? "Muted" : "Volume"
            Slider { width: Math.round(240 * Tokens.k); anchors.verticalCenter: parent.verticalCenter; value: b.node?.audio?.volume ?? 0; onMoved: v => { if (b.node?.audio) { SessionData.suppressOSDTemporarily(); b.node.audio.volume = v; b.node.audio.muted = false; } } }
            Button { quiet: true; anchors.verticalCenter: parent.verticalCenter; icon: b.plays ? (b.off ? "volume_off" : "volume_up") : b.off ? "mic_off" : "mic"; onClicked: if (b.node?.audio) b.node.audio.muted = !b.off }
        }
        Repeater {
            id: rep
            model: s.nodes.filter(n => n.isSink === b.plays)
            ListRow {
                required property var modelData
                height: Math.round(36 * Tokens.k)
                icon: b.plays ? AudioService.sinkIcon(modelData) : "mic"
                text: AudioService.short(modelData)
                chosen: modelData === b.node
                onClicked: b.plays ? AudioService.setDefaultSinkByName(modelData.name) : Pipewire.preferredDefaultAudioSource = modelData
            }
        }
        SettingRow { visible: !rep.count; text: b.plays ? "Nothing to play on" : "No microphone"; opacity: 0.6 }
    }
    Side { name: "Speakers"; plays: true }
    Side { name: "Microphone"; plays: false }
}
