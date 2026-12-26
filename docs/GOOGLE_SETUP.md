# Registering Bizzilla with Google

The developer does this **once**. It is free and needs no payment card. People who use the app only choose their Google account.

**The backup is hidden for now** (26 December 2026), also with these values. To bring it back, see `offersBackup` in `apps/bizzilla/lib/backup/google_auth.dart`, and put it back in the help.

Without these steps the app works normally, but hides the backup to Google Drive.

Google sometimes moves or renames pages. Use the search bar in the Google Cloud console if something isn't where this guide says.

## 1. Create the project

1. Open <https://console.cloud.google.com> and sign in with the Google account that should own the app.
2. Open the project menu at the top and choose **New project**. Name it `Bizzilla` and create it.
3. Make sure `Bizzilla` is the selected project for all the steps below.

## 2. Turn on Google Drive

Open **APIs & Services → Library**, search for **Google Drive API** and choose **Enable**.

## 3. Describe the app

Open **Google Auth Platform** and choose **Get started**.

| Question | Answer |
|---|---|
| App name | `Bizzilla` |
| User support email | Your address. Users can see it when they sign in |
| Audience | **External** |
| Contact information | Your address |

## 4. Choose what the app may access

1. Open **Data Access → Add or remove scopes**.
2. Tick `https://www.googleapis.com/auth/drive.file`, and nothing else.
3. Choose **Update**, then **Save**.

This only gives access to files that Bizzilla itself created.

## 5. Add testers

Open **Audience**, leave the status on **Testing**, and under **Test users** add the Google accounts you will test with.

Until the app is published there, only those accounts can sign in, and each sign-in ends after 7 days.

## 6. Create three clients

Open **Clients → Create client** three times.

| Type | Name | Other fields |
|---|---|---|
| **Web application** | `Bizzilla Web` | Leave the rest empty. Android needs this client, although there is no website |
| **Android** | `Bizzilla Android (debug)` | Package name `com.leitex.bizzilla`, and the SHA-1 fingerprint of your debug key |
| **Desktop app** | `Bizzilla Windows` | None |

This shows the fingerprint. The password is `android`:

```
keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey
```

`keytool` comes with Android Studio, in `jbr\bin`.

For the desktop client, copy the **client secret** straight away, because Google may not show it again.

## 7. Fill in the values

Copy `config/google.example.json` to `config/google.json` and fill in three values. The Android client has none to copy: Google recognises the app by its package name and fingerprint.

| Key | Value |
|---|---|
| `GOOGLE_WEB_CLIENT_ID` | Client ID of `Bizzilla Web` |
| `GOOGLE_DESKTOP_CLIENT_ID` | Client ID of `Bizzilla Windows` |
| `GOOGLE_DESKTOP_CLIENT_SECRET` | Client secret of `Bizzilla Windows` |

Git ignores this file, so the values stay out of the repository. Every run and build needs it. From `apps/bizzilla`:

```
flutter run --dart-define-from-file=../../config/google.json
```

## For the first release

- **Release key:** release builds are signed with another key, and Google Play adds its own. Each needs its own **Android** client with the same package name and its own fingerprint. Otherwise signing in works in test builds but fails in the released app.
- **Publishing:** the **Branding** page needs a home page, and a privacy policy on the same domain. Then choose **Audience → Publish app**. This doesn't put the app in a store.

## Sources

- [Setup of the sign-in package on Android](https://github.com/flutter/packages/tree/main/packages/google_sign_in/google_sign_in_android)
- [Google Drive permissions](https://developers.google.com/workspace/drive/api/guides/api-specific-auth)
- [Sign-in for desktop apps](https://developers.google.com/identity/protocols/oauth2/native-app)
- [Testing and production status](https://support.google.com/cloud/answer/15549945)
