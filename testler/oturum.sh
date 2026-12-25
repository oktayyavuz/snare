#!/usr/bin/env bash
# Snare'ı görünmez, yalıtılmış bir KWin oturumunda çalıştırır ve verilen adımları uygular.
# Senin oturumuna, ayarlarına ve ekranına dokunmaz. Açılan programlar gerçekten başlamaz, yalnız kaydedilir.
# Kullanım: oturum.sh <snare> <dene> <çıktı klasörü> <adımlar.sh>
set -euo pipefail
export SNARE="$(realpath "$1")" DENE="$(realpath "$2")" C="$(realpath -m "$3")" ADIM="$(realpath "$4")"
mkdir -p "$C"; G="$(mktemp -d)"; export G; trap 'sleep .5; rm -rf "$G"' EXIT
mkdir -p "$G"/{calisma,config,data/dbus-1/services,cache,state,bin}; chmod 700 "$G/calisma"
for s in org.freedesktop.portal.Desktop org.freedesktop.impl.portal.desktop.kde; do printf '[D-BUS Service]\nName=%s\nExec=/bin/false\n' $s > "$G/data/dbus-1/services/$s.service"; done
A="${XDG_CONFIG_HOME:-$HOME/.config}"
for f in kdeglobals kxkbrc plasma-org.kde.plasma.desktop-appletsrc; do [ -f "$A/$f" ] && cp "$A/$f" "$G/config/"; done
D="${XDG_DATA_HOME:-$HOME/.local/share}"
for f in applications icons vantage; do [ -e "$D/$f" ] && ln -s "$D/$f" "$G/data/$f"; done
# Kopya: içerideki KDE hizmeti gerçek kayda yazmasın.
[ -d "$D/kactivitymanagerd" ] && cp -r "$D/kactivitymanagerd" "$G/data/"
[ -S "$XDG_RUNTIME_DIR/pipewire-0" ] && ln -s "$XDG_RUNTIME_DIR/pipewire-0" "$G/calisma/pipewire-0"
# Başlatma isteklerini yakalar
printf '#!/bin/sh\necho "$@" >> "%s/baslatilan.txt"\n' "$C" > "$G/bin/systemd-run"; chmod +x "$G/bin/systemd-run"; : > "$C/baslatilan.txt"
printf '#!/bin/sh\ncase "$*" in *ShowItems*) echo "$@" >> "%s/baslatilan.txt" ;; *) exec /usr/bin/busctl "$@" ;; esac\n' "$C" > "$G/bin/busctl"; chmod +x "$G/bin/busctl"
# Kayıtlar gerçek Resimler/Videolar klasörüne düşmesin
mkdir -p "$G"/ev/{r,v}; printf 'XDG_PICTURES_DIR="%s/ev/r"\nXDG_VIDEOS_DIR="%s/ev/v"\n' "$G" "$G" > "$G/config/user-dirs.dirs"
cat > "$G/pencere.qml" <<'Q'
import QtQuick
Window { id: p; visible: true; width: 1100; height: 680; title: Qt.application.arguments[Qt.application.arguments.length - 1]; color: "#256d85"; Text { anchors.centerIn: parent; text: p.title; font.pixelSize: 80; color: "white" } }
Q
cat > "$G/ic.sh" <<'B'
kwin_wayland --virtual --no-lockscreen --width "${EN:-1920}" --height "${BOY:-1080}" --socket wayland-deneme >"$C/kwin.log" 2>&1 & KW=$!
for i in $(seq 100); do [ -S "$XDG_RUNTIME_DIR/wayland-deneme" ] && break; sleep .05; done
export WAYLAND_DISPLAY=wayland-deneme; dbus-update-activation-environment WAYLAND_DISPLAY QT_QPA_PLATFORM
tus() { "$DENE" tus "$@"; }; yaz() { "$DENE" yaz "$1"; }; fare() { "$DENE" fare "$@"; }
cek() { spectacle -b -n -f -o "$C/$1.png" >/dev/null 2>&1; for i in $(seq 60); do [ -s "$C/$1.png" ] && break; sleep .05; done; }
pencere() { qml6 "$G/pencere.qml" -- "$1" >/dev/null 2>&1 & }
HATA=0; esit() { if [ "$2" = "$3" ]; then echo "tamam  $1"; else echo "HATA   $1: beklenen '$2', bulunan '$3'"; HATA=1; fi; }
snare() { "$SNARE" "$@"; }; son() { tail -n1 "$C/baslatilan.txt"; }
. "$ADIM"
"$SNARE" kapat || true; kill $(jobs -p) 2>/dev/null || true; exit $HATA
B
export PATH="$G/bin:$PATH" XDG_RUNTIME_DIR="$G/calisma" XDG_CONFIG_HOME="$G/config" XDG_DATA_HOME="$G/data" XDG_CACHE_HOME="$G/cache" XDG_STATE_HOME="$G/state" \
  XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 QT_QPA_PLATFORM=wayland QT_FORCE_STDERR_LOGGING=1 \
  KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 QT_NO_XDG_DESKTOP_PORTAL=1
# IZIN=1: KWin izinleri gerçekteki gibi denetler (kurulu snare ile dene).
[ -n "${IZIN:-}" ] || export KWIN_WAYLAND_NO_PERMISSION_CHECKS=1
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
timeout 58 dbus-run-session -- bash "$G/ic.sh"
