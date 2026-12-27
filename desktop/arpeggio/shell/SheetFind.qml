// filter results: chord · label · fuller note. Everything is here, including what the first view leaves out
import QtQuick

Column {
    id: f
    property real u: 1
    property string query: ""
    readonly property int fit: Math.max(1, Math.floor(height / (25 * u)) - 1)
    readonly property var hits: query ? KeyData.find(query) : []

    Repeater {
        model: f.hits.slice(0, f.fit)
        Item {
            id: hit
            required property var modelData
            width: f.width; height: 25 * f.u
            Chord { id: chord; anchors.verticalCenter: parent.verticalCenter; u: f.u; caps: hit.modelData.caps }
            Text {
                id: label
                x: Math.max(200 * f.u, chord.width + 14 * f.u)
                anchors.verticalCenter: parent.verticalCenter
                text: hit.modelData.label
                font { family: Theme.ui; pixelSize: Math.round(14 * f.u) }
                color: Theme.fg
            }
            Text {
                anchors { left: label.right; right: parent.right; leftMargin: 14 * f.u; baseline: label.baseline }
                text: hit.modelData.note
                elide: Text.ElideRight
                font { family: Theme.ui; pixelSize: Math.round(12.5 * f.u) }
                color: Theme.soft
            }
        }
    }
    Text {
        visible: f.hits.length === 0 || f.hits.length > f.fit
        topPadding: 6 * f.u
        text: f.hits.length ? (f.hits.length - f.fit) + " more" : "no match"
        font { family: Theme.ui; pixelSize: Math.round(12.5 * f.u) }
        color: Theme.soft
    }
}
