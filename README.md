# HA-Hub Frosted

A Home Assistant widget for the KDE Plasma 6 panel, with frosted Control Centre and Tiles styles.

![KDE Plasma 6](https://img.shields.io/badge/KDE_Plasma-6.0+-blue?logo=kde)
![License](https://img.shields.io/badge/License-GPL--3.0--or--later-green)
![Version](https://img.shields.io/badge/Version-1.1.0--frosted.1-orange)

This is a permanent, independently maintained fork of [HA-Hub](https://github.com/Uni-Dev-Hub/HA-hub)
by Oleksandr Afanasiev. It has been modified by darkcnight since October 2026 and is distributed under the
same GPL-3.0-or-later licence. Changes are not sent back to the original project, and problems with this
fork belong in [this repository's issues](https://github.com/darkcnight/ha-hub/issues), not upstream.

<p align="center">
  <img width="360" alt="Tiles style: light tiles, a fan with speed buttons, the aircon pill and action tiles" src="docs/screenshots/tiles.png" />
  <img width="360" alt="Control Centre style: tall light pills, the fan and aircon tiles and round action buttons" src="docs/screenshots/control-centre.png" />
</p>
<p align="center"><sub>Tiles (left) and Control Centre (right), with made-up devices.
Regenerate them with <code>tools/screenshots/make.sh</code>.</sub></p>

---

## What it does

The widget sits on your panel and opens a popup with your favourite Home Assistant devices. It talks to
Home Assistant directly over the WebSocket API, so states update live and taps go straight through.

### Frosted styles

Pick a style in **widget settings → Dashboard → Style**:

- **Tiles**: a Home-app style grid. Lights three to a row, then fans and aircons as full-width tiles, then
  toggles and actions two to a row, in your favourites order.
- **Control Centre**: tall light pills whose fill shows the brightness, plus round buttons for toggles and
  scripts.
- **Native**: the original HA-Hub list, unchanged.

The glass look needs a Plasma style with translucent popups and KWin blur turned on. With an opaque
theme everything still works, it just doesn't look frosted.

### Appearance

**Widget settings → Dashboard → Appearance** changes how the Tiles and Control Centre styles are drawn:

- **Default**: the frosted glass look described above.
- **Retro desktop**: a pastel old-desktop look. The popup becomes a window with a gradient title bar;
  tiles and buttons are cream keys with dark outlines and hard shadows that sink when pressed; "on" is
  pink; the aircon temperature is a green LCD read-out. It does not need a translucent Plasma style.

The Native style has no appearances. All copies of the widget on one desktop share the appearance.

### Controls

| Device | Tap | Drag or scroll | Right-click or hold |
| --- | --- | --- | --- |
| Light | Toggle | Set the brightness (5% per scroll notch, scrolling to 0% turns it off) | Detail page |
| Fan | Toggle (top row) | Buttons for each fixed speed, worked out from the fan itself | Detail page |
| Aircon | Off, or on in Cool | Drag the wide pill or scroll on it to set the temperature, sent once when you stop | Detail page |
| Toggle, script, scene, button | Toggle or run it | | Detail page |

Light detail pages have a large brightness pill, colour swatches with a colour wheel, white steps across
the bulb's own range, and an effects list. Fans whose light is a separate favourite get a bulb button on
the fan tile instead of a tile of their own.

### Also in this fork

- A greeting header, set with **Dashboard → Greet as** (any Home Assistant person).
- A panel icon: a house whose window glows amber while any favourite light is on, and dims when Home
  Assistant can't be reached.
- A resizable popup. Drag its edge, and Plasma remembers the size.
- A sturdier connection: a ping every 30 seconds and a check after the PC wakes from sleep catch a dead
  connection quickly. Retries back off from 3 to 60 seconds, and your tiles stay on screen, dimmed, while
  it reconnects.
- Camera images only load for cameras, using the camera's own token, instead of sending your account
  token in the URL on every detail page.

### Doorbell camera

Off until you set it up in **widget settings → Doorbell**. Nothing is hard-coded: you choose the camera,
the sensors and the stream.

- **A door camera button** joins the round buttons (the row then holds five) and opens a live page inside
  the widget, with Back like any detail page. The button turns white while someone is at the door. Frosted
  styles only; Native stays as upstream.
- The button, the page and the pop-up follow the **Appearance** setting: in Retro desktop the button is a
  key like the others (pink while someone is at the door) and the pop-up is a retro window.
- **A pop-up on the desktop** when the person sensor or the doorbell button turns on: "Someone is at the
  door" with the live picture, in a screen corner you choose. It stays while they are there and closes a
  set number of seconds after the sensors clear. Close it and it stays away for the rest of that visit. It
  never takes keyboard focus, has no task-bar entry, and is not shown while a fullscreen window is active.
- **Privacy**: while your privacy entity is on, no picture or stream is fetched or shown anywhere, and the
  pop-up closes.
- **Sound** is off by default. One switch (also the speaker button on the pop-up) covers a short chime when
  the pop-up opens and the stream's own audio.

Where the picture comes from:

| Setting | What you get | Delay |
| --- | --- | --- |
| Direct stream address (`rtsp://…` or anything FFmpeg opens) | Full video, sound if the stream has it | About 1 second in the player, plus the source's own |
| Home Assistant, fast snapshots (default) | The camera's still picture, refetched as fast as it arrives (about 5 a second from a Frigate camera), no sound | Usually under a second |
| Home Assistant, live stream (HLS) | Full video with sound | Roughly 7 to 18 seconds: Home Assistant's 6-second segments |

Snapshots are shown at once in every mode and video takes over when its first frame arrives. If a direct
address cannot be opened within 10 seconds, the picture comes through Home Assistant instead, and the page
says so. A stream that drops is retried twice, then left on snapshots until you open it again. The video
player is only created while the page or pop-up is on screen.

It needs Qt Multimedia with the FFmpeg backend for video (snapshots work without it), `layer-shell-qt` for
the pop-up and Plasma's task manager module for the fullscreen check. A direct stream address is stored
unencrypted in your Plasma config, and FFmpeg writes the address it opens to the session log, so prefer an
address without a password in it (for example a restream on your own network).

### From the original HA-Hub

- Local network discovery of Home Assistant servers.
- Detail pages for lights, climate, plugs with energy charts, locks, alarm panels, cameras, sirens,
  covers, vacuums, lawn mowers, media players, valves, water heaters, people and sensors.
- Kirigami and Plasma Components, so it follows your colour scheme and fonts.

---

## Installation

There are no packaged releases yet. Install from the source:

```bash
git clone https://github.com/darkcnight/ha-hub.git
cd ha-hub
kpackagetool6 -t Plasma/Applet -i .
```

To update later, from the same folder:

```bash
git pull
kpackagetool6 -t Plasma/Applet -u .
systemctl --user restart plasma-plasmashell.service
```

The restart reloads the panel, which blinks once. None of this needs root.

If you already have the original HA-Hub installed, this fork replaces it: both use the widget ID
`org.kde.plasma.hahub`, so your settings and favourites carry over.

## Setup

1. Add **HA-Hub** to your panel.
2. In the setup wizard, pick your discovered Home Assistant server, or enter its address (for example
   `homeassistant.local` or `192.168.1.100`) and port (default `8123`).
3. Create a **long-lived access token** in Home Assistant (your profile → Security) and paste it in.
4. Choose your devices under **Favourite Devices**, and a style under **Dashboard → Style**.

The token is stored unencrypted in your Plasma config, like the original widget. Give the widget its
own token so you can revoke it on its own.

---

## Development

- `tests/run.sh` runs the JavaScript tests with Node and the Qt Quick tests. It needs Qt 6's
  `qmltestrunner` at `/usr/lib/qt6/bin/`; the one on most PATHs is Qt 5 and can't load these files.
- The frosted code lives in `contents/ui/frosted/`. Files there must not import
  `org.kde.plasma.plasmoid` or call `i18n` directly, or they won't load in the tests.
- The doorbell code lives in `contents/ui/doorbell/`, under the same two rules. `VideoLayer.qml`, `Chime.qml`,
  `DoorbellPopup.qml` and `FullscreenWatcher.qml` each need an optional module, so they are only ever loaded
  through a `Loader`.
- With the **Native** style the widget should look exactly like the original HA-Hub.
- Colours, corner radii, borders, shadows and fonts of the frosted styles come from one place,
  `contents/ui/theme/Skin.qml`. With the **Default** appearance it must return what the components used
  before it existed; `tools/screenshots/appearance.qml` renders any view in either appearance without
  opening a window, so a before/after picture can be compared pixel by pixel.
- Upstream changes are merged by hand, feature by feature, from `Uni-Dev-Hub/HA-hub`
  (`test-plazmoid` branch). The last merge was 1.1.0-beta1, from which only the reconnect fixes and the
  popup sizing were taken.

## Credits and licence

- Original widget: [HA-Hub](https://github.com/Uni-Dev-Hub/HA-hub) by Oleksandr Afanasiev, with
  contributions from ThePierlux.
- Frosted fork: darkcnight.
- Fonts used by the Retro desktop appearance, in `contents/fonts/`, each under the
  [SIL Open Font License 1.1](https://openfontlicense.org) (licence texts alongside):
  Archivo (The Archivo Project Authors), Silkscreen (The Silkscreen Project Authors) and
  VT323 (The VT323 Project Authors).

Licensed under the [GNU General Public License v3.0 or later](LICENSE).
