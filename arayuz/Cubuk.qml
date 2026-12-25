import QtQuick
import org.kde.kirigami as Kirigami

// Seçimin altındaki araç çubuğu
Rectangle {
    id: k
    property string arac: ""
    property string renk: renkler[0]
    property bool geriVar: false
    signal is(string ad)
    readonly property var renkler: ["#ff4d3d", "#ffc53d", "#35c46a", "#3d8bff", "#ffffff"]
    readonly property var araclar: [["ok", "draw-arrow", "Ok"], ["kalem", "draw-freehand", "Kalem"], ["kutu", "draw-rectangle", "Kutu"], ["vurgu", "draw-highlight", "Vurgula"], ["bulanik", "blurfx", "Gizle"], ["numara", "format-text-superscript", "Numara"], ["yazi", "draw-text", "Yazı"]]
    width: sira.width + 14; height: 60; radius: 14; color: Tema.kutu
    MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor }

    component Dugme: Rectangle {
        id: d
        property string simge
        property string ad
        property bool secili: false
        property bool acik: true
        signal tiklandi
        width: 46; height: 46; radius: 9; opacity: acik ? 1 : .35
        color: secili ? Tema.secili : f.containsMouse && acik ? "#1cffffff" : "transparent"
        Accessible.role: Accessible.Button; Accessible.name: ad
        Kirigami.Icon { anchors.centerIn: parent; width: 24; height: 24; source: d.simge; isMask: true; color: "#ffffff" }
        MouseArea { id: f; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (d.acik) d.tiklandi() }
        // Simgenin ne yaptığı üstüne gelince yazar.
        Rectangle { visible: f.containsMouse; z: 9; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: 14 } width: y.implicitWidth + 20; height: 32; radius: 7; color: Tema.kutu; Yazi { id: y; anchors.centerIn: parent; text: d.ad; font.pixelSize: 15 } }
    }
    component Cizgi: Item { width: 13; height: 46; Rectangle { anchors.centerIn: parent; width: 1; height: 28; color: "#24ffffff" } }

    Row {
        id: sira
        anchors.centerIn: parent; spacing: 4
        Repeater { model: k.araclar; Dugme { required property var modelData; required property int index; simge: modelData[1]; ad: modelData[2] + "  " + (index + 1); secili: k.arac === modelData[0]; onTiklandi: k.arac = secili ? "" : modelData[0] } }
        Cizgi {}
        Repeater {
            model: k.renkler
            Rectangle {
                required property string modelData
                width: 32; height: 46; radius: 9; color: k.renk === modelData ? "#33ffffff" : "transparent"
                Rectangle { anchors.centerIn: parent; width: 20; height: 20; radius: 10; color: parent.modelData }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: k.renk = parent.modelData }
            }
        }
        Cizgi {}
        Dugme { simge: "edit-undo"; ad: "Geri al  Ctrl Z"; acik: k.geriVar; onTiklandi: k.is("geri") }
        Dugme { simge: "edit-select-text"; ad: "Yazıyı kopyala  Ctrl T"; onTiklandi: k.is("oku") }
        Dugme { simge: "media-record"; ad: "Video kaydet  Ctrl R"; onTiklandi: k.is("video") }
        Dugme { simge: "document-save"; ad: "Kaydet  Ctrl S"; onTiklandi: k.is("kaydet") }
        Rectangle {
            width: kop.implicitWidth + 36; height: 46; radius: 9; color: kf.containsMouse ? "#e3e7ee" : "#ffffff"
            Accessible.role: Accessible.Button; Accessible.name: "Kopyala"
            Yazi { id: kop; anchors.centerIn: parent; text: "Kopyala"; color: "#0a0d14"; font { pixelSize: 16; weight: Font.DemiBold } }
            MouseArea { id: kf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: k.is("kopyala") }
        }
    }
}
