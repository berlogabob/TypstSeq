# Contributing

## Setup

Flutter stable with Dart 3.12 or newer. Build the native Typst library from this repo's source:

```sh
./tool/setup_typst_native.sh
```

Never run `dart run typst_flutter:setup`. It downloads upstream's prebuilt library and drops the local Rust changes, which breaks the bridge ("Content hash Dart vs Rust out of sync").

## Checks

```sh
flutter analyze
make test-core   # Flutter-independent core, import core and Rust tests
make test        # test-core plus the Typst package tests
```

`make verify` runs the full release gates.

## Changes

- Work on a branch, not on `main`.
- One commit per change.
- A bug fix needs a test that fails before the fix and passes after it.
