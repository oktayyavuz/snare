#!/usr/bin/env bash
# Snare'ı kaldırır, Print ve Meta+Shift+S tuşlarını Spectacle'a geri verir. Kaydettiğin görüntülere dokunmaz.
set -euo pipefail
KIMLIK=io.github.oktayyavuz.snare
VERI="${XDG_DATA_HOME:-$HOME/.local/share}"; AYAR="${XDG_CONFIG_HOME:-$HOME/.config}"; KOMUT="$HOME/.local/bin"
systemctl --user disable --now --quiet snare.service 2>/dev/null || true
if [ -x "$KOMUT/snare" ]; then "$KOMUT/snare" kapat || true; "$KOMUT/snare" tus-birak || echo "Tuşlar geri verilemedi; Sistem Ayarları > Kısayollar'dan seçebilirsin." >&2; fi
rm -f "$KOMUT/snare" "$VERI/applications/$KIMLIK.desktop" "$VERI/icons/hicolor/scalable/apps/snare.svg" "$AYAR/systemd/user/snare.service"
systemctl --user daemon-reload 2>/dev/null || true
rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/snare"
kbuildsycoca6 >/dev/null 2>&1 || true
echo "Snare kaldırıldı."
