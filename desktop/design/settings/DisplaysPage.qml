// each screen: how large, how sharp, how fast. The work is the shell's own (DisplayConfigState): it writes ~/.config/hypr/dms/outputs.lua,
// and what is not kept within twelve seconds goes back
import QtQuick
import qs.DankCommon.Common
import qs.DankCommon.Ds
import qs.Common
import qs.Services
import qs.Modules.Settings.DisplayConfig

Column {
    id: d
    required property var win
    spacing: Tokens.rim
    readonly property var st: DisplayConfigState
    readonly property var names: Object.keys(st.allOutputs ?? {}).filter(n => st.allOutputs[n]?.connected)
    readonly property string profile: { const id = SessionData.activeDisplayProfile[CompositorService.compositor] || ""; return !SettingsData.displayProfileAutoSelect && st.validatedProfiles[id]?.name === "" ? "" : id; }

    property int secs: 0 // seconds until it goes back
    function answer(keep) { secs = 0; keep ? st.confirmChanges(profile) : st.revertChanges(); }
    Connections { target: DisplayConfigState; function onChangesApplied() { d.secs = 12; } }
    Timer { interval: 1000; repeat: true; running: d.secs > 0; onTriggered: if (!--d.secs) d.answer(false) }
    Component.onDestruction: if (secs > 0) st.revertChanges()

    Box {
        visible: d.st.hasOutputBackend && !d.st.checkingInclude && !d.st.includeStatus.included
        SettingRow { text: "Screen changes are not saved yet"; Button { anchors.verticalCenter: parent.verticalCenter; text: "Save them"; onClicked: d.st.fixOutputsInclude() } }
    }
    MonitorCanvas { visible: d.names.length > 1; width: parent.width; height: Math.round(210 * Tokens.k) }
    Repeater {
        model: d.names
        Box {
            id: one
            required property string modelData
            readonly property var out: d.st.allOutputs[modelData]
            readonly property var modes: { void d.st.pendingChanges; return (d.st.outputs[modelData]?.modes ?? []).map(m => d.st.formatMode(m)); }
            readonly property string mode: { void d.st.pendingChanges; const o = d.st.outputs[modelData]; return d.st.getPendingValue(modelData, "mode") ?? (o?.modes?.[o.current_mode] ? d.st.formatMode(o.modes[o.current_mode]) : ""); }
            readonly property string size: mode.split("@")[0]
            readonly property bool off: { void d.st.pendingHyprlandChanges; return !!d.st.getHyprlandSetting(out, modelData, "disabled", false); }
            readonly property var sizes: [...new Set(modes.map(m => m.split("@")[0]))]
            readonly property var rates: modes.filter(m => m.split("@")[0] === size)
            readonly property var scales: { void d.st.pendingChanges; return [...new Set([...d.st.getScalePresetValues(modelData, out), scale])].filter(x => isFinite(x) && x > 0).sort((a, b) => a - b); }
            readonly property real scale: { void d.st.pendingChanges; return d.st.getPendingValue(modelData, "scale") ?? out?.logical?.scale ?? 1; }
            readonly property var turns: ["Normal", "90", "180", "270"]
            readonly property string turn: { void d.st.pendingChanges; return d.st.getPendingValue(modelData, "transform") ?? out?.logical?.transform ?? "Normal"; }
            name: /^(eDP|LVDS|DSI)/.test(modelData) ? "Built-in screen" : [out?.make, out?.model].filter(x => x && x !== "Unknown").join(" ") || modelData
            SettingRow {
                visible: d.names.length > 1
                text: "Use this screen"
                live: true
                onClicked: if (one.off || d.st.canDisableOutput()) d.st.setHyprlandSetting(one.out, one.modelData, "disabled", one.off ? null : true)
                Switch { anchors.verticalCenter: parent.verticalCenter; live: false; on: !one.off }
            }
            SettingRow {
                visible: !one.off; text: "Resolution"; live: true; onClicked: sizeP.open()
                Pick { id: sizeP; win: d.win; words: one.sizes.map(s => s.replace("x", " × ")); at: one.sizes.indexOf(one.size); onPicked: i => d.st.setPendingChange(one.modelData, "mode", one.modes.find(m => m.split("@")[0] === one.sizes[i])) }
            }
            SettingRow {
                visible: !one.off; text: "Refresh rate"; live: true; onClicked: rateP.open()
                Pick { id: rateP; win: d.win; words: one.rates.map(m => Math.round(parseFloat(m.split("@")[1]) * 100) / 100 + " Hz"); at: one.rates.indexOf(one.mode); onPicked: i => d.st.setPendingChange(one.modelData, "mode", one.rates[i]) }
            }
            SettingRow {
                visible: !one.off; text: "Scale"; live: true; onClicked: scaleP.open()
                Pick { id: scaleP; win: d.win; words: one.scales.map(s => Math.round(s * 100) + "%"); at: one.scales.indexOf(one.scale); onPicked: i => d.st.setPendingChange(one.modelData, "scale", one.scales[i]) }
            }
            SettingRow {
                visible: !one.off; text: "Rotation"; live: true; onClicked: turnP.open()
                Pick { id: turnP; win: d.win; words: ["None", "90° left", "Upside down", "90° right"]; at: Math.max(0, one.turns.indexOf(one.turn)); onPicked: i => d.st.setPendingChange(one.modelData, "transform", one.turns[i]) }
            }
        }
    }
    Row {
        visible: d.secs > 0 || d.st.hasPendingChanges
        anchors.right: parent.right
        spacing: Tokens.pad
        Label { visible: d.secs > 0; anchors.verticalCenter: parent.verticalCenter; rightPadding: Tokens.pad; soft: true; text: "Goes back in " + d.secs + " s" }
        Button { quiet: true; text: d.secs ? "Go back" : "Leave as it was"; onClicked: d.secs ? d.answer(false) : d.st.discardChanges() }
        Button { strong: true; text: d.secs ? "Keep" : "Apply"; onClicked: d.secs ? d.answer(true) : d.st.applyChanges() }
    }
    Box {
        SettingRow {
            readonly property string dev: DisplayService.currentDevice || (DisplayService.devices?.[0]?.name ?? "")
            visible: DisplayService.brightnessAvailable && dev !== ""
            text: "Brightness"
            Slider { width: Math.round(240 * Tokens.k); anchors.verticalCenter: parent.verticalCenter; value: { void DisplayService.brightnessVersion; return DisplayService.getDeviceBrightness(parent.parent.dev) / 100; } onMoved: v => DisplayService.setBrightness(Math.max(1, Math.round(v * 100)), parent.parent.dev, true) }
        }
        SettingRow {
            text: "Night light"; live: true
            onClicked: if (DisplayService.automationAvailable) DisplayService.toggleNightMode()
            Switch { anchors.verticalCenter: parent.verticalCenter; live: false; on: DisplayService.nightModeEnabled }
        }
    }
}
