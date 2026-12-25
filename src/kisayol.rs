//! Genel kısayol: KGlobalAccel'e D-Bus üzerinden kaydolur. Tuşlar Sistem Ayarları'ndan değiştirilebilir.
use ordered_stream::OrderedStreamExt;
use zbus::{MatchRule, MessageStream, block_on, connection::Connection};

const HIZMET: &str = "org.kde.kglobalaccel";
/// Print ve Meta+Shift+S
const TUSLAR: [i32; 2] = [0x0100_0009, 0x1000_0000 | 0x0200_0000 | 0x53];
/// Bu tuşların önceki sahibi
const SPECTACLE: [&str; 4] = ["org.kde.spectacle.desktop", "_launch", "Spectacle", "Spectacle"];

fn kimlik() -> Vec<&'static str> { vec![crate::KIMLIK, "ac", "Snare", "Ekran görüntüsü al"] }
fn cagir<T, Y>(hat: &Connection, uye: &str, govde: T) -> zbus::Result<Y>
where T: serde::Serialize + zbus::zvariant::DynamicType, Y: serde::de::DeserializeOwned + zbus::zvariant::Type {
    let y = block_on(hat.call_method(Some(HIZMET), "/kglobalaccel", Some("org.kde.KGlobalAccel"), uye, &govde))?;
    y.body().deserialize::<Y>()
}
pub fn dinle(basildi: impl Fn()) -> zbus::Result<()> {
    let hat = &block_on(Connection::session())?;
    cagir::<_, ()>(hat, "doRegister", (kimlik(),))?;
    let mut bos = vec![];
    for t in TUSLAR { if cagir::<_, bool>(hat, "isGlobalShortcutAvailable", (t, crate::KIMLIK))? { bos.push(t); } }
    let _: Vec<i32> = cagir(hat, "setShortcut", (kimlik(), TUSLAR.to_vec(), 8u32))?;
    let _: Vec<i32> = cagir(hat, "setShortcut", (kimlik(), bos, 2u32))?;
    let yol: zbus::OwnedObjectPath = cagir(hat, "getComponent", (crate::KIMLIK,))?;
    let kural = MatchRule::builder().msg_type(zbus::message::Type::Signal).interface("org.kde.kglobalaccel.Component").member("globalShortcutPressed").path(yol).build()?;
    let mut l = block_on(MessageStream::for_match_rule(kural, hat, None))?;
    while let Some(m) = block_on(l.next()) { if m?.body().deserialize::<(String, String, i64)>().is_ok_and(|(_, e, _)| e == "ac") { basildi(); } }
    Ok(())
}
/// Tuşları Spectacle'dan alır ya da geri verir; Spectacle'ın öbür kısayollarına dokunmaz.
pub fn tuslar(al: bool) -> zbus::Result<bool> {
    let hat = &block_on(Connection::session())?;
    let mut p: Vec<i32> = cagir(hat, "shortcut", (SPECTACLE.to_vec(),))?;
    p.retain(|t| !TUSLAR.contains(t) && *t != 0);
    if al {
        cagir::<_, ()>(hat, "setForeignShortcut", (SPECTACLE.to_vec(), p))?;
        cagir::<_, ()>(hat, "doRegister", (kimlik(),))?;
        let y: Vec<i32> = cagir(hat, "setShortcut", (kimlik(), TUSLAR.to_vec(), 4u32 | 2))?;
        Ok(TUSLAR.iter().all(|t| y.contains(t)))
    } else {
        let _: bool = cagir(hat, "unregister", (crate::KIMLIK, "ac"))?;
        p.extend(TUSLAR);
        cagir::<_, ()>(hat, "setForeignShortcut", (SPECTACLE.to_vec(), p))?;
        Ok(true)
    }
}
