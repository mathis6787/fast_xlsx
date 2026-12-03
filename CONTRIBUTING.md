# Contributing

## Native library

Consuming applications use prebuilt native libraries by default. The build hook
downloads the library for the target platform from GitHub Releases and verifies
it against a pinned SHA-256 hash. Builds that fetch assets need access to GitHub
and its release download servers. A cached build may reuse its native asset;
do not assume a clean build works offline.

This repository enables local Rust builds for development. Compiling locally
requires a Rust toolchain and the appropriate native linker.

When linking is enabled, the local build routes Cargo's static archive to
`hook/link.dart`. It maps recorded Dart usages to native symbols and produces
a dynamic library containing the required code. Calls and address-only uses
of finalizer callbacks are covered by the AOT consumer checks. Without recorded
usage data all public FFI symbols are retained; no native usages omits the asset.

Prebuilt archives require a platform C linker at build time (Xcode Command Line
Tools, GCC/Clang, or Visual Studio C++ Build Tools), but no Rust installation.
`hooks.user_defines.fast_xlsx.tree_shake: false` uses the full dynamic library
instead and does not invoke the C linker for prebuilt consumers. The currently
pinned dynamic-only release automatically follows the compatible full-library
path until static archives are published and pinned.

## Local development

The repository's root `pubspec.yaml` sets `hooks.user_defines.fast_xlsx.local_build`
to `true`, so tests and examples compile the Rust crate locally through
`native_toolchain_rust`.

```sh
dart test
dart run example/fast_xlsx_example.dart
```

To compile the local Rust backend from a consuming application, set the same
option in that application's root `pubspec.yaml`:

```yaml
hooks:
  user_defines:
    fast_xlsx:
      local_build: true
```

The consuming application must set this option itself; a dependency cannot set
build options for its consumers.

## Regenerating FFI bindings

The Dart generator in `tool/ffigen.dart` reads `src/fast_xlsx.h` and writes
`lib/src/fast_xlsx_bindings.g.dart` and
`lib/src/hook/record_use_mapping.g.dart`. Install LLVM/libclang before regenerating
bindings; ffigen searches standard installation locations.

```sh
dart run tool/ffigen.dart
```

The generator resolves paths relative to its script, so it can also be invoked
from another directory. It includes only `fx_` functions and `Fx` types and
preserves the native asset ID used by the build hook. It enables `recordUse`
for every native function; regenerate annotations and the symbol mapping
together when changing the header. Update the generator or
header when changing bindings; do not edit the generated file directly.

## Native asset releases

Build one backend target locally with `dart run tool/build.dart`, passing the
target operating system and architecture. For example:

```sh
dart run tool/build.dart -omacos -aarm64
```

Supported operating systems are `linux`, `macos`, and `windows`; supported
architectures are `arm64` and `x64`.

Publish backend binaries by pushing a new versioned `fast-xlsx-assets` tag.
The asset workflow now uploads twelve files: both the dynamic library
(`.so`, `.dylib`, or `.dll`) and the static archive (`.a` or `.lib`) for each
of the six supported targets. Retain both: JIT builds and consumers opting out
of relinking use the dynamic library. Do not strip symbols from the archives;
the final link step needs them to resolve the FFI entry points.

After the release assets exist, regenerate
[`lib/src/hook/hashes.dart`](lib/src/hook/hashes.dart):

```sh
dart run tool/generate_asset_hashes.dart
```

First update `lib/src/hook/version.dart` to the newly published tag. Hash
generation requires the complete twelve-file matrix and refuses partial pins.
The old six dynamic pins remain valid for compatibility, but do not enable
native tree shaking for downloaded releases. Before publishing a package that
advertises prebuilt tree shaking, require the archives explicitly:

```sh
dart tool/verify_asset_hashes.dart --require-static
```

To generate hashes from a local `libs/` directory produced by CI, pass its path
instead:

```sh
dart run tool/generate_asset_hashes.dart --assets-dir libs
```

## Release verification

Before publishing the Dart package, run the **Verify package and released
assets** workflow from the GitHub Actions tab. It also runs on pull requests
and pushes to `main`. It tests source builds and released binaries on Linux,
macOS, and Windows, each on arm64 and x64, and verifies every pinned SHA-256
hash. The six-platform matrix uses the latest stable Dart SDK; a separate
Linux x64 job checks analysis, released binaries, and source builds on the
minimum supported SDK, Dart 3.14.0.
The release tag comes from `lib/src/hook/version.dart`.

To verify the released files locally without updating any pins:

```sh
dart tool/verify_asset_hashes.dart
```

For already downloaded binaries, add `--assets-dir libs`. Missing files,
missing or unexpected pins, and mismatched hashes fail verification. Hash
generation is a separate, intentional step after publishing new native assets.

To test the released binary for your current machine:

```sh
dart tool/verify_consumer.dart
```

This creates a fresh temporary Dart project with a path dependency on this
checkout, disables local Rust builds, and runs the XLSX stream, filesystem,
typed-value, malformed-input, and in-memory writer tests against the downloaded
release library.
When static archives are pinned, it also runs the AOT tree-shaking checks
against the downloaded archives. It removes the temporary project afterward. CI passes `--target=linux_arm64`
(or the corresponding platform and architecture) to ensure the Dart SDK is
running with the expected ABI.

To verify native tree shaking locally:

```sh
dart tool/verify_tree_shaking.dart
```

This creates a temporary consumer and builds AOT executables for read-only,
write-only, combined, address-only finalizer, and no-native-use scenarios.
It runs real XLSX round trips, loads the resulting dynamic libraries in a
separate process to check retained and removed exports, compares their sizes,
and checks the explicit opt-out. CI runs this for every supported target.
Use `--offline` to resolve Dart packages from the cache. After publishing and
pinning archives, `--downloaded` verifies the same scenarios without a Rust
build. Dynamic-only releases cannot pass the function-removal checks.

For a new native release: build and publish the assets, update the release tag
and pinned hashes in this checkout, then run verification. Publish to pub.dev
only after the hash job and all six platform jobs pass. A green asset-build
workflow alone does not verify runtime compatibility.

Version 0.2.0 uses native assets `fast-xlsx-assets-v1.1.1`, which include
`fx_writer_open_in_memory` and `fx_output_buffer`. The consumer verification
automatically runs `test/in_memory_writer_test.dart` against those assets.
When adding native symbols in the future, publish rebuilt assets and update
the release tag and SHA-256 pins before publishing the corresponding Dart API.
