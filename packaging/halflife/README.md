# HL Zero

Half-Life on Xash3D FWGS, on the panel.

The engine draws with its 16-bit software renderer into `/dev/fb_lcd`.
It reads the device's keyboard and mice directly, through the Direct
keyboard grant, and plays through SDL2 audio on PipeWire. No SDL video,
no GPU.

## Status

- Runs on the device at 320x170, 21 to 40 fps depending on the map.
- The panel refresh is 50.6 Hz, so 50 fps is the ceiling.
- Sound is SDL2 audio, so the callback thread keeps it smooth when the
  frame rate drops.
- Mouse look works. The shell asks for Direct keyboard on the first
  start; choose Always.
- Tested with the free Half-Life: Uplink demo and hlsdk-portable.

## Build

Needs Docker. On an Intel Mac the arm64 container runs under QEMU.

```sh
packaging/halflife/build.sh
```

The script clones Xash3D FWGS and hlsdk-portable at pinned commits,
applies `patches/0001-gh0st-port.patch`, and builds both in
`debian:trixie` for aarch64. Output is `packaging/halflife/out`.

The patch does these things:

- Uses `sizeof(struct input_event)` instead of the hardcoded 16 bytes.
  On aarch64 an event is 24 bytes, so every key and mouse move was
  misread before.
- Calls `GH0ST_FBIO_PRESENT` after a frame, so the panel driver sends it
  and the game is paced to the refresh.
- Adds a sound-only SDL2 build. Video stays on fbdev, input on evdev,
  audio goes through SDL2's callback and PipeWire.
- Adds the `Platform_GetDisplayOrientation` and `VID_Info_f` stubs the
  fbdev build was missing.
- Fixes the uninitialised `tty_fd` and the open failure path.
- Reads gamepads through evdev: the sticks and triggers feed the engine's
  own joystick code, the buttons and d-pad its gamepad keys. A pad plugged
  in after the start is picked up by the same two-second rescan.
- Stops the software renderer's decal pass crashing when a decal's centre
  lies past the surface, or above it by more than its height.

`patches/gamepad-only.patch` and `patches/soft-decals-only.patch` are
those two fixes alone, for a tree that already has the port.

The Gh0st OS shell needs the `mouse_allowed` change: a stock app with
Direct keyboard may say `mouse 1`, and the shell then stops reading mice
and drawing its cursor while the app is in front.

## Install

Run on the device as the user:

```sh
packaging/halflife/install.sh
```

It installs:

- `/usr/lib/hl-zero`: the engine, its libraries, the ARM game
  libraries in `gamelibs/`, and `hlzero.cfg`.
- `/usr/bin/hl-zero`: the launcher.
- `/usr/share/APPLaunch/applications/halflife.desktop`: the home tile.
- `/usr/share/APPLaunch/share/images/hlzero.png`: the icon.

The launcher copies `hlzero.cfg` to `valve/hlzero.cfg` on the first
start. It runs the engine as a child and kills it on SIGTERM, because
SDL audio can block the engine's own shutdown.

The app needs `libsdl2-2.0-0` at runtime. The image has it.

## Game data

The app ships no game data. Put a Half-Life `valve/` folder in one of:

- `~/Games/Half-Life/valve`
- `~/.local/share/gh0st/hl/valve`

A Steam Half-Life install works: copy `steamapps/common/Half-Life/valve`.
The launcher copies the aarch64 `hl_arm64.so` and `client_arm64.so` next
to the game files if they are missing.

For a free test, the Half-Life: Uplink demo data works. It is Valve's
free demo, not part of this repository. Xash3D FWGS and hlsdk-portable
are GPLv3; their source is at github.com/FWGS.

The Uplink demo is cut down. Its Hazard Course maps are there, but the
full-game weapon models are not. At the first level change the client
waits on `v_357`, `v_gauss`, `v_rpg`, `v_crossbow`, `v_egon`,
`v_satchel` and `v_hgun`, so the loading plaque stays while the server
runs. Use a full Half-Life `valve/` folder for the Hazard Course. The
Uplink campaign (`New Game`) uses only demo assets and works.

Counter-Strike 1.6 needs a `cstrike/` folder and its own client and
server libraries. That is a separate build, not included here.

## Controls

Fn is not needed. The layout is in `valve/hlzero.cfg`, copied there on
the first start. Delete that file and the launcher puts the default
back.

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

A and D strafe, they do not turn. Turn with J and L. The Fn layer's
arrow keys are bound to look and turn too, if you prefer the old way.
To make A and D turn, swap `+moveleft`/`+moveright` for `+left`/`+right`
in `hlzero.cfg`.

Tab is not the scoreboard: the shell locks the device when Tab is held
3 s.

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
tune the sticks.

The shell keeps its own keys: Fn+K pauses the app and opens the
switcher, and Esc held 3 s closes it. The game asks the shell to keep
the screen on, so a cutscene does not pause it.

The mouse is the game's: the shell sends no cursor and reads no mice
while the game is in front. When the game is paused, the switcher gets
the mouse back.

## First start

The `.desktop` file asks for Direct keyboard:

```ini
X-Gh0st-Permissions=keyboard
```

The shell shows a question on the first start. Choose Always. Without
it the app does not start, because the game needs the device's keyboard
and mice.

The grant makes the app as trusted for input as an app outside the
sandbox. It can read every key typed while it runs. That is what a game
needs; it is not a default.

## USB and Bluetooth

The engine reads every `/dev/input` event node and rescans `/dev/input`
every 2 seconds. A mouse or keyboard plugged in while it runs is picked
up within a couple of seconds.

Use the USB-A port on the device, or a simple hub on it. A USB-C dock
with its own nested hub can fail: the kernel logs
`clear tt ... error -71` and the devices disconnect. That is the USB
host and the dock, not the game. A Logitech G203 and a keyboard behind
such a dock were seen doing this.

Bluetooth HID works too. Pair the mouse or keyboard in Settings >
Bluetooth, then start the game. It appears as `/dev/input` and the
engine picks it up, including when connected after the start.

To see what the device has:

```sh
lsusb
cat /proc/bus/input/devices
```

## Limits

- Software rendering only. The vc4 GPU is idle; GL on the SPI panel
  would need an offscreen EGL surface and a readback.
- One core does the work. The engine is single threaded.
- The panel caps the game at about 50 fps. The present ioctl also blocks
  until the frame is on the wire, so a slow frame waits for the panel.
- The HUD and menus were made for 640x480. At 320x170 they are small.
