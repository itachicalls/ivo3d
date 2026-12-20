#!/usr/bin/env bash
# Builds the browser game into web/. Vercel runs this; the pack is too large to commit.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

if command -v dnf >/dev/null 2>&1; then
	dnf install -y libX11 libXcursor libXinerama libXext libXrandr libXrender libXi libxkbcommon mesa-libGL fontconfig alsa-lib unzip
elif command -v apt-get >/dev/null 2>&1; then
	export DEBIAN_FRONTEND=noninteractive
	apt-get update
	apt-get install -y libx11-6 libxcursor1 libxinerama1 libxext6 libxrandr2 libxrender1 libxi6 libxkbcommon0 libgl1 fontconfig libasound2 unzip ca-certificates
fi

cache="${XDG_CACHE_HOME:-$HOME/.cache}/ivo-godot"
mkdir -p "$cache"
editor="$cache/Godot_v4.7-stable_linux.x86_64"
if [[ ! -x "$editor" ]]; then
	curl -fsSL -o "$cache/godot.zip" \
		"https://github.com/godotengine/godot/releases/download/4.7-stable/Godot_v4.7-stable_linux.x86_64.zip"
	unzip -o "$cache/godot.zip" -d "$cache"
	chmod +x "$editor"
fi
"$editor" --version


templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.7.stable"
mkdir -p "$templates"
cp "$root/tools/export/web_release.zip" "$templates/web_release.zip"
cp "$root/tools/export/version.txt" "$templates/version.txt"

rm -rf "$root/web"
mkdir -p "$root/web"
"$editor" --headless --path "$root/game" --import
"$editor" --headless --path "$root/game" --export-release "Web" "$root/web/index.html"

test -s "$root/web/index.html"
test -s "$root/web/index.wasm"
test -s "$root/web/index.pck"
mkdir -p "$root/web/licenses"
cp "$root/licenses/"*.txt "$root/web/licenses/"
cp "$root/game/assets/audio/credits.json" "$root/web/licenses/"
