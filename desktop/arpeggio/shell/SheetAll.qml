// first view: every key, basics first, two columns, one list to scroll. Typing filters (SheetFind)
import QtQuick

Flickable {
    id: f
    property real u: 1
    contentHeight: cols.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    function step(d) { contentY = Math.max(0, Math.min(Math.max(0, contentHeight - height), contentY + d * 25 * u * 4)); }
    Behavior on contentY { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

    Row {
        id: cols
        Repeater {
            model: KeyData.pages
            Column {
                id: col
                required property var modelData
                width: f.width / 2
                spacing: 14 * f.u
                Repeater {
                    model: col.modelData
                    Column {
                        id: grp
                        required property var modelData
                        width: col.width
                        Text {
                            text: grp.modelData.name
                            bottomPadding: 4 * f.u
                            font { family: Theme.ui; pixelSize: Math.round(12.5 * f.u) }
                            color: Theme.soft
                        }
                        Repeater {
                            model: grp.modelData.rows
                            Item {
                                id: row
                                required property var modelData
                                width: grp.width; height: 25 * f.u
                                Chord { id: chord; anchors.verticalCenter: parent.verticalCenter; u: f.u; caps: row.modelData.caps }
                                Text {
                                    x: Math.max(168 * f.u, chord.width + 12 * f.u)
                                    width: parent.width - x - 14 * f.u
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: row.modelData.label
                                    elide: Text.ElideRight
                                    font { family: Theme.ui; pixelSize: Math.round(14 * f.u) }
                                    color: Theme.fg
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
