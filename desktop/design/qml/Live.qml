// An icon that shows its state. kind: sound (three waves) · light (rays) · glass (a disc, clear … filled) · moon · dark · bell
// level 0..1 for the first three; off = struck through, the stroke is drawn across. Lucide's grid and line: 24, 2 wide, round
import QtQuick

Canvas {
    id: c
    property string kind: "sound"
    property real level: 1
    property bool off: false
    property color color: "white"
    property real size: 18
    property real strike: off ? 1 : 0
    property real shown: level
    Behavior on strike { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on shown { SmoothedAnimation { velocity: 6 } }
    width: size; height: size
    renderStrategy: Canvas.Cooperative
    onStrikeChanged: requestPaint()
    onShownChanged: requestPaint()
    onColorChanged: requestPaint()
    onSizeChanged: requestPaint()
    onKindChanged: requestPaint()

    readonly property var fixed: ({
        sound: "M11 4.702a.705.705 0 0 0-1.203-.498L6.413 7.587A1.4 1.4 0 0 1 5.416 8H3a1 1 0 0 0-1 1v6a1 1 0 0 0 1 1h2.416a1.4 1.4 0 0 1 .997.413l3.383 3.384A.705.705 0 0 0 11 19.298z",
        moon: "M20.985 12.486a9 9 0 1 1-9.473-9.472c.405-.022.617.46.402.803a6 6 0 0 0 8.268 8.268c.344-.215.825-.004.803.401",
        dark: "M22 12a10 10 0 1 1-20 0a10 10 0 1 1 20 0M12 18a6 6 0 0 0 0-12z",
        bell: "M10.268 21a2 2 0 0 0 3.464 0M3.262 15.326A1 1 0 0 0 4 17h16a1 1 0 0 0 .74-1.673C19.41 13.956 18 12.499 18 8A6 6 0 0 0 6 8c0 4.499-1.411 5.956-2.738 7.326"
    })

    onPaint: {
        const g = getContext("2d"), v = Math.max(0, Math.min(1, shown));
        g.reset();
        g.scale(size / 24, size / 24);
        g.lineWidth = 2; g.lineCap = "round"; g.lineJoin = "round";
        g.strokeStyle = color; g.fillStyle = color;
        if (fixed[kind]) { g.path = fixed[kind]; g.stroke(); }
        if (kind === "sound")
            for (let i = 0; i < 3; i++) { // each wave arrives over its own third
                const a = Math.max(0, Math.min(1, v * 3 - i + (v > 0 ? 0.35 : 0)));
                if (off) break;
                g.globalAlpha = 0.18 + 0.82 * a;
                g.beginPath(); g.arc(11.5, 12, 4 + i * 3.5, -Math.PI / 4.2, Math.PI / 4.2); g.stroke();
            }
        if (kind === "light") {
            g.beginPath(); g.arc(12, 12, 4, 0, 7); g.stroke();
            g.globalAlpha = v; g.beginPath(); g.arc(12, 12, 4, 0, 7); g.fill(); g.globalAlpha = 0.3 + 0.7 * v;
            for (let i = 0; i < 8; i++) {
                const a = i * Math.PI / 4, r = 8, e = r + 0.2 + 2.8 * v;
                g.beginPath(); g.moveTo(12 + r * Math.cos(a), 12 + r * Math.sin(a)); g.lineTo(12 + e * Math.cos(a), 12 + e * Math.sin(a)); g.stroke();
            }
        }
        if (kind === "glass") { // slider at 0 = clear, at 1 = filled
            g.beginPath(); g.arc(12, 12, 9, 0, 7); g.stroke();
            g.globalAlpha = v * 0.85; g.beginPath(); g.arc(12, 12, 8.2, 0, 7); g.fill();
            g.globalAlpha = (1 - v) * 0.9; g.lineWidth = 1.6; g.beginPath(); g.arc(12, 12, 5, Math.PI, Math.PI * 1.5); g.stroke(); // the light on clear glass
            g.lineWidth = 2;
        }
        g.globalAlpha = 1;
        if (strike > 0) {
            const e = 2 + 20 * strike;
            g.globalCompositeOperation = "destination-out"; g.lineWidth = 6; g.lineCap = "butt";
            g.beginPath(); g.moveTo(2, 2); g.lineTo(e, e); g.stroke(); // a gap beside the stroke, as Lucide does
            g.globalCompositeOperation = "source-over"; g.lineWidth = 2; g.lineCap = "round";
            g.beginPath(); g.moveTo(2, 2); g.lineTo(e, e); g.stroke();
        }
    }
}
