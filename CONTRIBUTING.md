# Contributing to WeTime

Bug fixes, accessibility improvements, documentation, and tests are welcome. For larger changes, open an issue to agree on scope before doing the work. Look for [existing issues](https://github.com/gabecodez/wetime/issues) before filing a new one. Send security findings through the [private reporting process](SECURITY.md).

## Local development

Fork the repository and create a branch from `dev`. Start with the demo in the [README](README.md). It runs without a Firebase project or account. Use the Firebase Emulator Suite for work on accounts, friend requests, availability, or rules. The project used by CI is `demo-wetime`.

```sh
flutter pub get
dart format lib test
flutter analyze
flutter test
npm ci --prefix functions
npx --yes firebase-tools@15.6.0 emulators:exec --project demo-wetime --only auth,firestore,functions "node tools/check-emulators.mjs"
```

The Flutter app is in `lib/`. Callable Functions live in `functions/` and Firestore access rules live in `firestore.rules`. The emulator test covers who can see availability before and after accepting a friend request, blocking, and account deletion. When changing an access rule or account workflow, update the emulator test to cover the expected behavior.

## Pull requests

Open the pull request against `dev`. Describe the change and how you verified it. For UI changes, include a screenshot with sample data. Keep secrets, live project settings, signing files, and real user data out of commits, logs, and screenshots. The GitHub checks run with demo data and read-only permissions.

Treat contributors respectfully and keep feedback focused on the work. Contributions are distributed under the [MIT license](LICENSE). The bundled fonts keep their own license notices.
