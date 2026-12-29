// the first day: six small groups, three across. What you want on the left, its key on the right, drawn as a key, larger than the words
import QtQuick
import "ds" as Ds

Grid {
    id: b
    property string held: ""
    readonly property int words: Math.round(Theme.size * 1.15)
    readonly property int letters: Math.round(Theme.size * 1.35)
    property real wide: 0 // every group as wide as the widest
    function measure() { let k = 0; for (const g of children) for (const l of g.children) k = Math.max(k, l.needs ?? 0); wide = Math.ceil(k); }
    Component.onCompleted: measure()
    columns: 3
    columnSpacing: Theme.size * 3.2
    rowSpacing: Theme.size * 1.8
    Repeater {
        model: KeyData.basics
        Column {
            id: group
            required property var modelData
            width: b.wide
            spacing: Math.round(Theme.size * 0.35)
            SheetText { text: group.modelData.title; font { weight: Font.Medium; pixelSize: Math.round(Theme.size * 1.35) } height: Fit.line * 2; verticalAlignment: Text.AlignTop }
            Repeater {
                model: group.modelData.list
                Item {
                    id: line
                    required property var modelData
                    readonly property real needs: say.implicitWidth + Theme.size * 1.6 + caps.implicitWidth
                    onNeedsChanged: b.measure()
                    width: group.width; height: caps.implicitHeight
                    opacity: !b.held || modelData.mod === b.held ? 1 : 0.28
                    Behavior on opacity { NumberAnimation { duration: 90 } }
                    SheetText { id: say; anchors.verticalCenter: parent.verticalCenter; text: line.modelData.say; font.pixelSize: b.words }
                    Row {
                        id: caps
                        anchors.right: parent.right
                        spacing: Theme.size * 0.25
                        Repeater {
                            model: [line.modelData.mod, ...line.modelData.keys].filter(Boolean)
                            SheetCap { size: to ? b.words : b.letters; anchors.verticalCenter: parent?.verticalCenter; required property string modelData; readonly property bool to: modelData === "–"; text: to ? "to" : modelData; color: to ? "transparent" : Theme.wash(Ds.Tokens.fill) }
                        }
                    }
                }
            }
        }
    }
}
