import QtQuick
import QtQuick.Window
import org.kde.layershell as Layer
import org.kde.kirigami as Kirigami

/* Kaydedilen dosyanın nereye gittiğini gösteren kart. Kendi penceresidir: tıklanır ama
   çevresindeki ekranı engellemez. Üstünde durdukça kapanmaz. */
Window {
    id: k
    property string baslik
    property string yol
    property string yer
    property bool video: false
    property bool trimVar: false
    function goster(b, v, vid) { baslik = b; yol = v.yol; yer = v.yer; video = vid; trimVar = vid && Depo.cagir({ k: "trim-var" }) === true; visible = true }
    function yap(is) { Depo.cagir({ k: is, yol: yol }); visible = false }
    // Ana pencere gizliyken de görünsün
    transientParent: null
    visible: false; title: "Snare"; color: "transparent"; flags: Qt.FramelessWindowHint
    width: Math.min(Screen.width - 80, ic.implicitWidth + 32); height: 76
    Layer.Window.scope: "snare"
    Layer.Window.layer: Layer.Window.LayerOverlay
    Layer.Window.anchors: Layer.Window.AnchorBottom
    Layer.Window.margins.bottom: 110
    Layer.Window.exclusionZone: -1
    Layer.Window.keyboardInteractivity: Layer.Window.KeyboardInteractivityNone
    Timer { interval: 10000; running: k.visible && !ust.hovered; onTriggered: k.visible = false }

    component Dugme: Rectangle {
        id: d
        property string ad
        property bool asil: false
        signal tiklandi
        width: dy.implicitWidth + 32; height: 44; radius: 9; anchors.verticalCenter: parent?.verticalCenter
        color: asil ? (f.containsMouse ? "#e3e7ee" : "#ffffff") : f.containsMouse ? "#33ffffff" : "#1cffffff"
        Accessible.role: Accessible.Button; Accessible.name: ad
        Yazi { id: dy; anchors.centerIn: parent; text: d.ad; color: d.asil ? "#0a0d14" : Tema.yazi; font { pixelSize: 16; weight: Font.DemiBold } }
        MouseArea { id: f; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: d.tiklandi() }
    }
    Rectangle {
        anchors.fill: parent; radius: 14; color: Tema.kutu
        HoverHandler { id: ust }
        Row {
            id: ic
            anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
            height: parent.height; spacing: 10
            Column {
                anchors.verticalCenter: parent.verticalCenter; spacing: 3
                Yazi { text: k.baslik; font { pixelSize: 17; weight: Font.DemiBold } }
                Yazi { text: k.yer; width: Math.min(implicitWidth, 620); elide: Text.ElideMiddle; opacity: .78; font.pixelSize: 15 }
            }
            Item { width: 8; height: 1 }
            Dugme { ad: "Kes, küçült"; visible: k.trimVar; asil: true; onTiklandi: k.yap("trim") }
            Dugme { ad: "Klasörde aç"; asil: !k.trimVar; onTiklandi: k.yap("goster") }
            Dugme { ad: k.video ? "Oynat" : "Aç"; onTiklandi: k.yap("ac") }
            Rectangle {
                width: 36; height: 44; radius: 9; color: kf.containsMouse ? "#1cffffff" : "transparent"; anchors.verticalCenter: parent.verticalCenter
                Accessible.role: Accessible.Button; Accessible.name: "Kapat"
                Kirigami.Icon { anchors.centerIn: parent; width: 20; height: 20; source: "window-close"; isMask: true; color: "#ffffff" }
                MouseArea { id: kf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: k.visible = false }
            }
        }
    }
}
