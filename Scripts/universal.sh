#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export MACOSX_DEPLOYMENT_TARGET=14.0
export RUSTFLAGS="${RUSTFLAGS:-} --remap-path-prefix=$HOME=/build"
export CHAJDA_LIB="Engine/target/universal/libchajda.a"
mkdir -p Engine/target/universal
for arch in arm64 x86_64; do
  target="$arch-apple-darwin"
  if [[ "$arch" == arm64 ]]; then target="aarch64-apple-darwin"; fi
  cargo build --locked --release --target "$target" --manifest-path Engine/Cargo.toml
done
lipo -create Engine/target/{aarch64,x86_64}-apple-darwin/release/libchajda.a -output "$CHAJDA_LIB"
touch Sources/CChajda/bridge.c
for arch in arm64 x86_64; do
  args=(-c release --triple "$arch-apple-macosx14.0" --scratch-path ".build/universal-$arch")
  swift build "${args[@]}"
  cp "$(swift build "${args[@]}" --show-bin-path)/Chajda" ".build/Chajda-$arch"
done
lipo -create .build/Chajda-{arm64,x86_64} -output .build/Chajda
Scripts/build.sh universal
lipo dist/Chajda.app/Contents/MacOS/Chajda -verify_arch arm64 x86_64
