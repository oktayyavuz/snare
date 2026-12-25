import QtQuick
import QtQuick.Window
import org.kde.layershell as Layer
import snare

/* Durumlar: kapali → secim → kapali
                    secim → kayit → isleniyor → kapali
   "ileti" kısa bir bildirimdir; ekrandaki işi engellemez. */
Window {
    id: kok
    property string durum: "kapali"
    property string ileti: ""
    readonly property bool secimde: durum === "secim"
    visible: durum !== "kapali" || ileti !== ""
    color: "transparent"; title: "Snare"
    flags: Qt.FramelessWindowHint | (secimde ? 0 : Qt.WindowTransparentForInput)
    width: Screen.width; height: Screen.height
    Layer.Window.scope: "snare"
    Layer.Window.layer: Layer.Window.LayerOverlay
    Layer.Window.anchors: Layer.Window.AnchorLeft | Layer.Window.AnchorRight | Layer.Window.AnchorTop | Layer.Window.AnchorBottom
    Layer.Window.exclusionZone: -1
    Layer.Window.keyboardInteractivity: secimde ? Layer.Window.KeyboardInteractivityExclusive : Layer.Window.KeyboardInteractivityNone

    // ---- görüntü ve seçim ----
    property string goruntu: ""
    property string ekranAdi: ""
    property real olcek: 1
    property var pencereler: []
    property var s: null                 // seçim {x, y, w, h}
    property var imlecte: null           // seçim yokken farenin altındaki pencere
    readonly property var gorunen: s ?? imlecte
    property var isaretler: []
    property var cizilen: null
    property bool bekliyor: false

    function bas() {
        if (durum === "kayit") return kayit.dur()
        if (durum === "secim") return kapat()
        if (durum !== "kapali" || bekliyor) return
        // Kendi bildirimimiz görüntüye girmesin diye beklenir; kartın kapanışını KWin canlandırır, daha uzun sürer.
        cekim.interval = sonuc.visible ? 260 : 30
        bekliyor = true; ileti = ""; sonuc.visible = false
        cekim.start()
    }
    Timer { id: cekim; interval: 30; onTriggered: { kok.pencereler = yerler.liste(Qt.rect(kok.Screen.virtualX, kok.Screen.virtualY, kok.Screen.width, kok.Screen.height)); Depo.cagir({ k: "yakala" }) } }
    function kapat() { durum = "kapali"; if (goruntu) Depo.cagir({ k: "sil", yol: goruntu }); goruntu = ""; s = null; imlecte = null; isaretler = []; cizilen = null; cubuk.arac = ""; yaz.birak() }
    function bildir(m) { ileti = m; iletiSure.restart() }
    Timer { id: iletiSure; interval: 2200; onTriggered: kok.ileti = "" }

    Connections {
        target: Arka
        function onOlay(j) {
            const o = JSON.parse(j)
            switch (o.o) {
            case "bas": return kok.bas()
            case "goruntu": kok.bekliyor = false; kok.goruntu = o.yol; kok.ekranAdi = o.ekran; kok.olcek = o.olcek || 1; kok.durum = "secim"; alan.forceActiveFocus(); return
            case "hata": kok.bekliyor = false; if (kok.durum === "isleniyor") kok.durum = "kapali"; return kok.bildir(o.metin)
            case "kopyalandi": return kok.bildir("Kopyalandı")
            case "kaydedildi": return sonuc.goster("Görüntü kaydedildi", o.v, false)
            case "okundu": return kok.bildir((o.v.turkcesiz ? "Yazı kopyalandı (Türkçe harfler için tesseract-data-tur gerekli): " : "Yazı kopyalandı: ") + o.v.metin.replace(/\s+/g, " ").slice(0, 60))
            case "video": kok.durum = "kapali"; return sonuc.goster(o.v.ham ? "Video kırpılamadı, tam ekran kaydı saklandı" : "Video kaydedildi", o.v, true)
            }
        }
    }
    Component.onCompleted: Arka.hazir()
    Pencereler { id: yerler }
    Sonuc { id: sonuc }

    function ciktiAl(sonra) {
        yaz.bitir()
        const yol = Depo.cagir({ k: "gecici", uzanti: "png" })
        kirpik.grabToImage(r => { if (r.saveToFile(yol)) sonra(yol); else bildir("Görüntü yazılamadı."); kapat() }, Qt.size(Math.round(s.w * olcek), Math.round(s.h * olcek)))
    }
    function yap(is) {
        if (is === "geri") { if (isaretler.length) isaretler = isaretler.slice(0, -1); return }
        if (!s || durum !== "secim") return
        if (is === "video") {
            const e = [s.x, s.y, s.w, s.h].map(n => Math.round(n)); kayitAlani = { x: e[0], y: e[1], w: e[2], h: e[3], o: olcek, tam: e[2] >= width - 1 && e[3] >= height - 1 }
            const ad = ekranAdi; kapat(); durum = "kayit"; kayitYukle.active = true; return kayit.basla(ad)
        }
        ciktiAl(yol => Depo.cagir({ k: is, yol: yol }))
    }

    // ---- video ----
    property var kayitAlani: null
    // Kayıt parçası video kütüphanelerini belleğe alır; yalnız gerektiğinde yüklenir.
    Loader {
        id: kayitYukle
        active: false
        sourceComponent: Kayit {
            onBasladi: if (kok.kayitAlani.tam) kok.bildir("Kayıt başladı, bitirmek için Print")
            onBitti: {
                const a = kok.kayitAlani; kok.durum = "isleniyor"
                Depo.cagir({ k: "video", video: yol, ses: sesYolu, alan: a.tam ? null : [a.x * a.o, a.y * a.o, a.w * a.o, a.h * a.o] })
            }
            onHata: m => { kok.durum = "kapali"; kok.bildir(m) }
        }
    }
    readonly property Kayit kayit: kayitYukle.item
    onDurumChanged: if (durum === "kapali") Qt.callLater(() => { if (durum === "kapali") kayitYukle.active = false })
    // Kaydedilen alanın dışında durur, görüntüye girmez.
    Rectangle { visible: kok.durum === "kayit" && !kok.kayitAlani.tam; x: (kok.kayitAlani?.x ?? 0) - 4; y: (kok.kayitAlani?.y ?? 0) - 4; width: (kok.kayitAlani?.w ?? 0) + 8; height: (kok.kayitAlani?.h ?? 0) + 8; color: "transparent"; border { width: 3; color: "#ff4d3d" } }
    Rectangle {
        id: sayac
        readonly property var a: kok.kayitAlani ?? ({ x: 0, y: 0, w: 0, h: 0 })
        visible: kok.durum === "kayit" && !a.tam || kok.durum === "isleniyor"
        width: sy.width + 34; height: 44; radius: 11; color: Tema.kutu
        x: Math.max(8, Math.min(kok.width - width - 8, a.x + a.w / 2 - width / 2))
        // Altta yer yoksa üste, orada da yoksa içeri
        y: a.y + a.h + 60 < kok.height ? a.y + a.h + 14 : a.y > 60 ? a.y - 58 : a.y + 14
        Row {
            id: sy
            anchors.centerIn: parent; spacing: 11
            Rectangle { visible: kok.durum === "kayit"; width: 12; height: 12; radius: 6; color: "#ff4d3d"; anchors.verticalCenter: parent.verticalCenter }
            Yazi { id: syy; property int sn: 0; font { pixelSize: 17; weight: Font.DemiBold } text: kok.durum === "isleniyor" ? "Video hazırlanıyor" : !kok.kayit?.suruyor ? "Başlıyor" : Math.floor(sn / 60) + ":" + String(sn % 60).padStart(2, "0") + "   Bitirmek için Print" }
            Timer { running: kok.kayit?.suruyor ?? false; interval: 250; repeat: true; triggeredOnStart: true; onTriggered: syy.sn = (Date.now() - (kok.kayit?.baslangic ?? 0)) / 1000 }
        }
    }

    // ---- seçim ekranı ----
    Item {
        id: alan
        anchors.fill: parent; visible: kok.secimde; focus: true
        Image { id: tamResim; anchors.fill: parent; source: kok.goruntu ? "file://" + kok.goruntu : ""; cache: false; asynchronous: false; smooth: kok.olcek !== 1 }
        Rectangle { anchors.fill: parent; color: "#b304060b" }
        Item {
            id: kirpik
            visible: kok.gorunen !== null
            x: kok.gorunen?.x ?? 0; y: kok.gorunen?.y ?? 0; width: kok.gorunen?.w ?? 0; height: kok.gorunen?.h ?? 0; clip: true
            Item {
                x: -kirpik.x; y: -kirpik.y; width: kok.width; height: kok.height
                Image { id: seciliResim; anchors.fill: parent; source: tamResim.source; cache: false; asynchronous: false; smooth: kok.olcek !== 1 }
                Repeater { model: kok.isaretler; Isaret { required property var modelData; d: modelData; resim: seciliResim } }
                Loader { anchors.fill: parent; active: kok.cizilen !== null; sourceComponent: Isaret { d: kok.cizilen; resim: seciliResim } }
            }
        }
        Rectangle { visible: kirpik.visible; x: kirpik.x - 3; y: kirpik.y - 3; width: kirpik.width + 6; height: kirpik.height + 6; color: "transparent"; border { width: 3; color: "#ffffff" } }
        Repeater { model: kok.s && !fare.suruyor ? 4 : 0; Rectangle { required property int index; width: 14; height: 14; radius: 7; color: "#ffffff"; x: (kok.s?.x ?? 0) + (index % 2) * (kok.s?.w ?? 0) - 7; y: (kok.s?.y ?? 0) + (index > 1 ? 1 : 0) * (kok.s?.h ?? 0) - 7 } }

        MouseArea {
            id: fare
            anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
            property string is: ""       // yeni, tasi, kose, ciz
            property point ilk
            property var eski: null
            property int kose: -1
            readonly property bool suruyor: is === "yeni" || is === "kose"
            function icinde(x, y) { const s = kok.s; return s && x >= s.x && y >= s.y && x <= s.x + s.w && y <= s.y + s.h }
            function koseBul(x, y) { const s = kok.s; if (!s) return -1; for (let i = 0; i < 4; i++) if (Math.hypot(x - s.x - (i % 2) * s.w, y - s.y - (i > 1 ? s.h : 0)) < 18) return i; return -1 }
            function dikdortgen(ax, ay, bx, by) { bx = Math.max(0, Math.min(width, bx)); by = Math.max(0, Math.min(height, by)); return { x: Math.round(Math.min(ax, bx)), y: Math.round(Math.min(ay, by)), w: Math.max(1, Math.round(Math.abs(bx - ax))), h: Math.max(1, Math.round(Math.abs(by - ay))) } }
            function pencere(x, y) { return kok.pencereler.find(p => x >= p.x && y >= p.y && x < p.x + p.w && y < p.y + p.h) ?? null }
            property int sekil: Qt.CrossCursor
            cursorShape: sekil

            onPressed: m => {
                yaz.bitir()
                if (m.button === Qt.RightButton) return kok.s ? kok.temizle() : kok.kapat()
                ilk = Qt.point(m.x, m.y); eski = kok.s; kose = koseBul(m.x, m.y)
                if (cubuk.arac && icinde(m.x, m.y)) {
                    const a = cubuk.arac, p = { x: m.x, y: m.y }
                    if (a === "yazi") { is = ""; return yaz.ac(p) }
                    is = "ciz"
                    kok.cizilen = { a: a, r: cubuk.renk, n: a === "numara" ? [p] : [p, p], no: kok.isaretler.filter(x => x.a === "numara").length + 1 }
                } else if (kose >= 0) is = "kose"
                else if (icinde(m.x, m.y) && !cubuk.arac) is = "tasi"
                else is = "bekle"
            }
            onPositionChanged: m => {
                if (!pressed) { sekil = koseBul(m.x, m.y) >= 0 ? ([0, 3].includes(koseBul(m.x, m.y)) ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor) : icinde(m.x, m.y) && !cubuk.arac ? Qt.SizeAllCursor : Qt.CrossCursor; if (!kok.s) kok.imlecte = pencere(m.x, m.y); return }
                if (is === "bekle" && Math.hypot(m.x - ilk.x, m.y - ilk.y) > 6) { is = "yeni"; kok.isaretler = [] }
                if (is === "yeni") kok.s = dikdortgen(ilk.x, ilk.y, m.x, m.y)
                else if (is === "kose") { const e = eski; kok.s = dikdortgen(kose % 2 ? e.x : e.x + e.w, kose > 1 ? e.y : e.y + e.h, m.x, m.y) }
                else if (is === "tasi") kok.s = Object.assign({}, eski, { x: Math.round(Math.max(0, Math.min(width - eski.w, eski.x + m.x - ilk.x))), y: Math.round(Math.max(0, Math.min(height - eski.h, eski.y + m.y - ilk.y))) })
                else if (is === "ciz") { const c = kok.cizilen, p = { x: m.x, y: m.y }; kok.cizilen = Object.assign({}, c, { n: c.a === "kalem" ? [...c.n, p] : c.a === "numara" ? [p] : [c.n[0], p] }) }
            }
            onReleased: m => {
                if (is === "ciz") { const c = kok.cizilen, a = c.n[0], b = c.n[c.n.length - 1]; if (c.a === "kalem" || c.a === "numara" || Math.hypot(a.x - b.x, a.y - b.y) > 4) kok.isaretler = [...kok.isaretler, c]; kok.cizilen = null }
                else if (is === "bekle" && !kok.s) { const p = pencere(m.x, m.y); kok.s = p ? { x: p.x, y: p.y, w: p.w, h: p.h } : { x: 0, y: 0, w: width, h: height } }
                is = ""
            }
        }
        // Yazı aracı: tıklanan yerde yazılır.
        TextInput {
            id: yaz
            property var yer: null
            visible: yer !== null
            x: yer?.x ?? 0; y: (yer?.y ?? 0) - height / 2
            font { family: "Onest"; pixelSize: 32; weight: Font.Bold } color: cubuk.renk
            function ac(p) { yer = p; text = ""; forceActiveFocus() }
            function birak() { yer = null; text = ""; alan.forceActiveFocus() }
            function bitir() { if (yer === null) return; if (text.trim()) kok.isaretler = [...kok.isaretler, { a: "yazi", r: cubuk.renk, n: [yer], y: text }]; birak() }
            // onAccepted olayı yutmaz; Enter aynı anda kopyalamayı da tetiklerdi.
            Keys.onReturnPressed: bitir()
            Keys.onEnterPressed: bitir()
            Keys.onEscapePressed: birak()
            Rectangle { z: -1; anchors { fill: parent; margins: -8; rightMargin: -14 } radius: 7; color: "#66000000"; border { width: 1; color: "#80ffffff" } }
        }

        Rectangle {
            visible: kok.s !== null
            x: kok.s?.x ?? 0; y: Math.max(8, (kok.s?.y ?? 0) - 40); width: ol.implicitWidth + 20; height: 30; radius: 7; color: Tema.kutu
            Yazi { id: ol; anchors.centerIn: parent; text: Math.round((kok.s?.w ?? 0) * kok.olcek) + " × " + Math.round((kok.s?.h ?? 0) * kok.olcek); font { pixelSize: 16; weight: Font.DemiBold } }
        }
        Cubuk {
            id: cubuk
            visible: kok.s !== null && !fare.suruyor && fare.is !== "tasi"
            geriVar: kok.isaretler.length > 0
            x: Math.max(12, Math.min(kok.width - width - 12, (kok.s?.x ?? 0) + (kok.s?.w ?? 0) / 2 - width / 2))
            y: { const s = kok.s; if (!s) return 0; return s.y + s.h + 88 < kok.height ? s.y + s.h + 18 : s.y > 130 ? s.y - height - 48 : s.y + s.h - height - 18 }
            onIs: ad => kok.yap(ad)
        }
        Rectangle {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 60 }
            opacity: kok.s ? 0 : 1; visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Tema.duragan ? 0 : 160 } }
            width: ip.implicitWidth + 44; height: 48; radius: 11; color: Tema.kutu
            Yazi { id: ip; anchors.centerIn: parent; text: "Sürükleyerek alan seç ya da bir pencereye tıkla. Tüm ekran: Enter"; font.pixelSize: 18 }
        }
        Keys.onPressed: e => {
            const c = e.modifiers & Qt.ControlModifier, s = kok.s, K = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[e.key]
            e.accepted = true
            if (e.key === Qt.Key_Escape) { if (cubuk.arac) cubuk.arac = ""; else if (s) kok.temizle(); else kok.kapat() }
            else if (c && e.key === Qt.Key_Z) kok.yap("geri")
            else if (c && e.key === Qt.Key_A || !s && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)) { kok.s = { x: 0, y: 0, w: width, h: height } }
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || c && e.key === Qt.Key_C) kok.yap("kopyala")
            else if (c && e.key === Qt.Key_S) kok.yap("kaydet")
            else if (c && e.key === Qt.Key_T) kok.yap("oku")
            else if (c && e.key === Qt.Key_R) kok.yap("video")
            else if (K && s) {
                // Oklar taşır, Shift ile boyutlandırır; Ctrl on piksel
                const n = c ? 10 : 1
                kok.s = e.modifiers & Qt.ShiftModifier ? Object.assign({}, s, { w: Math.max(1, Math.min(width - s.x, s.w + K[0] * n)), h: Math.max(1, Math.min(height - s.y, s.h + K[1] * n)) }) : Object.assign({}, s, { x: Math.max(0, Math.min(width - s.w, s.x + K[0] * n)), y: Math.max(0, Math.min(height - s.h, s.y + K[1] * n)) })
            }
            else if (s && e.key >= Qt.Key_1 && e.key <= Qt.Key_7) { const a = cubuk.araclar[e.key - Qt.Key_1][0]; cubuk.arac = cubuk.arac === a ? "" : a }
            else e.accepted = false
        }
    }
    function temizle() { s = null; isaretler = []; cizilen = null; cubuk.arac = "" }

    Rectangle {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 120 }
        visible: kok.ileti !== "" && !kok.secimde
        width: Math.min(kok.width - 80, il.implicitWidth + 48); height: 52; radius: 12; color: Tema.kutu
        Yazi { id: il; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 40); text: kok.ileti; font { pixelSize: 18; weight: Font.DemiBold } }
    }
}
