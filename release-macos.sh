#!/bin/bash
# Local Apple Silicon release, without remote access to the development Mac.
set -euo pipefail
cd "$(dirname "$0")"
repo=rupphi/VRRemote
tag="${1:-}"
if [[ $# != 1 || ! "$tag" =~ ^v[0-9][A-Za-z0-9.+-]*$ ]]; then
  echo "Usage: ./release-macos.sh <version-tag>" >&2
  exit 2
fi
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || { echo "Requires Apple Silicon"; exit 1; }
commit="$(git rev-parse HEAD)"
check_source() {
  if [[ "$(git rev-parse HEAD)" != "$commit" || -n "$(git status --porcelain)" ]]; then
    echo "Use the clean checkout of the release commit." >&2
    exit 1
  fi
}
release_gh() (
  if [[ -z "${GH_TOKEN:-}" ]]; then
    GH_TOKEN="$(gh auth token --hostname github.com --user rupphi)"
    export GH_TOKEN
  fi
  gh "$@"
)
check_target() {
  test "$(release_gh api "repos/$repo/commits/$tag" --jq .sha)" = "$commit" || {
    echo "Tag and HEAD do not match." >&2
    exit 1
  }
  assets="$(release_gh release view "$tag" -R "$repo" --json assets --jq '.assets[].name')"
  for asset in VRRemote-Windows-x64.zip VRRemote-Linux-x64.tar.gz SHA256SUMS.txt; do
    grep -Fxq "$asset" <<< "$assets" || { echo "Missing $asset on the release" >&2; exit 1; }
  done
  if grep -Fxq VRRemote-macOS-arm64.zip <<< "$assets" && grep -Fxq VRRemote-macOS-arm64.zip.sha256 <<< "$assets"; then
    echo "macOS assets already exist. No changes made." >&2
    exit 1
  fi
}
check_source
check_target
mkdir -p build
dir="$(mktemp -d "$PWD/build/.local-release.XXXXXXXX")"
trap 'rm -rf -- "$dir"' EXIT
name=VRRemote-macOS-arm64.zip
version="$(awk -F'"' '/^version = / {print $2; exit}' Cargo.toml)"
if grep -Fxq "$name" <<< "$assets"; then
  # Resume a checksum-only upload from the original archive, never a different rebuild.
  release_gh release download "$tag" -R "$repo" -p "$name" -D "$dir"
else
  bash build-vnru.sh build
  bash build-vnru.sh test
  check_source
  cp "build/VRRemote-$version-macOS-arm64.zip" "$dir/$name"
fi
ditto -x -k "$dir/$name" "$dir"
app="$dir/VRRemote.app"
codesign --verify --deep --strict "$app"
lipo -verify_arch arm64 "$app/Contents/MacOS/VRRemote"
if ! grep -Fxq "$name" <<< "$assets"; then
  test "$("$app/Contents/MacOS/VRRemote" --version)" = "$version"
fi
(cd "$dir" && shasum -a 256 "$name" > "$name.sha256" && shasum -a 256 -c "$name.sha256")
check_target
if ! grep -Fxq "$name" <<< "$assets"; then
  if grep -Fxq "$name.sha256" <<< "$assets"; then
    echo "A checksum already exists without its ZIP. Check the release before uploading." >&2
    exit 1
  fi
  release_gh release upload "$tag" -R "$repo" "$dir/$name"
fi
remote_hash="$(release_gh release view "$tag" -R "$repo" --json assets --jq '.assets[] | select(.name=="VRRemote-macOS-arm64.zip") | .digest')"
test "$remote_hash" = "sha256:$(cut -d' ' -f1 "$dir/$name.sha256")"
release_gh release upload "$tag" -R "$repo" "$dir/$name.sha256"
release_gh release view "$tag" -R "$repo" --json url --jq .url
