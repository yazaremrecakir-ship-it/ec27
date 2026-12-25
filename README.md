# EC 27 SUPER VERSION 1.0
### EC27 Gameplay Studio by Emre Cakir

**Download / İndir:** [EC27_Super_Version_1.0.zip – Releases](https://github.com/yazaremrecakir-ship-it/ec27/releases/latest) (full package: installer + module + Studio + FLMarkt, no Python needed / tam paket: kurucu + modül + Studio + FLMarkt, Python gerekmez)

## This repository / Bu depo

| Path | What |
|---|---|
| `ec27.lua`, `ec27_Profiles.ini` | The finished Sider module (all four engines in one file) and its presets. For a manual install copy both into Sider's `modules` folder and add `lua.module = "ec27.lua"` to `sider.ini`. |
| `installer/` | `INSTALL.bat` + `EC27_Installer.ps1` + `ui/`: the Install / Uninstall window (PowerShell, no Python needed). |
| `studio/` | EC27 Gameplay Studio (Python stdlib only, local web UI). |
| `build/` | Sources of `ec27.lua`: the original referee / realism / world-archive engines in `src/`, the host (`host.lua.in`), translations (`i18n.lua.in`), the archive core and patch, tests. `sh build/build.sh` rebuilds `ec27.lua` and runs the tests (needs Python 3 and `lupa`). |
| `build/make_package.py` | Assembles the distributable folder / zip (installer + module + Studio). Optionally takes a Windows Python runtime and FLMarkt.zip. |
| `realism-score/` | The standalone Realistic Score module (also embedded in `ec27.lua`). |

FLMarkt (career / transfer / season statistics app) is a separate application by Emre Cakir and is not part of this repository; the full package bundles it. The earlier standalone EC27 GamePlay v2.0 module is still in the git history.

`ec27.lua` is also published here for people who only want the module: see *Manual install* at the end.

---

One Sider module for **Football Life 2027 / PES 2021**: gameplay tempo + referee engine + realistic score + automatic Master League archive. Overlay languages: Türkçe · English · Español · Русский.

Tek Sider modülü: oynanış temposu + hakem motoru + gerçekçi skor + otomatik Master Lig arşivi. Overlay dilleri: Türkçe · English · Español · Русский.

## Kurulum (Türkçe) - Python gerekmez

1. **Oyunu kapat.** Zip'i bir klasöre çıkar (zip'in içinden doğrudan çalıştırma).
2. `INSTALL.bat` dosyasına çift tıkla. Kurulum penceresi açılır.
3. **Sider klasörü** otomatik bulunur (içinde `sider.ini` olan klasör, genelde `SiderAddons`). Bulunamazsa "Gözat…" ile seç.
4. Neyin kurulacağını seç: **EC27 Gameplay modu** (zorunlu), **EC27 Gameplay Studio** (kontrol paneli, kendi küçük Python'uyla gelir), **FLMarkt** (kariyer, transfer ve sezon istatistikleri; oyun klasörünün yanına kurulur), masaüstü kısayolları, oyun içi dil. Sonra **INSTALL / KUR**'a bas.
5. Oyunu aç. Overlay'de `NUM1` / `NUM3` ile sayfalar arasında gez. Master Lig'e girince arşiv kendiliğinden başlar.
6. FLMarkt'ı Studio'nun ana sayfasındaki büyük **FLMarkt Open** butonundan (ya da masaüstü kısayolundan) aç. FLMarkt, EC27'nin yazdığı arşiv dosyalarını okur; ayrı bir Lua gerekmez (eski `fl27_world_archive.lua` artık `ec27.lua` içinde).

**Geri almak:** `INSTALL.bat` dosyasını tekrar aç, **Uninstall** de. Kurulumdan önceki hâl geri gelir; kendi dosyaların silinmez (yedekler `EC27_Backup` klasöründe). Studio programı ve kısayollar kaldırılır, Studio ayarların korunur. FLMarkt silinmez, `EC27_Backup` içine taşınır; `content\world-archive` içindeki kariyer verin hiç değişmez.

## Install (English) - no Python needed

1. **Close the game.** Extract the zip to a folder (do not run from inside the zip).
2. Double-click `INSTALL.bat`. The installer window opens.
3. The **Sider folder** is found automatically (the one with `sider.ini`, usually `SiderAddons`). If not, use "Browse...".
4. Choose what to install: **EC27 Gameplay mod** (required), **EC27 Gameplay Studio** (control panel, comes with its own small private Python), **FLMarkt** (career, transfers and season stats; installed next to the game folder), desktop shortcuts, in-game language. Press **INSTALL**.
5. Start the game; in the overlay use `NUM1` / `NUM3` to switch pages. The archive starts by itself in a Master League.
6. Open FLMarkt with the big **FLMarkt Open** button on the Studio home page (or the desktop shortcut). FLMarkt reads the archive files EC27 writes; no separate Lua is needed (the old `fl27_world_archive.lua` now lives inside `ec27.lua`).

**Undo:** open `INSTALL.bat` again and press **Uninstall**. Your files from before are restored; nothing of yours is deleted (backups live in `EC27_Backup`). The Studio program and shortcuts are removed, your Studio settings are kept. FLMarkt is moved into `EC27_Backup` (not deleted); your career data in `content\world-archive` is never touched.
Requires Windows 10/11 (PowerShell and Edge/Chrome are used for the window; both are built in).
Command line (no window): `powershell -ExecutionPolicy Bypass -File EC27_Installer.ps1 -Dir "F:\Game\SiderAddons" -Silent [-Uninstall] [-NoStudio]`

---

## What is inside / İçinde ne var

| Part | What it does |
|---|---|
| **Gameplay** | Tempo, physics and AI presets, every parameter editable in game (numpad overlay) |
| **Referee** | Referee personalities (including the "Bad Ref" mode), re-roll per match |
| **Realistic Score** | Realism engine, runs silently |
| **Archive** | Records every Master League season automatically, one folder per career. Past seasons are sealed and never overwritten |
| **FLMarkt** (`flmarkt\`) | Career, transfers and season statistics app. Reads the Master League archive EC27 writes. Installed next to the game folder |
| **EC27 Gameplay Studio** (`studio\`) | Desktop control panel: presets, parameters, referee, language, archive viewer |

## Compatibility / Uyumluluk

**EN:** EC 27 Super Version is **not compatible with the LiveRoundGoals mod** (`LiveRoundGoals.lua`). Do not use them together: remove or disable LiveRoundGoals before installing.

**TR:** EC 27 Super Version, **LiveRoundGoals modu (`LiveRoundGoals.lua`) ile uyumlu değildir**. İkisini birlikte kullanma: kurmadan önce LiveRoundGoals'ı kaldır ya da devre dışı bırak.

## Requirements / Gereksinimler

- Football Life 2027 (PES 2021 based) with **Sider 7.4.1** and `luajit.ext.enabled = 1` in `sider.ini` (the installer sets it).
- The Archive reads the game's memory, **read only**. It supports the CPY and Steam executables and the stock FL27 leagues/cups. If it meets a world it does not recognise it writes nothing and says so in the overlay and in `sider.log`. It never changes your Master League save.
- Windows 10/11. No Python needed: the installer uses the built-in PowerShell, and the Studio brings its own private Python.

## Install / Kurulum

1. **Close the game.**
2. Double-click `INSTALL.bat`. Pick the Sider folder (the one that contains `sider.ini`).
3. Start the game. Open the overlay with Sider's overlay key. `NUM1` / `NUM3` switch pages: GAMEPLAY · REFEREE · SYSTEM · ARCHIVE.

What the installer does: backs up `sider.ini` and any old files to `EC27_Backup\<date>\`, writes `modules\ec27.lua`, keeps your own `ec27_Profiles.ini`, adds one line to `sider.ini`, and switches off the old separate `fl27_referee`, `realism-score` and `fl27_world_archive` lines (they are inside EC27 now). Nothing is deleted.

**Uninstall:** `INSTALL.bat` -> Uninstall. The oldest backup is restored.

## Key map / Tuşlar (numpad)

`NUM1/NUM3` page · `NUM7/NUM9` preset · `NUM8/NUM2` select · `NUM4/NUM6` value · `ENTER` apply and save · `NUM0` reload ini · `NUM*` realism on/off · `NUM/` language · `NUM.` charset
Referee page: `NUM5` mode · `NUM+` re-roll · `NUM-` mode default
Archive page: `NUM8` scan now · `NUM5` auto-save on/off

## Master League archive / Master Lig arşivi

- Starts when you enter a Master League. No key presses needed.
- Each career gets its own folder: `content\world-archive\careers\c1\`, `c2\` … and `index.json` lists them all. The Studio's Archive page shows them.
- Recording starts from the day you install; the game does not hand over seasons from before that.
- A finished season is sealed when the next one begins: loading an older save never overwrites it.
- Switch it off with `engine_archive=0` in `modules\ec27_Settings.ini`.

## Troubleshooting / Sorun giderme

`sider.log` shows `[EC27 Super Version 1.0] ready | tempo=… | referee=… | realism=… | archive=…`. Each engine has a switch in `ec27_Settings.ini` (`engine_tempo`, `engine_referee`, `engine_realism`, `engine_archive`, 1 = on, 0 = off). Archive lines in the log start with `[EC27 archive]`.

## Credits / Emeği geçenler

- **Emre Çakır**, owner of the project: the idea, the design direction, the football knowledge, and every in-game test. Nothing here would exist without it.
- **Claude (Anthropic)**, development partner: wrote and tested most of the code together with Emre.
- **Several other AI assistants** helped along the way with code, ideas and review. This is stated openly on purpose.
- **Sider** by juce is the platform every module here runs on.

The module's sources are in `build/` (see below). MIT licence for Emre's own code.

### Veriler nerede? (Türkçe)
Arşiv klasörü: `<oyun>\SiderAddons\content\world-archive`. Bu klasörü **EC27 modu oyunda kendisi oluşturur**; Master Lig'e girince kariyer verisini oraya yazar. FLMarkt kariyer bilgilerini hep bu klasörden okur. Senin bir şey seçmen ya da kopyalaman gerekmez; kurucu FLMarkt'ın ayarını (`config.json`) bu klasöre göre kendisi yapar. Yeni bir Master Lig başlatırsan EC27 onu yeni kariyer olarak otomatik tanır, eski kariyerler `careers` klasöründe saklanır. FLMarkt bir gün elle dosya isterse (Dosya aç): o klasördeki `matches_SEZON.json` ve `season_SEZON.json` dosyalarını seç (örn. `matches_2027_28.json`). Studio'daki **Arşiv** sayfasında klasörün yolu ve **Klasörü aç** düğmesi var.

### Where is the data? (English)
Archive folder: `<game>\SiderAddons\content\world-archive`. The **EC27 mod creates this folder by itself in game** and writes your career data there once you enter a Master League. FLMarkt always reads the career data from this folder. You do not have to pick or copy anything; the installer points FLMarkt's `config.json` at this folder. If you start a new Master League, EC27 recognises it as a new career automatically and keeps older careers in `careers`. If FLMarkt ever asks for a file (Open file): pick `matches_SEASON.json` and `season_SEASON.json` from that folder (e.g. `matches_2027_28.json`). The **Archive** page of the Studio shows the folder path and has an **Open folder** button.

## Manual install (module only) / Elle kurulum

1. Copy `ec27.lua` and `ec27_Profiles.ini` into the `modules` folder inside the Sider folder (the folder with `sider.ini`).
2. In `sider.ini` make sure `luajit.ext.enabled = 1` and add `lua.module = "ec27.lua"`. If you used `fl27_referee.lua`, `realism-score.lua` or `fl27_world_archive.lua` before, remove (or comment out) those lines: all of them are inside `ec27.lua` now.

## License

MIT - see [LICENSE](LICENSE). Free for everyone to use.
