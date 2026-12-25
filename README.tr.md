# Snare

KDE Plasma 6 için ekran görüntüsü ve ekran kaydı. Donmuş ekranda seç, olduğu yerde çiz, Enter'a bas.

[English](README.md)

- Alan sürükle, bir pencereye tıkla ya da tüm ekran için Enter'a bas. Oklar seçimi kaydırır, Shift+oklar boyutlandırır.
- Ok, kalem, kutu, vurgu, gizleme, numara ve yazı (1-7 tuşları). Gizleme ayrıntıyı gerçekten atar: alan kaydedilmeden önce 16 piksellik karelere indirilir.
- Enter kopyalar, Ctrl+S Resimler'e kaydeder, Ctrl+T seçimdeki yazıyı kopyalar (Tesseract), Ctrl+R yalnız o alanı bilgisayarın sesiyle MP4 olarak kaydeder. Bitirmek için yeniden Print. Kaydedince dosyanın yeri görünür; oradan klasöründe açabilir ya da oynatabilirsin.

## Kurulum

```bash
./kur.sh --otomatik --tus
```

`--otomatik` oturumla başlatır, `--tus` Print ve Meta+Shift+S tuşlarını verir. Spectacle kurulu kalır, öbür kısayolları değişmez; `./kaldir.sh` iki tuşu geri verir.

Wayland üzerinde Plasma 6, derlemek için Rust, kayıt için `ffmpeg`, yazı okumak için `tesseract` ister (Türkçe için `tesseract-data-tur`).

KWin ekranı yalnız masaüstü dosyasında izin isteyen programa verir; bu yüzden kurulu kopyayı çalıştır. Görüntüler sen kaydedene kadar yalnız bellekte durur.

## Testler

`cargo test -p snare-cekirdek` çekirdeği dener. `testler/oturum.sh` programı görünmez bir KWin oturumunda gerçekten kullanır (`PARCA=resim` ya da `PARCA=video`); [Stash](https://github.com/oktayyavuz/stash)'teki `dene` yardımcısını ister.

## Lisans

[GPL-3.0](LICENSE)
