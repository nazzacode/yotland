// first look: the grammar (noun × role) on top, single keys by group below
import QtQuick

Column {
    id: o
    property real u: 1
    property string role: "" // held or hovered role; "" = all lit
    signal hovered(string layer)
    readonly property real nounW: width / 4
    readonly property real roleW: width / 4 // same four columns as the groups below
    // which groups share a column; a group missing here still lands in the last one
    readonly property var plan: [["Windows", "Tabs"], ["Layout", "Workspaces"], ["Apps", "Scratch"], ["Shell", "System"]]
    readonly property var columns: {
        const s = KeyData.singles, known = KeyData.flat(plan);
        return plan.map((gs, i) => [...gs, ...(i === 3 ? Object.keys(s).filter(g => !known.includes(g)) : [])]
            .filter(g => s[g]).map(g => ({ name: g, units: s[g] })));
    }
    function lit(l) { return !role || role === l; }
    spacing: 0

    // roles
    Row {
        Text {
            width: o.nounW; topPadding: 4 * o.u
            text: "M is Super, S is Shift, C is Control"
            font { family: Theme.ui; pixelSize: Math.round(12.5 * o.u) }
            color: Theme.soft
        }
        Repeater {
            model: KeyData.layers
            Item {
                id: head
                required property var modelData
                width: o.roleW; height: 28 * o.u
                opacity: o.lit(modelData.id) ? 1 : 0.35
                HoverHandler { onHoveredChanged: o.hovered(hovered ? head.modelData.id : "") }
                Text {
                    id: verb
                    text: head.modelData.verb
                    font { family: Theme.ui; pixelSize: Math.round(16 * o.u); weight: Font.DemiBold }
                    color: Theme.fg
                }
                Text {
                    anchors { left: verb.right; leftMargin: 8 * o.u; baseline: verb.baseline }
                    text: head.modelData.id
                    font { family: Theme.ui; pixelSize: Math.round(12.5 * o.u) }
                    color: Theme.soft
                }
            }
        }
    }

    // nouns
    Repeater {
        model: KeyData.nouns
        Item {
            id: noun
            required property var modelData
            required property int index
            width: o.width; height: 25 * o.u
            Rectangle { width: parent.width; height: 1; color: Theme.wash(0.08) }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: noun.modelData.noun
                font { family: Theme.ui; pixelSize: Math.round(14 * o.u) }
                color: Theme.soft
            }
            Row {
                x: 100 * o.u
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4 * o.u
                readonly property var ks: noun.modelData.keys
                Repeater {
                    model: parent.ks.length > 4 ? [parent.ks[0], "–", parent.ks[parent.ks.length - 1]] : parent.ks
                    Cap { required property string modelData; u: o.u; text: KeyData.glyph(modelData); color: modelData === "–" ? "transparent" : Theme.wash(0.09) }
                }
            }
            Repeater {
                model: noun.modelData.cells
                Text {
                    required property string modelData
                    required property int index
                    x: o.nounW + index * o.roleW
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData || "·"
                    font { family: Theme.ui; pixelSize: Math.round(14 * o.u) }
                    color: modelData ? Theme.fg : Theme.dim
                    opacity: o.lit(KeyData.layers[index].id) ? 1 : 0.35
                }
            }
        }
    }

    Rectangle { width: o.width; height: 1; color: Theme.wash(0.08) }
    Item { width: 1; height: 14 * o.u }

    // singles
    Row {
        Repeater {
            model: o.columns
            Column {
                id: column
                required property var modelData
                required property int index
                width: o.width / 4
                spacing: 12 * o.u
                Repeater {
                    model: column.modelData
                    Column {
                        id: grp
                        required property var modelData
                        spacing: 1 * o.u
                        Text {
                            text: grp.modelData.name
                            leftPadding: 98 * o.u; bottomPadding: 3 * o.u // over the labels: keys hang in the margin
                            font { family: Theme.ui; pixelSize: Math.round(12.5 * o.u); weight: Font.DemiBold }
                            color: Theme.soft
                        }
                        Repeater {
                            model: grp.modelData.units
                            Row {
                                id: unit
                                required property var modelData
                                spacing: 10 * o.u
                                opacity: o.lit(modelData.layer) ? 1 : 0.35
                                Chord { width: 88 * o.u; layoutDirection: Qt.RightToLeft; u: o.u; caps: KeyData.caps(unit.modelData.layer, unit.modelData.keys) }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: unit.modelData.label
                                    font { family: Theme.ui; pixelSize: Math.round(14 * o.u) }
                                    color: Theme.fg
                                }
                            }
                        }
                    }
                }
                Column { // the door to everything the sheet leaves out
                    visible: column.index === o.columns.length - 1
                    opacity: o.lit("M") ? 1 : 0.35
                    spacing: 1 * o.u
                    Text {
                        text: "Leader"
                        leftPadding: 98 * o.u; bottomPadding: 3 * o.u
                        font { family: Theme.ui; pixelSize: Math.round(12.5 * o.u); weight: Font.DemiBold }
                        color: Theme.soft
                    }
                    Row {
                        spacing: 10 * o.u
                        Chord { width: 88 * o.u; layoutDirection: Qt.RightToLeft; u: o.u; caps: KeyData.caps("M", ["space"]) }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "everything else"
                            font { family: Theme.ui; pixelSize: Math.round(14 * o.u) }
                            color: Theme.fg
                        }
                    }
                    Text {
                        width: o.width / 4
                        leftPadding: 98 * o.u
                        topPadding: 3 * o.u
                        text: Tree.sorted(Tree.data.tree).filter(n => n.kids).map(n => n.d).join(", ")
                        wrapMode: Text.WordWrap; lineHeight: 1.2
                        font { family: Theme.ui; pixelSize: Math.round(12.5 * o.u) }
                        color: Theme.soft
                    }
                }
            }
        }
    }
}
