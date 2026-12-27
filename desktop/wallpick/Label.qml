// interface text; soft = the second voice
import QtQuick

Text {
    property bool soft: false
    font { family: Theme.ui; pixelSize: Theme.px(14) }
    color: soft ? Theme.fg2 : Theme.fg
}
