# StayNear mobile app

The Android and iPhone app for StayNear, built with Flutter. It shares its demo data,
colours, wording and service contracts with the website in the repository root.

## Run it

```bash
cd mobile
flutter pub get
flutter run            # on a connected phone or a running emulator
flutter run -d chrome  # in a browser, for quick checks
```

Sign in with **Menu → Sign in → Try a demo account** (Renter: Andrea, Owner: Ramon).
Nothing is saved after the app closes.

Checks:

```bash
flutter analyze
flutter test
```

## Release builds

```bash
flutter build apk --release --split-per-abi   # one APK per phone type, about 25 MB each
flutter build appbundle --release             # for the Play Store
```

The APKs land in `build/app/outputs/flutter-apk/`. Most phones need
`app-arm64-v8a-release.apk`; the emulator on a PC needs `app-x86_64-release.apk`.

Without an upload key, release builds are signed with the debug key. That's fine for
trying the app, but the Play Store won't accept them.

### Upload key (Play Store)

Create the key once and keep it somewhere safe. If it's lost, you can't publish updates
under the same listing without asking Google to reset it.

```bash
keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias upload
```

Then create `android/key.properties`:

```properties
storePassword=<the password you chose>
keyPassword=<the password you chose>
keyAlias=upload
storeFile=../upload-keystore.jks
```

`storeFile` is relative to `android/app`. Both files are git-ignored. Never commit them
or send them to anyone.

## App icon and splash screen

The icon and splash are vector drawables in `android/app/src/main/res`
(`drawable/ic_launcher_*.xml`, `drawable/splash_*.xml`, `mipmap-anydpi-v26/`), so they
stay sharp at every size. Android 13 and later can also show the plain themed icon.
The PNG icons are for Android 7 and older. After changing the logo, redraw them with:

```bash
flutter test tool/render_launcher_icons_test.dart
```

## How it's put together

| Folder | What's in it |
|---|---|
| `lib/models` | Data types, mirroring `src/types` on the website |
| `lib/services/contracts.dart` | What every screen may ask for, mirroring `src/services/contracts.ts` |
| `lib/services/mock` | The in-memory demo behind those contracts |
| `lib/services/services.dart` | The one place that picks the implementation (the backend swap point) |
| `lib/state` | Who is signed in, and whether they're renting or owning |
| `lib/router` | Every path (`routes.dart`) and the two sets of tabs (`router.dart`) |
| `lib/theme` | Colours and text styles, from `src/index.css` |
| `lib/widgets`, `lib/screens` | Shared pieces and the screens |
| `lib/content` | Longer help text, such as the questions and answers |
| `tool` | Fixture export and the icon renderer |
| `assets/demo` | Demo data exported from the website |

Admin tools stay on the website, so the app has renting and owner tabs only.

## Demo data

`assets/demo/*.json` and `assets/images/properties` are copied from the website. After
changing the website's fixtures, run this from the repository root:

```bash
node mobile/tool/export_fixtures.mjs
```

Dates are stored as they were at export and moved forward when the app opens, so
"2 h ago" stays true.

## Credits

- Listing photos: Wikimedia Commons, credited in `assets/images/properties/CREDITS.md`
  and in the app wherever a photo appears.
- DM Sans: SIL Open Font License, `assets/fonts/OFL.txt`.
- Icons: Lucide (ISC licence).
