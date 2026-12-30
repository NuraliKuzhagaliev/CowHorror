#!/bin/bash
# CowHorror: downloads the newest playtest build when there is one, then starts the game.
BASE="${COWHORROR_BASE:-https://github.com/NuraliKuzhagaliev/CowHorror/releases/latest/download}"
DATA="$HOME/CowHorror"
APPS="/Applications"
[ -w "$APPS" ] || APPS="$HOME/Applications"
APP="$APPS/CowHorror.app"
mkdir -p "$DATA" "$APPS"

# Keep a copy on the Desktop: a file written here opens with a double click.
SHORTCUT="$HOME/Desktop/CowHorror.command"
if [ -d "$HOME/Desktop" ] && [ ! "$0" -ef "$SHORTCUT" ]; then
    cat "$0" > "$SHORTCUT" && chmod +x "$SHORTCUT"
fi

LATEST="$(curl -fsL "$BASE/version.txt")"
HAVE="$(cat "$DATA/version.txt" 2>/dev/null)"

if [ -z "$LATEST" ]; then
    echo "Could not check for updates. Starting the installed game."
elif [ "$LATEST" != "$HAVE" ] || [ ! -d "$APP" ]; then
    echo "Downloading version $LATEST ..."
    # The engine (62 MB) hardly ever changes: when the one here is the right one, only the game itself is downloaded.
    WANT="$(curl -fsL "$BASE/engine_mac.txt")"
    PCK="$APP/Contents/Resources/CowHorror.pck"
    if [ -n "$WANT" ] && [ "$WANT" = "$(cat "$DATA/engine.txt" 2>/dev/null)" ] && [ -f "$PCK" ] \
        && curl -fL --progress-bar -o "$DATA/game.zip" "$BASE/CowHorror_mac_game.zip" \
        && rm -rf "$DATA/unpack" && ditto -x -k "$DATA/game.zip" "$DATA/unpack" \
        && mv -f "$DATA/unpack/CowHorror.pck" "$PCK"; then
        codesign --force --deep --sign - "$APP"
        echo "$LATEST" > "$DATA/version.txt"
        rm -rf "$DATA/game.zip" "$DATA/unpack"
    elif curl -fL --progress-bar -o "$DATA/game.zip" "$BASE/CowHorror_mac.zip" \
        && rm -rf "$DATA/unpack" && ditto -x -k "$DATA/game.zip" "$DATA/unpack"; then
        rm -rf "$APP"
        ditto "$DATA/unpack/CowHorror.app" "$APP"
        chmod +x "$APP/Contents/MacOS/CowHorror"
        xattr -dr com.apple.quarantine "$APP" 2>/dev/null
        codesign --force --deep --sign - "$APP"
        echo "$LATEST" > "$DATA/version.txt"
        echo "$WANT" > "$DATA/engine.txt"
        rm -rf "$DATA/game.zip" "$DATA/unpack"
    else
        echo "The update failed. Check the internet and try again."
    fi
fi

if [ ! -f "$APP/Contents/MacOS/CowHorror" ]; then
    echo "The game is not installed."
    exit 1
fi
cd "$DATA" || exit 1
echo 480 > steam_appid.txt
SteamAppId=480 SteamGameId=480 "$APP/Contents/MacOS/CowHorror"
