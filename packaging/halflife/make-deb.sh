#!/bin/sh
# Builds the hl-zero .deb from the engine output.
#
#   make-deb.sh OUT_DIR DEB_DIR VERSION
#
# OUT_DIR is what build.sh wrote (engine/, gh0st-xash, ...).
set -eu

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
out=${1:-$here/out}
debd=${2:-$root/build}
ver=${3:-1.0.5}
ver=${ver#v}

[ -d "$out/engine" ] || {
	echo "run build.sh first: $out/engine is missing" >&2
	exit 1
}

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

install -d "$stage/DEBIAN" \
	"$stage/usr/lib/hl-zero/gamelibs" \
	"$stage/usr/lib/hl-zero/fonts" \
	"$stage/usr/bin" \
	"$stage/usr/share/APPLaunch/applications" \
	"$stage/usr/share/APPLaunch/share/images" \
	"$stage/usr/share/doc/hl-zero"

install -m 755 "$out/engine/xash3d" "$stage/usr/lib/hl-zero/"
install -m 644 "$out/engine/libxash.so" "$stage/usr/lib/hl-zero/"
install -m 644 "$out/engine/libmenu.so" "$stage/usr/lib/hl-zero/"
install -m 644 "$out/engine/libref_soft.so" "$stage/usr/lib/hl-zero/"
install -m 644 "$out/engine/filesystem_stdio.so" "$stage/usr/lib/hl-zero/"
install -m 644 "$out/engine/gamelibs/hl_arm64.so" "$stage/usr/lib/hl-zero/gamelibs/"
install -m 644 "$out/engine/gamelibs/client_arm64.so" "$stage/usr/lib/hl-zero/gamelibs/"
install -m 644 "$here/hlzero.cfg" "$stage/usr/lib/hl-zero/"
install -m 644 "$here/FiraSans-Regular.ttf" "$stage/usr/lib/hl-zero/fonts/"
install -m 644 "$here/Inter-OFL.txt" "$stage/usr/share/doc/hl-zero/"
install -m 755 "$here/gh0st-xash" "$stage/usr/bin/hl-zero"
install -m 644 "$here/halflife.desktop" "$stage/usr/share/APPLaunch/applications/"
install -m 644 "$here/hlzero-256.png" "$stage/usr/share/APPLaunch/share/images/hlzero.png"
install -m 644 "$root/README.md" "$stage/usr/share/doc/hl-zero/"
install -m 644 "$root/LICENSE" "$stage/usr/share/doc/hl-zero/"

cat > "$stage/usr/share/doc/hl-zero/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: HL Zero
Source: https://github.com/jmas/hl-zero

Files: *
Copyright: 2026 jmas
License: GPL-3.0-or-later
 This package is free software: you can redistribute it and/or modify
 it under the terms of the GNU General Public License as published by
 the Free Software Foundation, either version 3 of the License, or
 (at your option) any later version.
 .
 On Debian systems the full text of the GPL-3 is in
 /usr/share/common-licenses/GPL-3.

Files: engine/*
Copyright: Xash3D FWGS contributors
License: GPL-3.0-or-later
 The engine is Xash3D FWGS, https://github.com/FWGS/xash3d-fwgs,
 with the patches in https://github.com/jmas/hl-zero.

Files: engine/gamelibs/*
Copyright: Half-Life SDK contributors
License: GPL-3.0-or-later
 The game libraries are hlsdk-portable,
 https://github.com/FWGS/hlsdk-portable.

Comment: The game data is not part of this package.
EOF

size=$(du -sk --exclude=DEBIAN "$stage" | cut -f1)
cat > "$stage/DEBIAN/control" <<EOF
Package: hl-zero
Version: $ver
Architecture: arm64
Maintainer: jmas <jmas@users.noreply.github.com>
Installed-Size: $size
Depends: libc6, libsdl2-2.0-0, libasound2t64, libstdc++6, libgcc-s1
Section: games
Priority: optional
Homepage: https://github.com/jmas/hl-zero
Description: HL Zero: Half-Life on the Cardputer Zero panel
 HL Zero runs Half-Life and GoldSrc games with the Xash3D FWGS
 software renderer on the Cardputer Zero's 320x170 panel. It reads
 the device keyboard, mice and gamepads, plays through SDL2 audio,
 and keeps the screen on while a game runs.
 .
 The app ships no game data. Put a Half-Life valve/ folder in
 ~/Games/Half-Life/valve or ~/.local/share/gh0st/hl/valve.
 .
 The engine is GPLv3. The game data is Valve's and is not included.
EOF

mkdir -p "$debd"
deb="$debd/hl-zero_${ver}_arm64.deb"
dpkg-deb --root-owner-group -Zxz --build "$stage" "$deb" >/dev/null
echo "$deb"
