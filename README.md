# WaterReminder 💧

**A water reminder for macOS where a little character walks onto your screen and asks you to drink water — in Tamil.**

Every so often a character walks in along the bottom of your screen, holds out a glass 🥛 and asks
*"Thanni kudichiya?"* (Did you drink water?). Drink and you get a happy comic surprise. Skip and the
character gets sadder (and funnier) every time in a row.

Native Swift, one file, no dependencies, no network, no tracking. Lives in your menu bar as 💧.

<p align="center">
  <img src="docs/characters.gif" alt="The four built-in characters turning through 8 angles: Pragathi, Appa mode, Abdul and the 3D chibi girl" width="720">
  <br><sub>The built-in characters: Pragathi 💛 · Appa mode 👧 · Abdul · 3D chibi girl</sub>
</p>

---

## Features

- **Walk-in reminders** every 15–90 min, with a water-bottle meter showing today's progress (e.g. `750 ml / 2 L`).
- **Drink → random comic gag**: burp, sunflower on the head, whale spout, fish, muscles, glow-up, rocket boots,
  spin dance. Kid characters get hearts, a flying kiss, balloons, butterflies and a "GOOD JOB" star.
- **Daily goal party**: victory spin, fireworks, trophy, a water wave across the screen and a crown 👑.
- **Skip ("Apram") → five levels of sadness**: rain cloud, anime tears, desert with a vulture, ambulance,
  rescued by a camel. Kid characters pout, cry, call Amma, and throw a floor tantrum. Drinking resets it.
- **Polite timing**
  - Waits while you're away (screen locked, Mac asleep, or no keyboard/mouse for 2 min) and gives you
    1 minute after you're back.
  - After 5 unanswered nudges it walks off quietly instead of pinging forever.
  - **Pause** for 1 h, 2 h or until tomorrow, and **Remind only** between set hours (e.g. 9:00–18:00).
  - Holds reminders while a full-screen app, slideshow or video is in front.
- **Characters**: Pragathi 💛 (default), Appa mode 👧, a 3D chibi girl with real walk cycles, Abdul,
  or **upload any picture** — you name it, the background is removed automatically (macOS 14+) and the
  face is found so tears, crowns and flowers land in the right place.

<p align="center">
  <img src="docs/walk.gif" alt="The chibi girl's walk cycle: a happy walk after you drink, and a slow sad walk after you skip" width="360">
  <br><sub>Real walk cycles: happy after you drink, sad after you skip</sub>
</p>

## Requirements

- macOS 12 Monterey or newer (background removal for uploads needs macOS 14 Sonoma or newer)
- Apple's Command Line Tools for the Swift compiler:

```bash
xcode-select --install
```

## Install

```bash
git clone https://github.com/90skidcode/WaterReminder.git
```

```bash
cd WaterReminder && bash install.sh
```

This builds the app into `~/Applications/WaterReminder.app`, starts it, and sets it to open at login.
Look for **💧** in your menu bar and click **💧 → Remind me now** to see it straight away.

Upgrading: pull the latest code and run `bash install.sh` again. Your settings and chosen character are kept.

## Using it

Click **💧** in the menu bar:

| Menu item | What it does |
|---|---|
| Today / progress bar | How much you've drunk today, and how many drinks out of your goal |
| Remind me now | Bring the character out right away |
| I just drank one | Log a drink without waiting for a reminder |
| Undo last drink | Take back the last logged drink |
| Pause for 1 hour / 2 hours / until tomorrow | Stop reminders for a while (menu bar shows `💧 ⏸`) |
| Remind only | Limit reminders to set hours, e.g. 9:00–18:00 |
| Daily goal | 4–20 drinks |
| Each drink | 100–500 ml per drink (goal in litres = drinks × ml) |
| Remind every | 15–90 minutes |
| Character | Pick a character or upload your own picture |
| Reset today | Start today's count from zero |

When the character is on screen: click the glass or **🥛 Kudichitten!** (I drank!) to log a drink,
**😅 Apram** (later) to skip, or click the character to tickle it. Skipping asks again in 10 minutes.

## Add your own character

**Easiest:** 💧 → Character → **Upload a picture…**, choose a photo and give it a name.

**Bundled multi-angle character:** add a folder under `Resources/<name>/` with

- `a000.png … a315.png` — the character from 8 angles (front = 0°, then every 45°), transparent background
- `avatar.json` — face points per angle (normalised, y measured from the top):

```json
{
  "faces": { "0": { "eyes": [[0.38, 0.27], [0.56, 0.27]], "mouth": [0.47, 0.32], "top": [0.47, 0.03] } },
  "clips": { "walk": 16, "sadwalk": 20 },
  "fps": 20,
  "contentFrac": 1
}
```

`clips` is optional: it loads `walk/000.png…` and `sadwalk/000.png…` frame sequences. See
`Resources/chibi/` for a complete example. Then add the folder name to the character menu in
`WaterReminder.swift` (`loadCharacter` and `menuNeedsUpdate`).

## Uninstall

```bash
bash uninstall.sh
```

Removes the app, the login item, uploaded pictures and all settings.

## Privacy

Everything stays on your Mac. WaterReminder makes no network requests. Settings live in
`~/Library/Preferences/com.waterreminder.app.plist` and an uploaded picture in
`~/Library/Application Support/WaterReminder/`.

## Project layout

```
WaterReminder.swift   the whole app (AppKit + Core Animation + Vision)
Resources/       bundled characters (8-angle PNGs + avatar.json, optional walk clips)
install.sh       build with swiftc, install to ~/Applications, add login item
uninstall.sh     remove everything
```

## Credits

- 3D chibi character generated with [Meshy](https://www.meshy.ai) and rendered to 8 angles and walk cycles.
- Sounds are the built-in macOS system sounds.

## License

[MIT](LICENSE)
