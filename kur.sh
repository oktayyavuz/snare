#!/usr/bin/env bash
# Snare'ı yalnız bu kullanıcıya kurar. Yönetici yetkisi istemez.
#   ./kur.sh              kur
#   ./kur.sh --otomatik   kur ve oturum açılınca başlat
#   ./kur.sh --tus        Print ve Meta+Shift+S tuşlarını da Snare'a ver (kaldırınca Spectacle'a döner)
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
KIMLIK=io.github.oktayyavuz.snare
VERI="${XDG_DATA_HOME:-$HOME/.local/share}"; AYAR="${XDG_CONFIG_HOME:-$HOME/.config}"; KOMUT="$HOME/.local/bin"
OTOMATIK=0; TUS=0
for a in "$@"; do
  case "$a" in
    --otomatik) OTOMATIK=1 ;; --tus) TUS=1 ;;
    -h|--yardim|--help) sed -n '2,5p' "$0" | cut -c3-; exit 0 ;;
    *) echo "Bilinmeyen seçenek: $a" >&2; exit 2 ;;
  esac
done
eksik=()
[ -x hazir/snare ] || command -v cargo >/dev/null || eksik+=("cargo (Rust)")
QML="$(qtpaths6 --query QT_INSTALL_QML 2>/dev/null || echo /usr/lib/qt6/qml)"
for m in org/kde/layershell org/kde/kirigami org/kde/taskmanager org/kde/pipewire; do [ -d "$QML/$m" ] || eksik+=("$m"); done
if [ ${#eksik[@]} -gt 0 ]; then
  echo "Kurulamadı, şunlar eksik:" >&2; printf '  - %s\n' "${eksik[@]}" >&2
  echo "Snare, KDE Plasma 6 (Wayland) için yazıldı: plasma-workspace, layer-shell-qt, kirigami, kpipewire." >&2; exit 1
fi
command -v ffmpeg >/dev/null || echo "Not: ffmpeg yok; video kaydı çalışmayacak."
command -v tesseract >/dev/null || echo "Not: tesseract yok; yazı okuma çalışmayacak."

if [ -x hazir/snare ]; then IKILI=hazir/snare; else
  # Derleme proje klasörünün dışında yapılır.
  D="${SNARE_DERLEME:-}"
  if [ -z "$D" ]; then mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}"; D="$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/snare-derleme.XXXXXX")"; trap 'rm -rf "$D"' EXIT; fi
  echo "Derleniyor, bir iki dakika sürebilir..."
  CARGO_TARGET_DIR="$D" cargo build --release --locked --quiet
  IKILI="$D/release/snare"
fi

ACIKTI=0; [ -S "${XDG_RUNTIME_DIR:-/yok}/snare.sock" ] && [ -x "$KOMUT/snare" ] && { ACIKTI=1; "$KOMUT/snare" kapat || true; sleep .3; }
mkdir -p "$KOMUT" "$VERI/applications" "$VERI/icons/hicolor/scalable/apps" "$AYAR/systemd/user"
install -m755 "$IKILI" "$KOMUT/snare"
install -m644 simge/snare.svg "$VERI/icons/hicolor/scalable/apps/snare.svg"
# KWin, ekran görüntüsünü ve pencere listesini yalnız burada izin isteyen programa verir.
cat > "$VERI/applications/$KIMLIK.desktop" <<D
[Desktop Entry]
Type=Application
Name=Snare
GenericName=Ekran görüntüsü
Comment=Ekranı seç, üstüne çiz, kopyala ya da videoya kaydet
Exec=$KOMUT/snare ac
Icon=snare
Terminal=false
Categories=Utility;Qt;KDE;
Keywords=ekran;görüntü;kayıt;video;screenshot;snip;
StartupNotify=false
OnlyShowIn=KDE;
X-KDE-DBUS-Restricted-Interfaces=org.kde.KWin.ScreenShot2
X-KDE-Wayland-Interfaces=org_kde_plasma_window_management,zkde_screencast_unstable_v1
D
cat > "$AYAR/systemd/user/snare.service" <<D
[Unit]
Description=Snare
PartOf=graphical-session.target
After=graphical-session.target

[Service]
ExecStart=$KOMUT/snare
Restart=on-failure
RestartSec=1
Slice=session.slice

[Install]
WantedBy=graphical-session.target
D
kbuildsycoca6 >/dev/null 2>&1 || true
dbus-send --session --type=signal /KIconLoader org.kde.KIconLoader.iconChanged int32:0 2>/dev/null || true
systemctl --user daemon-reload 2>/dev/null || true
echo "Snare kuruldu."
if [ $OTOMATIK = 1 ]; then systemctl --user enable --quiet snare.service && echo "Oturum açılınca kendiliğinden başlayacak."; fi
if [ $OTOMATIK = 1 ] || [ $ACIKTI = 1 ]; then systemctl --user restart snare.service; fi
if [ $TUS = 1 ]; then "$KOMUT/snare" tus-al && echo "Print ve Meta+Shift+S artık Snare'ı açıyor. Spectacle duruyor, öbür kısayolları değişmedi."; else echo "Print tuşuna bağlamak için: $KOMUT/snare tus-al"; fi
