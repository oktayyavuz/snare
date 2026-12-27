//! Snare'ın mantığı: ham ekran görüntüsünü resme çevirme, kaydetme, pano, yazı okuma ve videoyu alana kırpma.
use serde_json::{Value, json};
use std::{fs, path::{Path, PathBuf}, process::{Command, Stdio}, sync::{OnceLock, atomic::{AtomicU32, Ordering}}, thread};

pub struct Ham { pub en: u32, pub boy: u32, pub satir: u32, pub bicim: u32, pub veri: Vec<u8> }

/// KWin'in verdiği ham kareyi sıkıştırmadan BMP yapar: PNG'ye göre onlarca kat hızlı, yalnız bellekteki klasörde durur.
pub fn bmp(h: &Ham) -> Result<Vec<u8>, String> {
    // QImage biçimleri: 4-6 BGRA, 16-18 RGBA
    let (r, b) = match h.bicim { 4..=6 => (0x00ff_0000u32, 0xffu32), 16..=18 => (0xff, 0x00ff_0000), x => return Err(format!("bilinmeyen görüntü biçimi: {x}")) };
    let satir = h.en as usize * 4;
    if h.en == 0 || h.boy == 0 || (h.satir as usize) < satir || h.veri.len() < h.satir as usize * (h.boy as usize - 1) + satir { return Err("görüntü eksik geldi".into()); }
    let mut c = Vec::with_capacity(66 + satir * h.boy as usize);
    c.extend(b"BM"); c.extend(((66 + satir * h.boy as usize) as u32).to_le_bytes()); c.extend([0; 4]); c.extend(66u32.to_le_bytes());
    c.extend(40u32.to_le_bytes()); c.extend(h.en.to_le_bytes()); c.extend((-(h.boy as i32)).to_le_bytes());
    c.extend(1u16.to_le_bytes()); c.extend(32u16.to_le_bytes()); c.extend(3u32.to_le_bytes()); c.extend([0; 20]);
    for m in [r, 0xff00, b] { c.extend(m.to_le_bytes()); }
    for y in 0..h.boy as usize { let i = y * h.satir as usize; c.extend(&h.veri[i..i + satir]); }
    Ok(c)
}

static NO: AtomicU32 = AtomicU32::new(0);
/// Geçici dosyalar yalnız bellekte duran, kullanıcıya özel klasörde tutulur.
pub fn gecici(uzanti: &str) -> PathBuf {
    let d = std::env::var_os("XDG_RUNTIME_DIR").map_or_else(std::env::temp_dir, PathBuf::from).join("snare");
    let _ = fs::create_dir_all(&d);
    d.join(format!("{}-{}.{uzanti}", std::process::id(), NO.fetch_add(1, Ordering::Relaxed)))
}
pub fn temizle() { if let Some(d) = gecici("x").parent() { for e in fs::read_dir(d).into_iter().flatten().flatten() { let _ = fs::remove_file(e.path()); } } }

fn klasor(tur: &str, alt: &str) -> PathBuf {
    let o = Command::new("xdg-user-dir").arg(tur).output().map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string()).unwrap_or_default();
    let ev = PathBuf::from(std::env::var_os("HOME").unwrap_or_default());
    let d = (if o.is_empty() || Path::new(&o) == ev { ev.join(if tur == "VIDEOS" { "Videolar" } else { "Resimler" }) } else { o.into() }).join(alt);
    let _ = fs::create_dir_all(&d); d
}
fn tarih() -> String { Command::new("date").arg("+%Y-%m-%d %H.%M.%S").output().map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string()).unwrap_or_default() }
/// Aynı saniyede ikinci kez kaydedilince eskisinin üstüne yazmaz.
pub fn bos_ad(d: &Path, ad: &str, uzanti: &str) -> PathBuf {
    (1..).map(|n| d.join(if n == 1 { format!("{ad}.{uzanti}") } else { format!("{ad} ({n}).{uzanti}") })).find(|y| !y.exists()).unwrap()
}
/// Arayüze dosyanın yolunu, bir de ev klasörünü ~ yapan okunur halini verir.
fn kayit(y: &Path) -> Value {
    let ev = PathBuf::from(std::env::var_os("HOME").unwrap_or_default());
    let yer = y.strip_prefix(&ev).ok().filter(|_| !ev.as_os_str().is_empty()).map_or_else(|| y.display().to_string(), |k| format!("~/{}", k.display()));
    json!({ "yol": y.to_string_lossy(), "yer": yer })
}
/// Dosya yöneticisine verilecek adres; harf ve rakam dışındakiler kaçırılır.
pub fn adres(y: &str) -> String {
    y.bytes().fold("file://".to_string(), |mut a, b| { if b.is_ascii_alphanumeric() || b"/-_.~".contains(&b) { a.push(b as char) } else { a += &format!("%{b:02X}") } a })
}
fn tasi(k: &Path, h: &Path) -> std::io::Result<()> { fs::rename(k, h).or_else(|_| { fs::copy(k, h)?; fs::remove_file(k) }) }

fn pano(veri: Vec<u8>, tur: &str) -> Result<(), String> {
    use wl_clipboard_rs::copy::{MimeType, Options, Source};
    let t = if tur == "metin" { MimeType::Text } else { MimeType::Specific(tur.into()) };
    Options::new().copy(Source::Bytes(veri.into()), t).map_err(|e| e.to_string())
}

fn diller() -> &'static str {
    static D: OnceLock<String> = OnceLock::new();
    D.get_or_init(|| {
        let o = Command::new("tesseract").arg("--list-langs").output().map(|o| String::from_utf8_lossy(&o.stdout).into_owned()).unwrap_or_default();
        ["tur", "eng"].iter().filter(|d| o.lines().any(|l| l == **d)).copied().collect::<Vec<_>>().join("+")
    })
}
/// Görüntüdeki yazı; önce büyütülür, küçük ekran yazısını tesseract ancak öyle okur.
fn oku(y: &Path) -> Result<Value, String> {
    if diller().is_empty() { return Err("Yazı okumak için tesseract ve dil verisi gerekiyor.".into()); }
    let buyuk = gecici("png");
    let oldu = Command::new("ffmpeg").args(["-y", "-v", "error", "-i"]).arg(y).args(["-vf", "scale=iw*3:-1:flags=lanczos,format=gray"]).arg(&buyuk).status().is_ok_and(|s| s.success());
    let o = Command::new("tesseract").arg(if oldu { &buyuk } else { y }).args(["stdout", "-l", diller(), "--psm", "6"]).stderr(Stdio::null()).output().map_err(|e| e.to_string());
    let _ = fs::remove_file(buyuk);
    let m = String::from_utf8_lossy(&o?.stdout).lines().map(str::trim_end).collect::<Vec<_>>().join("\n").trim().to_string();
    if m.is_empty() { return Err("Bu alanda okunabilen yazı yok.".into()); }
    pano(m.clone().into_bytes(), "metin")?;
    Ok(json!({ "metin": m, "turkcesiz": !diller().contains("tur") }))
}

/// Kaydı seçilen alana kırpar, varsa sesi ekler.
pub fn video_komutu(video: &str, ses: Option<&str>, alan: Option<[i64; 4]>, hedef: &str) -> Vec<String> {
    let mut a: Vec<String> = ["-y", "-v", "error", "-i", video].map(String::from).into();
    if let Some(s) = ses { a.extend(["-i", s].map(String::from)); }
    a.extend(["-map", "0:v:0"].map(String::from));
    if ses.is_some() { a.extend(["-map", "1:a:0", "-c:a", "aac", "-b:a", "160k", "-shortest"].map(String::from)); }
    match alan {
        // H.264 çift sayılı ölçü ister.
        Some([x, y, w, h]) => a.extend(["-vf".into(), format!("crop={}:{}:{}:{}", (w & !1).max(2), (h & !1).max(2), x.max(0), y.max(0)), "-c:v".into(), "libx264".into(), "-preset".into(), "veryfast".into(), "-crf".into(), "19".into(), "-pix_fmt".into(), "yuv420p".into()]),
        None => a.extend(["-c:v", "copy"].map(String::from)),
    }
    a.extend(["-movflags", "+faststart", hedef].map(String::from));
    a
}
fn video(i: &Value) -> Result<Value, String> {
    let v = i["video"].as_str().unwrap_or("");
    if fs::metadata(v).map_or(0, |m| m.len()) < 1000 { return Err("Kayıt alınamadı.".into()); }
    let ses = i["ses"].as_str().filter(|s| fs::metadata(s).is_ok_and(|m| m.len() > 4000));
    let alan = i["alan"].as_array().and_then(|a| <[i64; 4]>::try_from(a.iter().map(|n| n.as_f64().unwrap_or(0.0).round() as i64).collect::<Vec<_>>()).ok());
    let d = klasor("VIDEOS", "Ekran Yayınları");
    let hedef = bos_ad(&d, &format!("Ekran kaydı {}", tarih()), "mp4");
    let h = hedef.to_string_lossy().into_owned();
    let o = Command::new("ffmpeg").args(video_komutu(v, ses, alan, &h)).stdin(Stdio::null()).output().map_err(|e| e.to_string())?;
    if !o.status.success() {
        // Kırpma başarısızsa ham kayıt kaybolmasın.
        let _ = fs::remove_file(&hedef); let ham = bos_ad(&d, &format!("Ekran kaydı {} (tam ekran)", tarih()), "mp4");
        tasi(Path::new(v), &ham).map_err(|e| format!("Video işlenemedi: {e}"))?;
        let mut c = kayit(&ham); c["ham"] = json!(true); return Ok(c);
    }
    let _ = fs::remove_file(v); if let Some(s) = ses { let _ = fs::remove_file(s); }
    Ok(kayit(&hedef))
}

fn trim() -> Option<PathBuf> { [std::env::var_os("HOME").map(|h| PathBuf::from(h).join(".local/bin/trim")), Some("/usr/bin/trim".into())].into_iter().flatten().find(|y| y.exists()) }
/// Uzun sürenler ayrı iş parçacığında yapılır, sonuç `olay` ile döner.
pub fn cagir(i: Value, olay: fn(Value)) -> Value {
    let y = |k: &str| i[k].as_str().unwrap_or("").to_string();
    let (is, yol) = (y("k"), y("yol"));
    let don = move |ad: &str, r: Result<Value, String>| olay(match r { Ok(v) => json!({ "o": ad, "v": v }), Err(e) => json!({ "o": "hata", "metin": e }) });
    match is.as_str() {
        "gecici" => json!(gecici(&y("uzanti")).to_string_lossy()),
        "sil" => { let _ = fs::remove_file(yol); Value::Null }
        "kopyala" => { thread::spawn(move || { let b = fs::read(&yol); let _ = fs::remove_file(&yol); don("kopyalandi", b.map_err(|e| e.to_string()).and_then(|b| pano(b, "image/png")).map(|_| Value::Null)) }); Value::Null }
        "kaydet" => { thread::spawn(move || {
            let h = bos_ad(&klasor("PICTURES", "Ekran Görüntüleri"), &format!("Ekran görüntüsü {}", tarih()), "png");
            don("kaydedildi", tasi(Path::new(&yol), &h).map(|_| kayit(&h)).map_err(|e| e.to_string()))
        }); Value::Null }
        "oku" => { thread::spawn(move || { let r = oku(Path::new(&yol)); let _ = fs::remove_file(&yol); don("okundu", r) }); Value::Null }
        "video" => { thread::spawn(move || don("video", video(&i))); Value::Null }
        "ac" => { let _ = Command::new("systemd-run").args(["--user", "--collect", "--quiet", "--property=ExitType=cgroup", "xdg-open", &yol]).spawn().map(|mut p| thread::spawn(move || p.wait())); Value::Null }
        // Trim kuruluysa kaydedilen video oradan kesilip küçültülebilir.
        "trim-var" => json!(trim().is_some()),
        "trim" => { if let Some(t) = trim() { let _ = Command::new("systemd-run").args(["--user", "--collect", "--quiet", "--property=ExitType=cgroup"]).arg(t).arg(&yol).spawn().map(|mut p| thread::spawn(move || p.wait())); } Value::Null }
        "goster" => { let _ = Command::new("busctl").args(["--user", "call", "org.freedesktop.FileManager1", "/org/freedesktop/FileManager1", "org.freedesktop.FileManager1", "ShowItems", "ass", "1", &adres(&yol), ""]).spawn().map(|mut p| thread::spawn(move || p.wait())); Value::Null }
        _ => json!({ "hata": "bilinmeyen istek" }),
    }
}

#[cfg(test)]
mod testler {
    use super::*;
    #[test]
    fn bmp_yazar() {
        let h = Ham { en: 2, boy: 2, satir: 12, bicim: 6, veri: vec![1, 2, 3, 255, 4, 5, 6, 255, 9, 9, 9, 9, 7, 8, 9, 255, 10, 11, 12, 255] };
        let b = bmp(&h).unwrap();
        assert_eq!((b.len(), &b[..2], &b[66..74]), (66 + 16, &b"BM"[..], &[1, 2, 3, 255, 4, 5, 6, 255][..]));
        assert!(bmp(&Ham { veri: vec![0; 10], ..h }).is_err());
        assert!(bmp(&Ham { en: 1, boy: 1, satir: 4, bicim: 25, veri: vec![0; 4] }).is_err());
    }
    #[test]
    fn ad_cakismaz() {
        let d = std::env::temp_dir().join(format!("snare-{}", std::process::id())); fs::create_dir_all(&d).unwrap();
        let a = bos_ad(&d, "x", "png"); fs::write(&a, "").unwrap();
        assert!(bos_ad(&d, "x", "png").ends_with("x (2).png")); fs::remove_dir_all(d).unwrap();
    }
    #[test]
    fn adres_kacirir() {
        assert_eq!(adres("/a b/kaydı %1.mp4"), "file:///a%20b/kayd%C4%B1%20%251.mp4");
    }
    #[test]
    fn kirpma() {
        let k = video_komutu("v", Some("s"), Some([10, 20, 301, 201]), "h").join(" ");
        assert!(k.contains("crop=300:200:10:20") && k.contains("-map 1:a:0"));
        assert!(video_komutu("v", None, None, "h").join(" ").contains("-c:v copy"));
    }
}
