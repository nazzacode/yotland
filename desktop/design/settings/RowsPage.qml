// a page of rows.json, or what a search found
import QtQuick
import qs.DankCommon.Common
import qs.DankCommon.Ds
import qs.Widgets
import "rows.js" as S

Column {
    id: pg
    required property var win
    property var reach: null
    spacing: Tokens.rim
    readonly property var cards: win.query ? null : win.hits.find(r => r.cards) ?? null
    // [{ name, rows }], in the order of the file
    readonly property var groups: win.hits.filter(r => r !== cards).reduce((g, r) => {
        const name = win.query ? win.pages.find(p => p.id === r.page)?.name ?? "" : r.under ?? "";
        const last = g.find(x => x.name === name);
        last ? last.rows.push(r) : g.push({ name, rows: [r] });
        return g;
    }, [])

    Box {
        visible: pg.win.found.length > 0
        Repeater {
            model: pg.win.found
            ListRow { required property var modelData; height: Math.round(40 * Tokens.k); icon: modelData.icon; text: modelData.name; more: true; onClicked: pg.win.setTabIndex(pg.win.pages.indexOf(modelData)) }
        }
    }
    Loader { active: !!pg.cards; visible: active; width: parent.width; sourceComponent: ModeCards { win: pg.win; row: pg.cards } }
    Repeater {
        model: pg.groups
        Box {
            id: g
            required property var modelData
            name: modelData.name
            Repeater {
                model: g.modelData.rows
                SettingRow {
                    id: r
                    required property var modelData
                    readonly property var v: pg.win.value(modelData)
                    readonly property string kind: S.kind(modelData)
                    text: modelData.name
                    lit: pg.win.at === modelData.id
                    onLitChanged: if (lit) Qt.callLater(() => pg.reach?.(r))
                    Component.onCompleted: if (lit) Qt.callLater(() => pg.reach?.(r))
                    live: kind === "switch" || kind === "choice"
                    onClicked: kind === "switch" ? pg.win.act(modelData) : pick.item?.open()
                    Label { visible: r.kind === "word" || r.kind === "run" && text !== ""; anchors.verticalCenter: parent.verticalCenter; soft: true; text: r.kind === "word" || r.kind === "run" ? S.text(r.modelData, r.v) : "" }
                    Loader { active: r.kind === "switch"; visible: active; anchors.verticalCenter: parent.verticalCenter; sourceComponent: Switch { on: S.isOn(r.modelData, r.v); live: false } }
                    Loader { id: pick; active: r.kind === "choice"; visible: active; anchors.verticalCenter: parent.verticalCenter; sourceComponent: Pick { win: pg.win; words: r.modelData.options.map(o => o[1] ?? o[0]); at: S.at(r.modelData, r.v); said: S.text(r.modelData, r.v); onPicked: i => pg.win.put(r.modelData, r.modelData.options[i][0]) } }
                    Loader {
                        active: r.kind === "slider"; visible: active; anchors.verticalCenter: parent.verticalCenter
                        sourceComponent: Row {
                            spacing: Tokens.rim
                            Slider {
                                width: Math.round(200 * Tokens.k); anchors.verticalCenter: parent.verticalCenter
                                value: r.v === undefined ? 0 : S.share(r.modelData, r.v)
                                notches: Math.round((r.modelData.to - r.modelData.from) / r.modelData.step) + 1
                                onMoved: s => { const to = S.place(r.modelData, s); if (to !== Number(r.v)) pg.win.put(r.modelData, to); }
                            }
                            Label { width: Math.round(42 * Tokens.k); horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; soft: true; text: S.text(r.modelData, r.v) }
                        }
                    }
                    Loader { active: r.kind === "run" && S.may(r.modelData, r.v); visible: active; anchors.verticalCenter: parent.verticalCenter; sourceComponent: Button { text: r.modelData.does; onClicked: pg.win.act(r.modelData) } }
                }
            }
        }
    }
}
