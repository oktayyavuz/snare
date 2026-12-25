# Snare

Screenshots and screen recording for KDE Plasma 6. Select on the frozen screen, draw right there, press Enter.

[Türkçe](README.tr.md)

- Drag an area, click a window, or press Enter for the whole screen. Arrows nudge the selection, Shift+arrows resize it.
- Arrow, pen, box, highlight, hide, number and text (keys 1-7). Hiding throws the detail away: the area is shrunk to 16-pixel blocks before it is saved.
- Enter copies, Ctrl+S saves to Pictures, Ctrl+T copies the text in the selection (Tesseract), Ctrl+R records only that area as an MP4 with system sound. Press Print again to stop. After saving, a card shows where the file went, with buttons to open its folder or play it.

## Install

```bash
./kur.sh --otomatik --tus
```

`--otomatik` starts it with your session, `--tus` gives it Print and Meta+Shift+S. Spectacle stays installed and keeps its other shortcuts; `./kaldir.sh` gives the two keys back.

Needs Plasma 6 on Wayland, Rust to build, `ffmpeg` for recording and `tesseract` for reading text (`tesseract-data-tur` for Turkish). The interface is in Turkish.

KWin hands the screen only to programs whose desktop file asks for it, so run the installed copy. Screenshots stay in memory-backed storage until you save them.

## Tests

`cargo test -p snare-cekirdek` covers the core. `testler/oturum.sh` drives the real program in an invisible KWin session (`PARCA=resim` or `PARCA=video`); it needs the `dene` helper from [Stash](https://github.com/oktayyavuz/stash).

## License

[GPL-3.0](LICENSE)
