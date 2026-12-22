# WeTime

WeTime is a Flutter app for sharing when you’re free to hang out. Set a status for 30 minutes to four hours, choose an activity, and see which friends are free in real time. People connect by exchanging invite codes and accepting a request. You can end a status early, remove or block a friend, and delete your account.

The app targets Android and web. Firebase Authentication handles email accounts, Firestore streams the circle and availability, and a callable Cloud Function handles writes and checks access. Availability updates appear in the app while it’s open.

## Run WeTime

Use Flutter 3.44 or later. From this checkout, run:

```sh
flutter pub get
flutter run -d chrome
```

This starts the demo with sample friends. Demo changes reset when you restart. For an Android device or emulator, use `flutter run -d DEVICE_ID`. The Google Play assets are in [play-store](play-store/README.md).

## Test with Firebase locally

Use Node.js 22, Java 21 or newer, and Firebase CLI 15.6.0 for the emulator tests.

```sh
npm ci --prefix functions
npx firebase-tools@15.6.0 emulators:start --project demo-wetime --only auth,firestore,functions
```

In a second terminal:

```sh
flutter run -d chrome --dart-define=WETIME_MODE=emulator
```

Create two accounts in separate browser profiles. Open **Friends** in each, copy the first account’s invite code into the second account, and accept the request on the first account. Post a status on either account and watch it appear in the other account’s **Today** tab. An Android emulator uses `10.0.2.2` to reach the host. Use `WETIME_EMULATOR_HOST` to specify a different development host.

```sh
flutter analyze
flutter test
node tools/check-emulators.mjs
```

The last command requires the emulators to be running. On Windows, if function discovery times out, start the emulator using `$env:NODE_OPTIONS = '--dns-result-order=ipv4first'` before the CLI command.

## Deploy your own Firebase project

The demo and emulator require no live Firebase project. To deploy your own instance, create a Firebase project with a Firestore database in Native mode. Register an Android app with the package ID in `android/app/build.gradle.kts` and a web app. Use your own Android package ID for an independent Google Play release. Deploying Cloud Functions requires an active Firebase Blaze plan.

Create a dedicated runtime service account with Firestore read/write access and the `firebaseauth.users.delete` permission. Set `WETIME_RUNTIME_SERVICE_ACCOUNT` to that service account’s email in the ignored `functions/.env.YOUR_PROJECT_ID` file.

Copy [config/firebase.example.json](config/firebase.example.json) to `.local/firebase.json` and fill in the project’s public SDK configuration values. Set `WETIME_SUPPORT_EMAIL` to the contact for privacy requests. Keep Firebase account credentials and Android signing passwords outside the repository.

```sh
npx --yes firebase-tools@15.6.0 deploy --only auth,firestore,functions --project YOUR_PROJECT_ID
flutter build web --dart-define-from-file=.local/firebase.json
npx --yes firebase-tools@15.6.0 deploy --only hosting --project YOUR_PROJECT_ID
```

The hosted app exposes **/?privacy=1** and **/?delete-account=1** for Play Console. The Android app exposes privacy and account deletion under **Account**. The app hides expired availability on its next refresh. Firestore’s TTL policy removes the expired document asynchronously.

For a signed release, create `android/key.properties` with `storeFile`, `storePassword`, `keyAlias` and `keyPassword` for the Play upload key, and run:

```sh
flutter build appbundle --dart-define-from-file=.local/firebase.json
```

## Contributing and license

Start with the [contribution guide](CONTRIBUTING.md) or report a security finding through the [security policy](SECURITY.md).

WeTime is distributed under the [MIT license](LICENSE). The bundled [Manrope](assets/fonts/OFL-Manrope.txt) and [Space Grotesk](assets/fonts/OFL-SpaceGrotesk.txt) fonts use the SIL Open Font License.
