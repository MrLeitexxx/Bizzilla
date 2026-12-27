# Bizzilla

Turns photos into cross stitch patterns, on Windows and Android. Works offline.

*Bizzilla* is Maltese for lace. The app is a modern remake of [Cstitch](https://github.com/kleintom/Cstitch) by Tom Klein.

[Website](https://mrleitexxx.github.io/Bizzilla-site/) · [Help](https://mrleitexxx.github.io/Bizzilla-site/help.html) · [Privacy policy](https://mrleitexxx.github.io/Bizzilla-site/privacy.html)

[**Download**](https://github.com/MrLeitexxx/Bizzilla/releases/latest)

You can turn a photo into a pattern, edit it, and save it as a PDF to print or to use in other apps. It also opens projects from Cstitch. The code also builds on Linux, but the app is not tested or released there yet. See the [development plan](docs/DEVELOPMENT_PLAN.md).

## Building

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50.3 or later, with the tools for the system you build for.

```
flutter pub get
cd apps/bizzilla
flutter run
```

The backup to Google Drive is hidden for now. It needs [values from Google](docs/GOOGLE_SETUP.md).

Before sending a change, run these from the main folder:

```
dart format .
flutter analyze
dart test packages/stitch_engine packages/bizzilla_format
cd apps/bizzilla
flutter test
```

## Translating

The app speaks English and Italian. To add a language, copy `apps/bizzilla/lib/l10n/app_en.arb`, translate the texts, and add the language to the list in `home_screen.dart`.

## Structure

| Folder | Contents |
|---|---|
| `apps/bizzilla` | The app |
| `packages/stitch_engine` | Colour choice, matching, squaring and editing |
| `packages/bizzilla_format` | Reads and writes [`.bizzilla` files](docs/BIZZILLA_FORMAT.md), reads Cstitch projects, and reads and writes OXS |
| `data/threads` | [Thread lists](data/threads/README.md): DMC, Anchor, Madeira and Cosmo |
| `branding`, `website` | Icon, store pictures and website |
| `tool/symbols` | Builds the font with the pattern symbols |
| `docs` | Plan and [file format research](docs/FILE_FORMATS.md) |

## Licence

GNU General Public License, version 3 or later. See [LICENSE](LICENSE) and [CREDITS.md](CREDITS.md).
