// The wallpaper out of focus: blurred once on a small copy and stretched, so it costs nothing per frame. Behind the overview and Exposé,
// and, cut to where a window stands, behind its picture: a window's picture has its glass but not what the compositor blurs under it.
import QtQuick
import QtQuick.Effects

Item {
    id: f
    property url wall
    readonly property Item sheet: soft // for ShaderEffectSource, f.w × f.h large
    readonly property int w: 480
    readonly property int h: Math.max(1, Math.round(w * height / Math.max(1, width)))
    clip: true
    Item {
        width: f.w; height: f.h
        transform: Scale { origin.x: f.w / 2; origin.y: f.h / 2; xScale: f.width / f.w; yScale: f.height / f.h }
        x: (f.width - f.w) / 2; y: (f.height - f.h) / 2
        Image { id: small; anchors.fill: parent; visible: false; source: f.wall; sourceSize.width: f.w; fillMode: Image.PreserveAspectCrop; asynchronous: true }
        Item {
            id: soft
            anchors.fill: parent
            layer.enabled: true; layer.smooth: true
            clip: true
            // the blur darkens its own edge: outside the sheet
            MultiEffect { anchors { fill: parent; margins: -12 } source: small; blurEnabled: true; blur: 1; blurMax: 20; autoPaddingEnabled: false }
        }
    }
}
