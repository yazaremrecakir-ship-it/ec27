# Realistic Score (realism-score.lua) — by EmreCakir

A Sider Lua module for **PES 2021 / Football Life 2027** that makes match scores more realistic.
Version **1.2**.

> PES'te 4 gol duvarı kırıldı! / The 4-goal wall in PES is broken!

**TR:** Artık bir maçta 8-0, 7-1, 6-3 gibi farklı skorlar görebilirsin. Bu mod tam olarak bunun için var.

**EN:** You can now see scorelines like 8-0, 7-1 or 6-3 in a single match. That is exactly what this mod is for.

## Install
1. Copy `realism-score.lua` to `SiderAddons\modules\`.
2. In `sider.ini` make sure you have:
   ```
   luajit.ext.enabled = 1
   lua.enabled = 1
   lua.module = "realism-score.lua"
   ```
3. Start the game through your usual Sider launcher.

## Notes
- The module only patches the game while it is running; it does not modify game files.
- It is also embedded (unchanged) inside the **EC27 Gameplay Suite**, where you switch it on/off from the settings. Do not load both at the same time.
- Tested on Football Life 2027 with Sider 7.4.1.

## Credits
Credit: **E.Cakir** (EmreCakir / FLMarkt)

## Note
**TR:** Ücretsizdir, herkes kullanabilir. PES Topluluğuna selamlar. Biz hâlâ PES'çiyiz, Konami'ye rağmen :))

**EN:** Free for everyone to use. Greetings to the PES community. We are still PES fans, despite Konami :))

## License
MIT - see [LICENSE](../LICENSE).
