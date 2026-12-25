//! Rust ile QML arasındaki tek nesne. Mantık `snare-cekirdek` içinde.
use core::pin::Pin;
use cxx_qt::Threading;
use cxx_qt_lib::QString;
use serde_json::{Value, json};
use std::{fs, sync::Mutex, thread};

#[cxx_qt::bridge]
pub mod ffi {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }
    unsafe extern "RustQt" {
        #[qobject]
        #[qml_element]
        #[qml_singleton]
        type Arka = super::ArkaRust;
        #[qsignal]
        fn olay(self: Pin<&mut Arka>, veri: QString);
        #[qinvokable]
        fn cagir(self: Pin<&mut Arka>, istek: &QString) -> QString;
        /// Haberleri almaya başlar.
        #[qinvokable]
        fn hazir(self: Pin<&mut Arka>);
    }
    impl cxx_qt::Threading for Arka {}
}
#[derive(Default)]
pub struct ArkaRust;

type Yayici = Box<dyn Fn(String) + Send>;
static YAYICI: Mutex<Option<Yayici>> = Mutex::new(None);
/// Arayüz hazır olmadan istendiyse
static BEKLEYEN: Mutex<bool> = Mutex::new(false);

pub fn yay(v: Value) { if let Ok(y) = YAYICI.lock() { if let Some(f) = y.as_ref() { f(v.to_string()); } } }
/// Arayüze "basıldı" der; kayıt sürüyorsa durur, değilse arayüz görüntüyü ister.
pub fn ac() { if YAYICI.lock().is_ok_and(|y| y.is_some()) { yay(json!({ "o": "bas" })) } else { *BEKLEYEN.lock().unwrap() = true } }

fn yakala() {
    thread::spawn(|| yay(match crate::ekran::al(None).and_then(|(h, ekran, olcek)| {
        let y = snare_cekirdek::gecici("bmp");
        fs::write(&y, snare_cekirdek::bmp(&h)?).map_err(|e| e.to_string())?;
        Ok(json!({ "o": "goruntu", "yol": y.to_string_lossy(), "en": h.en, "boy": h.boy, "ekran": ekran, "olcek": olcek }))
    }) { Ok(v) => v, Err(e) => json!({ "o": "hata", "metin": e }) }));
}

impl ffi::Arka {
    fn cagir(self: Pin<&mut Self>, istek: &QString) -> QString {
        let i: Value = serde_json::from_str(&istek.to_string()).unwrap_or_default();
        if i["k"] == "yakala" { yakala(); return QString::from("null"); }
        if i["k"] == "ses" { return QString::from(&ses(i["yol"].as_str().unwrap_or("")).to_string()); }
        QString::from(&snare_cekirdek::cagir(i, yay).to_string())
    }
    fn hazir(self: Pin<&mut Self>) {
        let t = self.qt_thread();
        *YAYICI.lock().unwrap() = Some(Box::new(move |s| { let _ = t.queue(move |a| a.olay(QString::from(&s))); }));
        if std::mem::take(&mut *BEKLEYEN.lock().unwrap()) { yay(json!({ "o": "bas" })); }
    }
}

static SES: Mutex<Option<std::process::Child>> = Mutex::new(None);
/// Bilgisayarın çaldığı sesi kaydeder (mikrofonu değil). Boş yol kaydı bitirir.
fn ses(yol: &str) -> Value {
    use std::{io::Write, process::{Command, Stdio}};
    let mut s = SES.lock().unwrap();
    if let Some(mut p) = s.take() {
        if let Some(mut g) = p.stdin.take() { let _ = g.write_all(b"q"); }
        for _ in 0..40 { if p.try_wait().is_ok_and(|x| x.is_some()) { break; } thread::sleep(std::time::Duration::from_millis(25)); }
        let _ = p.kill(); let _ = p.wait();
    }
    if !yol.is_empty() { *s = Command::new("ffmpeg").args(["-y", "-v", "error", "-f", "pulse", "-i", "@DEFAULT_MONITOR@", "-c:a", "pcm_s16le", yol]).stdin(Stdio::piped()).stdout(Stdio::null()).stderr(Stdio::null()).spawn().ok(); }
    json!(s.is_some())
}
