# oturum.sh içinde çalışır. PARCA=resim ya da PARCA=video; ikisi yan yana koşabilir.
pano() { "$DENE" oku image/png > "$C/$1.png" 2>/dev/null; magick identify -format '%wx%h' "$C/$1.png" 2>/dev/null; }
renk() { magick "$C/$1.png" -format "%[hex:p{$2}]" info: 2>/dev/null | cut -c1-6; }
sec() { fare 500 300 :40 bas :40 700 400 :40 1200 760 :40 birak :200; }
pencere "Merhaba Snare"; sleep .8
"$SNARE" >"$C/snare.log" 2>&1 & sleep 1.2
if [ "${PARCA:-resim}" = resim ]; then
  snare ac; sleep .8; sec; tus enter; sleep .7
  esit "açılır, sürükleyip Enter kopyalar" 700x460 "$(pano secim)"
  esit "görüntü doğru yerden" 256D85 "$(renk secim 5,5)"
  snare ac; sleep .7; fare 700 500 :60 sol :200; tus enter; sleep .7
  esit "tıklayınca pencereyi seçer" 1100x "$(pano pencere | sed 's/x.*/x/')"
  snare ac; sleep .7; tus enter :150 enter; sleep .8
  esit "Enter tüm ekranı seçer" 1920x1080 "$(pano tam)"
  snare ac; sleep .7; sec; tus 3; fare 560 340 bas :40 740 460 :40 birak :100; tus 5; fare 600 480 bas :40 1150 620 :40 birak :100
  tus 1; fare 1100 700 bas :40 900 690 :40 birak :100; tus 2; fare 560 700 bas :30 600 680 :30 640 720 :30 birak :80; tus 4; fare 820 330 bas :40 1100 380 :40 birak :100
  tus 6; fare 800 420 sol :80 860 420 sol :80; tus 7; fare 1000 420 :40 sol :150; yaz "Bak"; tus enter :200; cek cizili
  tus ctrl+s; sleep .9; cp "$G"/ev/r/*/*.png "$C/kayit.png"; esit "Enter yazıyı bitirir, Ctrl+S kaydeder" 1 "$(find "$G/ev/r" -name '*.png' | wc -l)"
  esit "kutu resme işlenir" FF4D3D "$(renk kayit 60,100)"
  esit "gizlenen yazı okunmaz" "" "$(magick "$C/kayit.png" -crop 540x130+105+185 +repage "$C/g.png"; tesseract "$C/g.png" - 2>/dev/null | grep -o Snare)"
  cek kart; snare ac; sleep .9; tus enter :150 enter; sleep .9; pano kartsiz >/dev/null
  esit "kayıt kartı çıkar, sonraki görüntüye girmez" "evet 000000" "$([ "$(renk kart 960,900)" != 000000 ] && echo evet) $(renk kartsiz 960,900)"
  snare ac; sleep .7; sec; tus 3; fare 560 340 bas :40 740 460 :40 birak :100; tus ctrl+z :80 enter; sleep .7; pano geri >/dev/null
  esit "geri alınan işaret çıkmaz" 256D85 "$(renk geri 60,100)"
  snare ac; sleep .7; sec; tus sag asagi shift+sag ctrl+shift+sag enter; sleep .7
  esit "oklarla ince ayar" 711x460 "$(pano ok)"
  snare ac; sleep .7; fare 450 400 bas :40 900 500 :40 1500 700 :40 birak :200; tus ctrl+t; sleep 1.6
  esit "yazıyı okur" "Merhaba Snare" "$("$DENE" oku 'text/plain;charset=utf-8' 2>/dev/null)"
  snare ac; sleep .7; sec; tus esc :100 esc :200; snare ac; sleep .7; snare ac; sleep .4; cek kapali
  esit "Esc ve ikinci çağrı kapatır" 000000 "$(renk kapali 20,20)"
  esit "geçici dosya kalmaz" 0 "$(find "$XDG_RUNTIME_DIR/snare" -type f | wc -l)"
else
  snare ac; sleep .8; sec; tus ctrl+r; sleep 1.5; cek kayitta; fare 800 500 :200 900 600 :1800; snare ac; sleep 2; cek kayit-sonu; sleep .5
  V="$(find "$G/ev/v" -name '*.mp4' | head -1)"; cp "$V" "$C/kayit.mp4" 2>/dev/null
  fare 1199 932 :80 sol :400; esit "Klasörde aç dosyayı gösterir" 1 "$(grep -c "ShowItems ass 1 file://.*Ekran%20kayd%C4%B1.*mp4" "$C/baslatilan.txt")"
  cek kart-kapandi; esit "tıklayınca kart kapanır" 000000 "$(renk kart-kapandi 960,900)"
  esit "alan videosu" "h264,700,460" "$(ffprobe -v error -select_streams v -show_entries stream=codec_name,width,height -of csv=p=0 "$V" 2>/dev/null)"
  esit "süre makul" evet "$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$V" 2>/dev/null | awk '{print ($1>1 && $1<8) ? "evet" : $1}')"
  ffmpeg -y -v error -i "$V" -frames:v 1 "$C/kare.png"; esit "çerçeve videoya girmez" evet "$([ "$(renk kare 1,200)" != FF4D3D ] && echo evet)"
  snare ac; sleep .8; cek yeniden; esit "kayıttan sonra yeniden açılır" evet "$([ "$(renk yeniden 20,20)" != "" ] && echo evet)"; tus esc
  snare ac; sleep .8; sec; tus ctrl+r; sleep 1.5; snare ac; sleep 2.5; fare 1308 932 :80 sol :400
  esit "Oynat videoyu açar" 1 "$(grep -c 'xdg-open .*mp4' "$C/baslatilan.txt")"
fi
esit "arayüzde hata yok" "" "$(grep -E 'TypeError|ReferenceError|Error:|is not (defined|a function|a type)' "$C/snare.log" | head -3)"
