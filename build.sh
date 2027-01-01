#!/bin/zsh
# Checks the blocking rules, then builds Keyboard Lock and installs it in ~/Applications.
set -euo pipefail
cd "${0:A:h}"

mkdir -p build
swiftc Sources/KeyFilter.swift check/main.swift -o build/check
build/check

app="build/Keyboard Lock.app"
rm -rf $app
mkdir -p $app/Contents/{MacOS,Resources}
cp Info.plist $app/Contents/
cp icon/AppIcon.icns $app/Contents/Resources/
swiftc -O -parse-as-library -target arm64-apple-macosx14.0 Sources/*.swift -o "$app/Contents/MacOS/KeyboardLock"

# With a real certificate macOS remembers the Accessibility permission after a rebuild. "-" means unsigned.
identity=$(security find-identity -v -p codesigning | awk '/Apple Development/ { print $2; exit }')
codesign --force --sign "${identity:--}" $app

mkdir -p ~/Applications
rm -rf ~/Applications/"Keyboard Lock.app"
cp -R $app ~/Applications/
echo "Installed ~/Applications/Keyboard Lock.app"
