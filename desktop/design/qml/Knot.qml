// Yotland's mark: the six lambdas of the NixOS snowflake, each turned a quarter on the spot. turn 0 = snowflake … 1 = knot
// Two drawings, as type has optical sizes: under 40 the cuts between the pieces are wider, or they close up and it reads as a plain star
import QtQuick
import QtQuick.Shapes

Item {
    id: k
    property color color: "white"
    property real turn: 1
    property int size: 18
    property bool glass: false // the picture shows through; each piece catches as much light as it faces the sun, top left, also while it turns (`angle`)
    property real angle: 0
    rotation: angle
    readonly property string arm: size < 40
        ? "M-99.0,7.2L13.9,202.8L-40.2,202.8L-65.5,158.9L-90.8,202.8L-132.2,202.8L-138.6,191.8L-92.5,112.1L-126.0,54.1z"
        : "M-97.708,5.535l122.197,211.675 -56.157,.527 -32.624,-56.869 -32.856,56.565 -27.902,-.011 -14.291,-24.69 46.81,-80.49 -33.229,-57.826z"
    width: size; height: size
    Item {
        anchors.centerIn: parent
        scale: k.size / 460
        Repeater {
            model: 6
            Shape {
                required property int index
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    readonly property real light: 0.5 + 0.5 * Math.cos((index * 60 + k.angle - 111) * Math.PI / 180)
                    strokeWidth: k.glass ? 11 : -1
                    strokeColor: k.glass ? Qt.alpha(k.color, 0.75 + 0.25 * light) : "transparent"
                    joinStyle: ShapePath.MiterJoin
                    fillColor: k.glass ? Qt.alpha(k.color, 0.5 + 0.38 * light) : k.color
                    PathSvg { path: k.arm }
                }
                transform: [ // its own turn first, then its place in the ring (as `rotation` it would come first, and all six turn about one point)
                    Rotation { origin.x: -50.112; origin.y: 111.787; angle: -90 * k.turn },
                    Rotation { angle: index * 60 }
                ]
            }
        }
    }
}
