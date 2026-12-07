# Firestore security-rules tests

Tests for `../firestore.rules`, run against the **local Firestore emulator only**.
They use the emulator-only project id `demo-tendra`, so they can never read or
change the real project `tendra-c950f`.

This folder is separate from the Flutter app: its packages are not part of the
app and are not listed in `pubspec.yaml`.

## Needs (once)

- Node.js
- Java 11 or newer (the emulator runs on Java)
- Firebase CLI (`firebase --version` should print a version)

## Run

```
cd firestore_rules_test
npm install
npm test
```

The first `npm test` downloads the official Firestore emulator from Google.
A passing run ends with `# fail 0`.
