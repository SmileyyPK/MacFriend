#!/bin/bash
# Buduje MacFriend w wersji Release i kopiuje aplikację do folderu Aplikacje.
# Użycie: ./scripts/install.sh
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v xcodebuild >/dev/null 2>&1; then
    echo "Nie znaleziono xcodebuild. Zainstaluj Xcode z App Store i uruchom go raz." >&2
    exit 1
fi

# Budujemy poza folderem projektu: iCloud Drive (Biurko/Dokumenty) psuje podpis aplikacji.
BUILD_DIR="${TMPDIR:-/tmp}/MacFriendBuild"

echo "==> Buduję MacFriend (Release)…"
xcodebuild -project MacFriend.xcodeproj -scheme MacFriend -configuration Release \
    -destination 'generic/platform=macOS' \
    -derivedDataPath "$BUILD_DIR" build -quiet

APP="$BUILD_DIR/Build/Products/Release/MacFriend.app"
if [ ! -d "$APP" ]; then
    echo "Nie znaleziono zbudowanej aplikacji: $APP" >&2
    exit 1
fi

# /Applications, a gdy brak uprawnień: ~/Applications.
TARGET="/Applications"
if [ ! -w "$TARGET" ]; then
    TARGET="$HOME/Applications"
    mkdir -p "$TARGET"
fi

echo "==> Zamykam działającą wersję (jeśli jest)…"
pkill -x MacFriend 2>/dev/null || true

echo "==> Kopiuję do ${TARGET}…"
rm -rf "$TARGET/MacFriend.app"
ditto "$APP" "$TARGET/MacFriend.app"

echo "==> Uruchamiam…"
open "$TARGET/MacFriend.app"

echo "Gotowe! Smoczek jest na dole ekranu, a ikona płomyka w pasku menu."
