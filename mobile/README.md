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
