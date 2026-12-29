// Below the bar, which stays in the overview: the wallpaper as it is, melting into what lies behind the pictures. Without it a hard edge under the bar.
import QtQuick
import QtQuick.Effects

Item {
    id: m
    required property var o // Overview
    y: o.bar
    width: o.width
    height: 72
    visible: o.bar > 0 && o.wall !== ""
    Item {
        id: pic
        anchors.fill: parent
        clip: true
        visible: false
        layer.enabled: m.visible
        Image { y: -m.o.bar; width: m.o.width; height: m.o.height; source: m.o.wall; sourceSize.width: m.o.width; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    }
    Item {
        id: fade
        anchors.fill: parent
        visible: false
        layer.enabled: m.visible
        Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "black" } GradientStop { position: 1; color: "transparent" } } }
    }
    MultiEffect { anchors.fill: parent; source: pic; maskEnabled: true; maskSource: fade; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
}
