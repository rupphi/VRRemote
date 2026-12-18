#!/bin/bash
# Rebuild the local Apple Silicon application without changing the global Flutter SDK.
set -euo pipefail
cd "$(dirname "$0")"
[[ "$(uname -m)" == arm64 && "$(uname)" == Darwin ]] || { echo "This script targets macOS arm64."; exit 1; }
export VCPKG_ROOT="$PWD/.tools/vcpkg"
export PATH="$PWD/.tools/bin:$PWD/.tools/flutter/bin:/opt/homebrew/opt/gnu-sed/libexec/gnubin:/opt/homebrew/bin:$PATH"
export CI=true FLUTTER_SUPPRESS_ANALYTICS=true FLUTTER_SWIFT_PACKAGE_MANAGER=false
export MACOSX_DEPLOYMENT_TARGET=12.3 FLUTTER_XCODE_ARCHS=arm64 FLUTTER_XCODE_ONLY_ACTIVE_ARCH=YES
export LIBCLANG_PATH="$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain/usr/lib"
export CARGO_NET_GIT_FETCH_WITH_CLI=true CARGO_BUILD_JOBS=6
export CARGO_PROFILE_RELEASE_LTO=off CARGO_PROFILE_RELEASE_CODEGEN_UNITS=8
export RUSTUP_TOOLCHAIN=1.89.0
features=hwcodec,flutter,unix-file-copy-paste,screencapturekit
if [[ ! -x "$VCPKG_ROOT/vcpkg" || ! -x "$PWD/.tools/flutter/bin/flutter" ]]; then
  echo "Keep .tools in this checkout. See VN-RU.md for details." >&2
  exit 1
fi
if [[ ! -s src/bridge_generated.rs || ! -s src/bridge_generated.io.rs || ! -s flutter/lib/generated_bridge.dart || ! -s flutter/lib/generated_bridge.freezed.dart || ! -s flutter/macos/Runner/bridge_generated.h ]]; then
  echo 'e3cd20bb2be877663072f90c74e9194cb4a7be9a3cf018472a563673726afd7c  .tools/bridge.zip' | shasum -a 256 -c -
  unzip -n .tools/bridge.zip
fi
case "${1:-build}" in
  check-vps)
    cargo run --locked --release --features "$features" --example vrremote_vps
    exit 0 ;;
  test)
    (cd flutter && flutter test --no-pub --concurrency=2 --timeout 60s)
    cargo test --locked --release --lib --features "$features" vn_ru_network_defaults
    exit 0 ;;
  build)
    cargo build --locked --release --features "$features" --lib --bin service ;;
  ui)
    [[ -s target/release/liblibrustdesk.dylib && -x target/release/service ]] || { echo "Run ./build-vnru.sh first"; exit 1; } ;;
  *) echo "Usage: ./build-vnru.sh [build|ui|test|check-vps]"; exit 2 ;;
esac
cp -f target/release/liblibrustdesk.dylib target/release/librustdesk.dylib
(
  cd flutter
  flutter pub get --enforce-lockfile
  flutter build macos --no-pub --release
)
app="$PWD/flutter/build/macos/Build/Products/Release/VRRemote.app"
cp -f target/release/service "$app/Contents/MacOS/service"
# Ad hoc builds lack a Developer ID team for the distribution script's library validation.
codesign --force --sign - "$app/Contents/MacOS/service"
codesign --force --sign - --generate-entitlement-der --entitlements flutter/macos/Runner/Release.entitlements "$app"
codesign --verify --deep --strict "$app"
lipo -verify_arch arm64 "$app/Contents/MacOS/VRRemote"
version="$("$app/Contents/MacOS/VRRemote" --version)"
test -n "$version"
echo "Built $app ($version)"
# Keep the .app bundle structure and code signature intact for testing on Apple Silicon.
mkdir -p "$PWD/build"
archive="$PWD/build/VRRemote-$version-macOS-arm64.zip"
tempdir="$(mktemp -d "$PWD/build/.package.XXXXXX")"
trap 'rm -f "$tempdir/bundle.zip"; rmdir "$tempdir"' EXIT
ditto -c -k --sequesterRsrc --keepParent "$app" "$tempdir/bundle.zip"
unzip -tq "$tempdir/bundle.zip"
mv -f "$tempdir/bundle.zip" "$archive"
shasum -a 256 "$archive"
