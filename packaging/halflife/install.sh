#!/bin/sh
# Installs the built HL Zero app on this device. Run it as the device user.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
[ -d "$here/out/engine" ] || {
	echo "run build.sh first" >&2
	exit 1
}

if ! ldconfig -p 2>/dev/null | grep -q 'libSDL2-2.0.so.0'; then
	echo "libsdl2-2.0-0 is missing. Install it for sound." >&2
	exit 1
fi

sudo install -d /usr/lib/hl-zero/gamelibs
sudo install -m 755 "$here/out/engine/xash3d" /usr/lib/hl-zero/
sudo install -m 644 "$here/out/engine/libxash.so" /usr/lib/hl-zero/
sudo install -m 644 "$here/out/engine/libmenu.so" /usr/lib/hl-zero/
sudo install -m 644 "$here/out/engine/libref_soft.so" /usr/lib/hl-zero/
sudo install -m 644 "$here/out/engine/filesystem_stdio.so" /usr/lib/hl-zero/
sudo install -m 644 "$here/out/engine/gamelibs/hl_arm64.so" /usr/lib/hl-zero/gamelibs/
sudo install -m 644 "$here/out/engine/gamelibs/client_arm64.so" /usr/lib/hl-zero/gamelibs/
sudo install -m 644 "$here/out/hlzero.cfg" /usr/lib/hl-zero/hlzero.cfg
sudo install -d /usr/lib/hl-zero/fonts
sudo install -m 644 "$here/FiraSans-Regular.ttf" /usr/lib/hl-zero/fonts/
sudo install -m 755 "$here/out/gh0st-xash" /usr/bin/hl-zero
sudo install -m 644 "$here/out/halflife.desktop" \
	/usr/share/APPLaunch/applications/halflife.desktop
sudo install -d /usr/share/APPLaunch/share/images
sudo install -m 644 "$here/out/hlzero.png" \
	/usr/share/APPLaunch/share/images/hlzero.png

mkdir -p "$HOME/.local/share/gh0st/hl"
if [ ! -d "$HOME/.local/share/gh0st/hl/valve" ] &&
   [ ! -d "$HOME/Games/Half-Life/valve" ]; then
	echo
	echo "No game data yet. Copy the valve/ folder from a Half-Life install"
	echo "to ~/Games/Half-Life/valve or ~/.local/share/gh0st/hl/valve."
fi

systemctl --user restart gh0st || true
echo "Installed. HL Zero is on the home screen."
echo "On its first start, allow Direct keyboard (Always) for the mouse."
