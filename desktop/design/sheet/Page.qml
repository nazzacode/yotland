import QtQuick
import QtQuick.Layouts
import "ds"

Glass {
    id: p
    function flip() { Ink.force = Ink.light ? "dark" : "light"; }
    property real level: 0.4
    property int tab: 0
    property var on: ({ a: true })
    function toggle(k) { on = Object.assign({}, on, { [k]: !on[k] }); }
    tint: 0.86
    implicitWidth: body.implicitWidth + 48
    implicitHeight: body.implicitHeight + 40
    MouseArea { anchors.fill: parent } // clicks inside do not close

    // one control: name · the thing · where it is used
    component Entry: RowLayout {
        property string name
        property string uses
        default property alias content: box.data
        spacing: 16
        Label { text: parent.name; font.weight: Font.Medium; Layout.preferredWidth: 64; Layout.alignment: Qt.AlignTop; Layout.topMargin: 5 }
        Item { id: box; Layout.preferredWidth: 330; implicitHeight: childrenRect.height }
        Label { text: parent.uses; soft: true; wrapMode: Text.WordWrap; Layout.preferredWidth: 270; Layout.alignment: Qt.AlignTop; Layout.topMargin: 7 }
    }
    component Head: Label { font.pixelSize: Tokens.title; font.weight: Font.Medium; Layout.topMargin: 4 }
    component Swatch: Column {
        property color tone
        property string name
        spacing: 4
        Rectangle { width: 46; height: 26; radius: Tokens.inner; color: parent.tone; border { width: 1; color: Ink.wash(Tokens.fill) } }
        Label { text: parent.name; soft: true }
    }

    RowLayout {
        id: body
        x: 24; y: 20
        spacing: 40
        ColumnLayout {
            Layout.alignment: Qt.AlignTop
            spacing: 14
            Head { text: "Controls" }
            Entry {
                name: "Switch"; uses: "Settings, control centre, Wallpick"
                Row { y: 5; spacing: 14
                    Switch { on: !!p.on.a; onClicked: p.toggle("a") }
                    Switch { on: !!p.on.b; onClicked: p.toggle("b") }
                    Switch { on: true; enabled: false }
                    Switch { enabled: false }
                }
            }
            Entry {
                name: "Slider"; uses: "Volume, brightness, glass, night colour, wallpaper speed"
                Column { y: 5; spacing: 8
                    Slider { width: 320; value: p.level; onMoved: v => p.level = v }
                    Slider { width: 320; centred: true; value: 0.7 }
                }
            }
            Entry {
                name: "Button"; uses: "Scan, Connect, Apply. Strong: one per panel at most"
                Row { spacing: 8
                    Button { text: "Scan"; icon: "bluetooth" }
                    Button { text: "Connect"; strong: true }
                    Button { icon: "settings"; quiet: true }
                    Button { icon: "push_pin"; on: true }
                    Button { text: "Off"; enabled: false }
                }
            }
            Entry {
                name: "Tabs"; uses: "Dash, settings choices, Wallpick filter. Window tabs: same height and font"
                Tabs { model: ["All", { text: "Videos", note: "12" }, "Shaders", "Stills"]; current: p.tab; onPicked: i => p.tab = i }
            }
            Entry {
                name: "Row"; uses: "Wi-Fi, Bluetooth, sound devices, launcher, settings list"
                Column {
                    Line { width: 320; icon: "headset"; text: "Headphones"; note: "80%"; chosen: true; Icon { name: "check" } }
                    Line { width: 320; icon: "keyboard"; text: "Keyboard"; note: "Connected" }
                    Line { width: 320; icon: "wifi_2_bar"; text: "Library"; Icon { name: "lock"; color: Ink.soft } }
                }
            }
            Entry {
                name: "Menu"; uses: "Tray menus, dropdowns, row menus"
                Menu { width: 240; model: [{ icon: "edit", text: "Rename", note: "F2" }, { icon: "content_copy", text: "Copy", on: true }, null, { icon: "delete", text: "Forget" }] }
            }
            Entry {
                name: "Pill"; uses: "Top bar and dock, pills style"
                Row { spacing: Tokens.gap
                    Glass { width: clock.implicitWidth + 2 * Tokens.pad; height: Tokens.bar; tint: 0.3; Label { id: clock; x: Tokens.pad; height: parent.height; text: "14:05 · Fri 25 Dec" } }
                    Glass { width: tray.implicitWidth + 2 * Tokens.pad; height: Tokens.bar; tint: 0.3
                        Row { id: tray; x: Tokens.pad; height: parent.height; spacing: 10; Repeater { model: ["notifications", "volume_up", "bluetooth", "wifi"]; Icon { required property string modelData; name: modelData; height: parent.height } } } }
                }
            }
        }
        ColumnLayout {
            Layout.alignment: Qt.AlignTop
            spacing: 14
            RowLayout {
                Layout.fillWidth: true
                Head { text: "Numbers"; Layout.fillWidth: true }
                Label { text: "Light"; soft: true }
                Switch { on: Ink.light; onClicked: p.flip() }
            }
            GridLayout {
                columns: 4; columnSpacing: 22; rowSpacing: 5
                Repeater {
                    model: [["size", Tokens.k], ["radius", Tokens.radius], ["text", Tokens.text], ["gap", Tokens.gap], ["small", Tokens.small], ["edge", Tokens.edge],
                            ["title", Tokens.title], ["pad", Tokens.pad], ["bar", Tokens.bar], ["row", Tokens.row], ["tab", Tokens.tab], ["button", Tokens.control], ["icon", Tokens.icon], ["font", Tokens.font]].reduce((a, b) => a.concat(b), [])
                    Label { required property var modelData; required property int index; text: modelData; soft: index % 2 === 0; Layout.preferredWidth: index % 2 ? 76 : 44 }
                }
            }
            Head { text: "Ink on glass" }
            Row { spacing: 10
                Swatch { name: "hover"; tone: Ink.wash(Tokens.hover) }
                Swatch { name: "fill"; tone: Ink.wash(Tokens.fill) }
                Swatch { name: "press"; tone: Ink.wash(Tokens.press) }
                Swatch { name: "ink"; tone: Ink.wash(Tokens.ink) }
            }
            Row { spacing: 10
                Swatch { name: "text"; tone: Ink.fg }
                Swatch { name: "soft"; tone: Ink.soft }
                Swatch { name: "base"; tone: Ink.base }
                Swatch { name: "focus"; tone: Ink.accent }
                Swatch { name: "bad"; tone: Ink.bad }
            }
            Head { text: "Glass" }
            Label { text: "Desktop glass: bar, dock, panels, terminal.\nWeb page glass: pages in the browser, set in Glass Mode.\nOne slider moves both; Glass Mode adds its own offset."; soft: true; lineHeight: 1.25; Layout.preferredWidth: 330; wrapMode: Text.WordWrap }
            Head { text: "Icons" }
            Label { text: "Lucide. Outline = off, filled = on."; soft: true }
            Grid { columns: 12; spacing: 9
                Repeater {
                    model: ["wifi", "bluetooth", "volume_up", "mic", "brightness_6", "bedtime", "contrast", "blur_on", "notifications", "lock", "power_settings_new", "settings", "headset", "keyboard", "mouse", "speaker", "monitor", "battery_full", "memory", "device_thermostat", "schedule", "palette", "folder", "terminal"]
                    Icon { required property string modelData; required property int index; name: modelData; filled: index % 12 < 3 }
                }
            }
        }
    }
}
