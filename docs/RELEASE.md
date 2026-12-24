# Releasing Bizzilla

## Make a release

1. Raise the version in `apps/bizzilla/pubspec.yaml`, for example `1.0.1+4`. The number after `+` must go up every time, or Android refuses the update.
2. Run the checks in the [README](../README.md#building).
3. If the help changed, run `python tool/build_help.py`.
4. Run `pwsh tool/release.ps1`. Add `-Only Windows` or `-Only Android` to build one of them.
5. Publish a GitHub release with the tag `v<version>`, containing the installer and the APK.
6. Put the new version in the download links in `website/index.html`, and copy `website/` to [Bizzilla-site](https://github.com/MrLeitexxx/Bizzilla-site).

The files appear in `build/release/`:

| File | For |
|---|---|
| `Bizzilla-<version>-windows-setup.exe` | Windows 10 and 11, 64-bit. Installs for the current user, without administrator rights |
| `Bizzilla-<version>-android.apk` | Installing on Android directly |
| `Bizzilla-<version>-play-store.aab` | Uploading to Google Play. Can't be installed directly |

The script needs `config/google.json` ([GOOGLE_SETUP.md](GOOGLE_SETUP.md)), the release key below, Visual Studio with C++, and Inno Setup 6 (`winget install JRSoftware.InnoSetup`).

## The release key

The Android build needs `apps/bizzilla/android/key.properties` and the key it refers to. Git ignores both.

Fingerprint (SHA-1), which is not secret:
`59:75:44:D8:3F:8B:CA:4D:99:EF:29:50:97:11:AC:15:07:1E:2B:4F`

**Keep a copy of both files somewhere safe, such as a password manager.** Without them, nobody can update the installed app: people would have to uninstall it, which deletes their projects. Never publish them.

## Before the first release

- [x] The app has its own icon (`python branding/render.py` makes all sizes).
- [x] Name check on 23 December 2026: a web search found no app or trademark called Bizzilla. Two US trademarks for "Bizilla", for business software, have lapsed. This is not legal advice.
- [x] Contact address in the privacy policy.
- [x] Make the release key.
- [x] Back up the two key files.
- [x] Register its fingerprint with Google ([GOOGLE_SETUP.md](GOOGLE_SETUP.md#for-the-first-release)). Without it, backup fails in the released Android app.
- [x] Put the code in [Bizzilla](https://github.com/MrLeitexxx/Bizzilla).
- [x] Make that repository public before sharing the app. The licence requires that users can get the source.
- [x] Put the contents of `website/` in [Bizzilla-site](https://github.com/MrLeitexxx/Bizzilla-site), and turn on GitHub Pages there (**Settings → Pages → Deploy from a branch → main**). The address becomes https://mrleitexxx.github.io/Bizzilla-site/
- [x] About links to the website, privacy policy and source code. The licence requires that people can get the source.
- [x] In the Google console, fill in the home page (https://mrleitexxx.github.io/Bizzilla-site/) and privacy policy (https://mrleitexxx.github.io/Bizzilla-site/privacy.html), and publish the app. Until then only test users can sign in.
- [x] Try the release versions: a new project from photo to PDF, backup, and restoring on another device.
- [x] Backup and pinch zoom work on a real phone (24 December 2026).
- [x] The speed is good on a real phone.
- [x] Open an OXS file in another program.
- [x] A native speaker reads the Italian.
- [x] Someone stitches a small pattern from the PDF.
- [x] Set the version to 1.0.0.

## Android outside Google Play

Google is introducing [developer verification](https://developer.android.com/developer-verification): Android will make it harder to install or update apps from developers who haven't confirmed their identity and registered the app. Checked on 24 December 2026:

- Since 30 September 2026 it applies to certain app stores in Brazil, Indonesia, Singapore and Thailand. Installing an APK directly is not affected yet. In 2027 it is planned for all apps, worldwide.
- To register, use a verified Google Play Console account, or an Android Developer Console account ($25 once, with ID and proof of address). Neither requires publishing on Google Play. A free account without ID covers 50 devices.
- Registering needs the package name `com.leitex.bizzilla` and the SHA-256 fingerprint of the release key, which is not secret:
  `A1:E8:49:1C:3A:4D:6D:15:4D:9D:7C:3B:6F:5A:E5:F1:70:75:3F:03:07:6E:07:14:6D:33:F0:1A:F5:46:A7:07`
- Without registration, people must first go through Android's "advanced flow", which includes a restart and a one-day wait.

## Google Play

Optional. foilfolio's `docs/RELEASE.md` describes the steps, and the same developer account works for both. The pictures are in `branding/store/`. New personal accounts first need a closed test.

## Windows

The installer isn't signed, so Windows may warn about an unknown publisher (**More info → Run anyway**). A code-signing certificate avoids this, but costs money.
