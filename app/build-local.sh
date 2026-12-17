#!/bin/bash
# Compila ClaudeUsageBar y genera las dos copias locales (una por cuenta), firmadas ad hoc:
#   build-local.noindex/ClaudeUsageBar Personal.app  (com.claude.usagebar.personal)
#   build-local.noindex/ClaudeUsageBar Ringio.app    (com.claude.usagebar.ringio2)
# Con --install las copia a /Applications (cerrando antes las que estén abiertas).
# Mantener la versión igual a la del upstream en el que se basa (VERSION/BUILD).
set -euo pipefail
cd "$(dirname "$0")"
VERSION="1.3.6"; BUILD="11"

rm -rf build-local.noindex && mkdir -p build-local.noindex
swiftc -parse-as-library -O -o build-local.noindex/bin_arm64  ClaudeUsageBar.swift -framework SwiftUI -framework AppKit -framework WebKit -target arm64-apple-macos12.0
swiftc -parse-as-library -O -o build-local.noindex/bin_x86_64 ClaudeUsageBar.swift -framework SwiftUI -framework AppKit -framework WebKit -target x86_64-apple-macos12.0
lipo -create -output build-local.noindex/ClaudeUsageBar build-local.noindex/bin_arm64 build-local.noindex/bin_x86_64

make_copy() { # nombre bundle-id
  local APP="build-local.noindex/$1.app"
  mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
  cp build-local.noindex/ClaudeUsageBar "$APP/Contents/MacOS/ClaudeUsageBar"; chmod 755 "$APP/Contents/MacOS/ClaudeUsageBar"
  cp ClaudeUsageBar.icns "$APP/Contents/Resources/"
  cp Info.plist "$APP/Contents/Info.plist"
  local P="$APP/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $2" -c "Set :CFBundleName $1" \
    -c "Set :CFBundleShortVersionString $VERSION" -c "Set :CFBundleVersion $BUILD" "$P"
  /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string ClaudeUsageBar" "$P" 2>/dev/null || \
    /usr/libexec/PlistBuddy -c "Set :CFBundleIconFile ClaudeUsageBar" "$P"
  echo -n "APPL????" > "$APP/Contents/PkgInfo"
  xattr -cr "$APP"; codesign --force --deep -s - "$APP"
  echo "ok   $APP"
}
make_copy "ClaudeUsageBar Personal" com.claude.usagebar.personal
make_copy "ClaudeUsageBar Ringio"   com.claude.usagebar.ringio2
rm -f build-local.noindex/bin_* build-local.noindex/ClaudeUsageBar

if [ "${1:-}" = "--install" ]; then
  for n in "ClaudeUsageBar Personal" "ClaudeUsageBar Ringio"; do
    pkill -f "/Applications/$n.app/Contents/MacOS/ClaudeUsageBar" 2>/dev/null || true
  done
  sleep 1
  for n in "ClaudeUsageBar Personal" "ClaudeUsageBar Ringio"; do
    rm -rf "/Applications/$n.app"; cp -R "build-local.noindex/$n.app" "/Applications/"
    open "/Applications/$n.app"; echo "inst /Applications/$n.app"
  done
fi
