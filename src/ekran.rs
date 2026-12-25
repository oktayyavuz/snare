//! KWin'den ekranın o anki görüntüsü. Yalnız masaüstü dosyasında izni olan programa verilir.
use snare_cekirdek::Ham;
use std::{collections::HashMap, io::Read, os::fd::OwnedFd, thread};
use zbus::{block_on, connection::Connection, Fd, OwnedVariant, Variant};

/// (görüntü, ekranın adı, ölçeği). `alan` verilirse yalnız orası.
pub fn al(alan: Option<(i32, i32, u32, u32)>) -> Result<(Ham, String, f64), String> {
    let h = |e: zbus::Error| if e.to_string().contains("NoAuthorized") { "KWin ekran görüntüsü izni vermedi; kur.sh ile yeniden kur.".to_string() } else { e.to_string() };
    let hat = block_on(Connection::session()).map_err(h)?;
    let (mut oku, yaz) = std::io::pipe().map_err(|e| e.to_string())?;
    let okuyan = thread::spawn(move || { let mut v = Vec::with_capacity(1 << 23); let _ = oku.read_to_end(&mut v); v });
    let s: HashMap<&str, Variant> = [("native-resolution", Variant::from(true)), ("include-cursor", Variant::from(false))].into();
    let (yol, ara) = ("/org/kde/KWin/ScreenShot2", Some("org.kde.KWin.ScreenShot2"));
    let fd = Fd::from(OwnedFd::from(yaz));
    // Gövde bu satırda biter: yazma ucu bizde açık kalırsa okuyan taraf sonu göremez.
    let y = match alan {
        None => block_on(hat.call_method(Some("org.kde.KWin"), yol, ara, "CaptureActiveScreen", &(s, fd))),
        Some((x, y, w, b)) => block_on(hat.call_method(Some("org.kde.KWin"), yol, ara, "CaptureArea", &(x, y, w, b, s, fd))),
    }.map_err(h)?;
    let m: HashMap<String, OwnedVariant> = y.body().deserialize().map_err(h)?;
    let u = |k: &str| m.get(k).and_then(|v| u32::try_from(v).ok()).unwrap_or(0);
    let ekran = m.get("screen").and_then(|v| <&str>::try_from(v).ok()).unwrap_or("").to_string();
    let olcek = m.get("scale").and_then(|v| f64::try_from(v).ok()).unwrap_or(1.0);
    Ok((Ham { en: u("width"), boy: u("height"), satir: u("stride"), bicim: u("format"), veri: okuyan.join().map_err(|_| "görüntü okunamadı")? }, ekran, olcek))
}
