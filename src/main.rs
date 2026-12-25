//! Snare: ekran görüntüsü ve kaydı. Arka planda bekler, Print tuşuyla ya da `snare ac` ile açılır.
mod ekran;
mod kisayol;
mod kopru;

use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QString, QUrl};
use std::{env, fs, io::{BufRead, BufReader, Write}, os::unix::net::{UnixListener, UnixStream}, path::{Path, PathBuf}, process::ExitCode, thread, time::Duration};

pub const KIMLIK: &str = "io.github.oktayyavuz.snare";
const YARDIM: &str = "Snare: ekran görüntüsü al, üstüne çiz, kopyala, yazısını oku, videoya kaydet

  snare               arka planda başlat
  snare ac            seçim ekranını aç (kayıt sürüyorsa bitirir)
  snare kapat         arka plandan da çık
  snare tus-al        Print ve Meta+Shift+S tuşlarını Spectacle'dan al
  snare tus-birak     tuşları Spectacle'a geri ver
  snare izin          KWin görüntü izni var mı, tek pikselle dener
  snare --surum";

fn soket() -> Option<PathBuf> { env::var_os("XDG_RUNTIME_DIR").map(|d| Path::new(&d).join("snare.sock")) }

fn gonder(m: &str) -> bool {
    let Some(mut s) = soket().and_then(|y| UnixStream::connect(y).ok()) else { return false };
    let _ = s.set_write_timeout(Some(Duration::from_secs(2)));
    writeln!(s, "{m} {}", env::var("XDG_ACTIVATION_TOKEN").unwrap_or_default()).is_ok()
}
fn dinle() {
    let Some(y) = soket() else { return };
    let _ = fs::remove_file(&y);
    let Ok(d) = UnixListener::bind(&y) else { return };
    thread::spawn(move || for s in d.incoming().flatten() {
        let _ = s.set_read_timeout(Some(Duration::from_secs(2)));
        let mut l = String::new();
        if BufReader::new(s).read_line(&mut l).is_err() { continue; }
        let (k, _) = l.trim().split_once(' ').unwrap_or((l.trim(), ""));
        match k { "ac" => kopru::ac(), "kapat" => { let _ = fs::remove_file(&y); snare_cekirdek::temizle(); std::process::exit(0) } _ => {} }
    });
}

fn main() -> ExitCode {
    let a = env::args().nth(1).unwrap_or_default();
    let tus = |al| match kisayol::tuslar(al) {
        Ok(true) => ExitCode::SUCCESS,
        Ok(false) => { eprintln!("snare: Print tuşu alınamadı; Sistem Ayarları > Kısayollar > Snare'dan seçebilirsin."); ExitCode::FAILURE }
        Err(e) => { eprintln!("snare: kısayol değiştirilemedi: {e}"); ExitCode::FAILURE }
    };
    match a.as_str() {
        "" | "ac" => {}
        "kapat" => { gonder("kapat"); return ExitCode::SUCCESS }
        "izin" => return match ekran::al(Some((0, 0, 1, 1))) { Ok(_) => { println!("izin var"); ExitCode::SUCCESS } Err(e) => { eprintln!("snare: {e}"); ExitCode::FAILURE } },
        "tus-al" => return tus(true),
        "tus-birak" => return tus(false),
        "--surum" | "--version" => { println!("snare {}", env!("CARGO_PKG_VERSION")); return ExitCode::SUCCESS }
        "-h" | "--yardim" | "--help" => { println!("{YARDIM}"); return ExitCode::SUCCESS }
        x => { eprintln!("Bilinmeyen komut: {x}\n\n{YARDIM}"); return ExitCode::FAILURE }
    }
    if gonder(if a == "ac" { "ac" } else { "yokla" }) { return ExitCode::SUCCESS; }
    if a == "ac" { kopru::ac(); }
    snare_cekirdek::temizle();
    dinle();
    // Deneme oturumunda kısayola dokunulmaz.
    if env::var_os("SNARE_KISAYOLSUZ").is_none() {
        thread::spawn(|| if let Err(e) = kisayol::dinle(|| kopru::ac()) { eprintln!("snare: kısayol kaydedilemedi: {e}"); });
    }
    let mut app = QGuiApplication::new();
    QGuiApplication::set_desktop_file_name(&QString::from(KIMLIK));
    if let Some(a) = app.as_mut() { a.set_application_name(&QString::from("snare")); }
    let mut m = QQmlApplicationEngine::new();
    if let Some(m) = m.as_mut() { m.load(&QUrl::from("qrc:/qt/qml/snare/arayuz/Ana.qml")); }
    let kod = app.as_mut().map_or(1, |a| a.exec());
    if let Some(y) = soket() { let _ = fs::remove_file(y); }
    std::process::exit(kod);
}
