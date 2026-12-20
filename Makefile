.PHONY: build engine test demo universal
build:
	Scripts/build.sh release

engine:
	RUSTFLAGS="$(RUSTFLAGS) --remap-path-prefix=$(HOME)=/build" cargo build --locked --release --manifest-path Engine/Cargo.toml
	@if [ Engine/target/release/libchajda.a -nt Sources/CChajda/bridge.c ]; then touch Sources/CChajda/bridge.c; fi

test: engine
	cargo test --locked --manifest-path Engine/Cargo.toml
	swift test

demo:
	Scripts/demo.sh ruswjrtj

universal:
	Scripts/universal.sh
