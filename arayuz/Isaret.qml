import QtQuick
import QtQuick.Shapes

// Resmin üstündeki tek işaret: kalem, ok, kutu, vurgu, gizleme, numara, yazı.
Item {
    id: k
    property var d
    property Item resim
    readonly property var a: d.n[0]
    readonly property var b: d.n[d.n.length - 1]
    readonly property real sol: Math.min(a.x, b.x)
    readonly property real ust: Math.min(a.y, b.y)
    readonly property real en: Math.abs(b.x - a.x)
    readonly property real boy: Math.abs(b.y - a.y)
    anchors.fill: parent

    Loader { anchors.fill: parent; sourceComponent: ({ kalem: kalem, ok: ok, kutu: kutu, vurgu: vurgu, bulanik: bulanik, numara: numara, yazi: yazi })[k.d.a] ?? null }

    Component {
        id: kalem
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: k.d.r; strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathPolyline { path: k.d.n.length > 1 ? k.d.n.map(p => Qt.point(p.x, p.y)) : [Qt.point(k.a.x, k.a.y), Qt.point(k.a.x + .1, k.a.y)] } }
        }
    }
    Component {
        id: ok
        Shape {
            id: s
            readonly property real u: Math.hypot(k.b.x - k.a.x, k.b.y - k.a.y)
            readonly property real t: Math.atan2(k.b.y - k.a.y, k.b.x - k.a.x)
            readonly property real bas: Math.min(34, u * .5)
            visible: u > 4; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: k.d.r; strokeWidth: 7; fillColor: "transparent"; capStyle: ShapePath.RoundCap; startX: k.a.x; startY: k.a.y; PathLine { x: k.b.x - Math.cos(s.t) * s.bas * .7; y: k.b.y - Math.sin(s.t) * s.bas * .7 } }
            ShapePath {
                strokeWidth: -1; fillColor: k.d.r; startX: k.b.x; startY: k.b.y
                PathLine { x: k.b.x - Math.cos(s.t - .45) * s.bas; y: k.b.y - Math.sin(s.t - .45) * s.bas }
                PathLine { x: k.b.x - Math.cos(s.t + .45) * s.bas; y: k.b.y - Math.sin(s.t + .45) * s.bas }
            }
        }
    }
    Component { id: kutu; Item { Rectangle { x: k.sol - 3; y: k.ust - 3; width: k.en + 6; height: k.boy + 6; color: "transparent"; radius: 3; border { width: 6; color: k.d.r } } } }
    Component { id: vurgu; Item { Rectangle { x: k.sol; y: k.ust; width: k.en; height: k.boy; color: "#ffe04a"; opacity: .38 } } }
    Component {
        id: bulanik
        Item {
            // Önce küçültülür, sonra büyütülür: ayrıntı gerçekten kaybolur, geri çıkarılamaz.
            ShaderEffectSource {
                visible: k.en > 3 && k.boy > 3
                x: k.sol; y: k.ust; width: k.en; height: k.boy; smooth: false
                sourceItem: k.resim; sourceRect: Qt.rect(k.sol, k.ust, k.en, k.boy)
                textureSize: Qt.size(Math.max(1, Math.round(k.en / 16)), Math.max(1, Math.round(k.boy / 16)))
            }
        }
    }
    Component { id: numara; Item { Rectangle { x: k.b.x - 23; y: k.b.y - 23; width: 46; height: 46; radius: 23; color: k.d.r; Yazi { anchors.centerIn: parent; text: k.d.no; font { pixelSize: 25; weight: Font.Bold } color: k.d.r === "#ffffff" || k.d.r === "#ffc53d" ? "#10141d" : "#ffffff" } } } }
    Component { id: yazi; Item { Yazi { x: k.a.x; y: k.a.y - height / 2; text: k.d.y ?? ""; elide: Text.ElideNone; font { pixelSize: 32; weight: Font.Bold } color: k.d.r; style: Text.Outline; styleColor: k.d.r === "#ffffff" ? "#cc000000" : "#99000000" } } }
}
