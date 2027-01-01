#!/usr/bin/env bash
# Builds the Android app (APK) from the game, without changing the project: it works on a copy.
#   tools/android/build.sh OUTPUT.apk
# Needs: Godot 4.8 as `godot`, Java 17 or newer, `apksigner` (Ubuntu: apt install apksigner), and
#   TEMPLATE           android_release.apk from Godot's export templates
#   KEYSTORE           the key that signs the app. Android only updates an installed game, and keeps its
#                      saves, when the key is the same. Never put it in the repository, which is public.
#   KEYSTORE_USER, KEYSTORE_PASSWORD
set -euo pipefail
: "${TEMPLATE:?}" "${KEYSTORE:?}" "${KEYSTORE_USER:?}" "${KEYSTORE_PASSWORD:?}"
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
mkdir -p "$(dirname "$1")"
out=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cp -r "$repo/brickbreaker" "$work/game"
rm -rf "$work/game/.godot" "$work/game/tests"
mkdir "$work/game/tools"
cp "$here"/*.png "$work/game/tools/"
code=$(git -C "$repo" rev-list --count HEAD) # Grows with every change, so a new build installs over the old one
name="0.$code"
sed -e "s|@TEMPLATE@|$TEMPLATE|" -e "s|@CODE@|$code|" -e "s|@NAME@|$name|" "$here/export_presets.cfg" > "$work/game/export_presets.cfg"

# Settings only a phone needs. Later sections with the same name add to the first ones.
cat >> "$work/game/project.godot" <<'CFG'

[display]

window/handheld/orientation=4

[rendering]

renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
CFG

# The folder has the name of the version that Godot 4.8 asks for.
# Godot looks for a whole Android SDK, but only uses apksigner from it for this kind of export.
sdk="$work/sdk"
mkdir -p "$sdk/platform-tools" "$sdk/build-tools/36.1.0" "$sdk/platforms/android-36" "$sdk/cmdline-tools/latest/bin"
ln -s "$(command -v apksigner)" "$sdk/build-tools/36.1.0/apksigner"
printf '#!/bin/sh\n' > "$sdk/platform-tools/adb"
chmod +x "$sdk/platform-tools/adb"
java_home=$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")
export XDG_CONFIG_HOME="$work/config" XDG_DATA_HOME="$work/data"
mkdir -p "$XDG_CONFIG_HOME/godot"
cat > "$XDG_CONFIG_HOME/godot/editor_settings-4.8.tres" <<CFG
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$sdk"
export/android/java_sdk_path = "$java_home"
CFG

export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYSTORE"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$KEYSTORE_USER"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$KEYSTORE_PASSWORD"
godot --headless --path "$work/game" --import
godot --headless --path "$work/game" --export-release Android "$out"
apksigner verify "$out"

# The app must hold the same scenes as the project
mkdir "$work/app"
(cd "$work/app" && jar xf "$out" assets)
godot --headless --path "$work/game" -s "$here/list_scenes.gd" -- "$work/project.txt" > /dev/null 2>&1
godot --headless --path "$work/app/assets" -s "$here/list_scenes.gd" -- "$work/app.txt" > /dev/null 2>&1
grep -q blueprints "$work/project.txt"
if ! diff <(sort "$work/project.txt") <(sort "$work/app.txt"); then
	rm "$out"
	echo "The app lost or changed the values above, so it was deleted" >&2
	exit 1
fi
echo "Built $out, version $name"
