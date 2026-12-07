# HL Zero

Half-Life on Xash3D FWGS, on the Cardputer Zero panel.

HL Zero is the Xash3D FWGS engine with our patches, a no-Fn keyboard
layout, mouse look, a PlayStation controller and SDL2 audio. It draws
with the 16-bit software renderer into `/dev/fb_lcd` at 320x170, reads
the device keyboard, mice and gamepads, and plays through PipeWire.

The app ships **no game data**. Put your own Half-Life `valve/` folder
in `~/Games/Half-Life/valve` (or `~/.local/share/gh0st/hl/valve`). The
launcher copies the aarch64 game libraries, the keyboard config and the
menu font into that folder on the first start.

The menu is built for the 320x170 panel: the 40 unit font draws about
9 px tall, the list has room for one-line descriptions, and a missing
`gfx/fonts` is filled with Inter, so mainui does not fall back to its
16x16 bitmap.

## Install

Grab the `.deb` from the latest release:

```sh
sudo apt install ./hl-zero_1.0.6_arm64.deb
```

Then copy your Half-Life data:

```sh
mkdir -p ~/Games/Half-Life
cp -r /path/to/steamapps/common/Half-Life/valve ~/Games/Half-Life/
```

Start `HL Zero` from the home screen. On the first start, allow
**Direct keyboard** with **Always** so the engine can read the keyboard
and mice.

You can also install from the source tree:

```sh
packaging/halflife/install.sh
```

## Store

The app is submitted to the CardputerZero AppStore with `czdev`:

```sh
czdev publish --deb build/hl-zero_1.0.6_arm64.deb
```

That opens a PR against `CardputerZero/packages`. The first release
waits for an M5 maintainer; later versions merge after CI validation.
The store listing is in `app-builder.json`.

## Controls

Fn is not needed.

| Key | Action |
|---|---|
| W, A, S, D | Move |
| I, K | Look up, down |
| J, L | Turn left, right |
| Space | Jump |
| Enter or mouse 1 | Fire |
| Mouse 2 | Alternate fire |
| Shift or C | Crouch |
| E | Use |
| R | Reload |
| F | Flashlight |
| Q | Last weapon |
| 1 to 5 | Weapons |
| G | Scoreboard |
| Esc | Game menu |
| Mouse | Look |

A and D strafe. Turn with J and L, or the Fn layer's arrow keys.
Tab is the shell's lock when held, so the scoreboard is on G.

The layout is copied to `valve/hlzero.cfg` once. Edit it or delete it
to get the default back.

## Controllers

The engine reads a gamepad on `/dev/input` itself, as it reads the
keyboard and mouse. Plug one into the USB-A port, or pair it in
Settings > Bluetooth, before or after the game starts: the engine
rescans `/dev/input` every two seconds. A DualShock 4 or DualSense works
over USB and Bluetooth, and so does a DualShock 3. Any pad that Linux
exposes with the standard gamepad buttons should work.

The left stick moves and strafes. The right stick looks. The rest is in
`valve/hlzero.cfg`:

| Button | Action |
|---|---|
| Cross | Jump |
| Circle | Use |
| Square | Reload |
| Triangle | Flashlight |
| L1 | Crouch |
| R1, R2 | Fire |
| L2 | Alternate fire |
| Left stick click | Walk |
| Right stick click | Last weapon |
| D-pad left, right | Previous, next weapon |
| D-pad down | Last weapon |
| D-pad up | Scoreboard |
| Start | Game menu |
| Select or Share | Pause |

L2 and R2 are analog on a DualShock or DualSense: the trigger fires at
half travel. `joy_yaw`, `joy_pitch` and the deadzones in `hlzero.cfg`
tune the sticks. Delete the file and the launcher puts the default back.

## Build

Needs Docker.

```sh
packaging/halflife/build.sh
packaging/halflife/make-deb.sh out build 1.0.6
```

The build clones Xash3D FWGS and hlsdk-portable at pinned commits,
applies `packaging/halflife/patches/0001-gh0st-port.patch`, and builds
both for aarch64 in `debian:trixie`.

The patch:

- uses `sizeof(struct input_event)` instead of 16 bytes, so aarch64
  keys and mouse moves are read right;
- calls `GH0ST_FBIO_PRESENT` so the panel driver paces frames;
- adds a sound-only SDL2 backend with a callback thread;
- adds the fbdev stubs the upstream build was missing;
- rescans `/dev/input` every 2 seconds, so a USB or Bluetooth mouse or
  gamepad plugged in after the game starts is picked up;
- reads gamepads through evdev: the sticks and triggers feed the engine's
  own joystick code, the buttons and d-pad its gamepad keys;
- stops the software renderer's decal pass crashing when a decal's centre
  lies past the surface, or above it by more than its height;
- kills the engine on SIGTERM, so closing a game does not hang a
  shell restart.

CI builds the `.deb` on `ubuntu-24.04-arm` and attaches it to a tag
release. See `.github/workflows/release.yml`.

## USB and Bluetooth

Use the USB-A port, or a simple hub on it. A USB-C dock with its own
nested hub can fail with `clear tt ... error -71`; that is the USB
host and the dock, not the engine. Bluetooth HID works too: pair the
mouse, keyboard or gamepad in Settings > Bluetooth.

The engine rescans `/dev/input` every 2 seconds, so hotplug works.

`packaging/halflife/patches/gamepad-only.patch` and
`soft-decals-only.patch` are those two fixes alone, for a tree that
already has the port. The build uses the full `0001` patch.

## Game data

The Uplink demo data works for the Uplink campaign (`New Game`). Its
Hazard Course is cut down: the training course needs the full-game
weapon models (`v_357`, `v_gauss`, `v_rpg`, `v_crossbow`, `v_egon`,
`v_satchel`, `v_hgun`), which the demo does not ship. The loading
plaque then stays while the server runs. Use a full Half-Life `valve/`
folder for the Hazard Course.

The engine is GPLv3. Game data is Valve's and is not included.

## License

GPL-3.0-or-later. Xash3D FWGS and hlsdk-portable are GPLv3; their
source is at github.com/FWGS. The exact patches and build scripts are
in this repository.
