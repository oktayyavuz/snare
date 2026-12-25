import QtQuick
import org.kde.taskmanager as TM
import org.kde.pipewire.record as PWR

// Ekranın tamamını kaydeder; alan, kayıt bitince kırpılır.
Item {
    id: k
    property string ekran
    property string yol
    property string sesYolu
    property bool istendi: false
    readonly property bool suruyor: kaydedici.state === PWR.PipeWireRecord.Recording
    property double baslangic: 0
    signal basladi
    signal bitti
    signal hata(string metin)
    function basla(e) { ekran = e; yol = Depo.cagir({ k: "gecici", uzanti: "mp4" }); sesYolu = Depo.cagir({ k: "gecici", uzanti: "wav" }); istendi = true; bekle.start() }
    function dur() { bekle.stop(); if (suruyor) { Depo.cagir({ k: "ses", yol: "" }); kaydedici.stop() } else { istendi = false; hata("Kayıt başlayamadı.") } }

    TM.ScreencastingRequest { id: istek; outputName: k.istendi ? k.ekran : ""; onNodeIdChanged: if (nodeId > 0 && k.istendi) Qt.callLater(kaydedici.start) }
    PWR.PipeWireRecord {
        id: kaydedici
        nodeId: istek.nodeId; output: k.yol; encoder: PWR.PipeWireRecord.H264Main
        property bool basladiMi: false
        onStateChanged: {
            if (state === PWR.PipeWireRecord.Recording) { basladiMi = true; bekle.stop(); k.baslangic = Date.now(); Depo.cagir({ k: "ses", yol: k.sesYolu }); k.basladi() }
            else if (state === PWR.PipeWireRecord.Idle && basladiMi) { basladiMi = false; k.istendi = false; k.bitti() }
        }
        onErrorFound: e => { if (!basladiMi) { bekle.stop(); k.istendi = false; k.hata("Kayıt başlayamadı: " + e) } else console.warn("snare: kayıt:", e) }
    }
    Timer { id: bekle; interval: 5000; onTriggered: { k.istendi = false; k.hata("Kayıt başlayamadı.") } }
}
