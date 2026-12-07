#!/bin/bash
# Builds Xash3D FWGS and the Half-Life game libraries for aarch64.
#
# Needs Docker. On an Intel Mac the container runs under QEMU.
# Output: packaging/halflife/out, ready for install.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
out=${1:-$here/out}
work=${XASH_WORK:-$here/.work}
mkdir -p "$work" "$out"

xash_commit=364b08f1f654587df9f17bbc371607242894e2de
hlsdk_commit=b562490665c48d273f352d62228577cd003c4d92

clone() {
	repo=$1
	commit=$2
	dir=$work/$repo
	if [ ! -d "$dir/.git" ]; then
		git init -q "$dir"
		git -C "$dir" remote add origin "https://github.com/FWGS/$repo.git"
		git -C "$dir" fetch -q --depth 1 origin "$commit"
		git -C "$dir" checkout -q FETCH_HEAD
		git -C "$dir" submodule update --init --recursive --depth 1
	fi
}

clone xash3d-fwgs "$xash_commit"
clone hlsdk-portable "$hlsdk_commit"

patch=$here/patches/0001-gh0st-port.patch
if git -C "$work/xash3d-fwgs" apply --reverse --check "$patch" 2>/dev/null; then
	echo "patch already applied"
else
	git -C "$work/xash3d-fwgs" apply "$patch"
fi

decal_patch=$here/patches/0003-decal-freeze.patch
if git -C "$work/xash3d-fwgs" apply --reverse --check "$decal_patch" 2>/dev/null; then
	echo "decal patch already applied"
else
	git -C "$work/xash3d-fwgs" apply "$decal_patch"
fi

# mainui lives in a submodule, so its patch goes in there.
menu=$work/xash3d-fwgs/3rdparty/mainui
menu_patch=$here/patches/0002-menu-panel.patch
if git -C "$menu" apply --reverse --check "$menu_patch" 2>/dev/null; then
	echo "menu patch already applied"
else
	git -C "$menu" apply "$menu_patch"
fi

docker run --rm --platform linux/arm64 \
	-v "$work:/work" -v "$out:/out" \
	-w /work/xash3d-fwgs debian:trixie bash -lc '
	set -eu
	export DEBIAN_FRONTEND=noninteractive
	apt-get update -qq
	apt-get install -y -qq build-essential python3 pkg-config \
		libasound2-dev libfreetype-dev zlib1g-dev libbz2-dev libsdl2-dev >/dev/null

	./waf configure -T release --enable-soft --disable-gl --enable-fbdev --sound-sdl
	./waf build -j"$(nproc)"

	cd /work/hlsdk-portable
	./waf configure -T release
	./waf build -j"$(nproc)"

	mkdir -p /out/engine/gamelibs
	cp /work/xash3d-fwgs/build/game_launch/xash3d /out/engine/
	cp /work/xash3d-fwgs/build/engine/libxash.so /out/engine/
	cp /work/xash3d-fwgs/build/3rdparty/mainui/libmenu.so /out/engine/
	cp /work/xash3d-fwgs/build/ref/soft/libref_soft.so /out/engine/
	cp /work/xash3d-fwgs/build/filesystem/filesystem_stdio.so /out/engine/
	cp /work/hlsdk-portable/build/dlls/hl_arm64.so /out/engine/gamelibs/
	cp /work/hlsdk-portable/build/cl_dll/client_arm64.so /out/engine/gamelibs/
'

cp "$here/gh0st-xash" "$out/gh0st-xash"
cp "$here/halflife.desktop" "$out/halflife.desktop"
cp "$here/hlzero.png" "$out/hlzero.png"
cp "$here/hlzero.cfg" "$out/hlzero.cfg"
chmod 755 "$out/gh0st-xash"

echo
echo "Built into $out"
echo "Install on the device with: $here/install.sh"
