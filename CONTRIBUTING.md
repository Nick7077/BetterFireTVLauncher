# Contributing

Thanks for helping make Quick Launcher better. Bug reports, ideas and pull requests are all welcome.

## Reporting a problem

Open an issue with the **Bug report** form. Your Fire TV model and Fire OS version matter a lot,
because Amazon's home screen and settings differ between devices.

## Working on the code

You need **JDK 17** and the **Android SDK** (platform 35). Android Studio includes both: open the
project folder and it will set everything up.

```bash
./gradlew assembleDebug           # build app/build/outputs/apk/debug/app-debug.apk
./deploy.sh --tv 192.168.1.50     # build, install on a TV and turn on the Home button (macOS/Linux)
.\deploy.ps1 -Tv 192.168.1.50     # the same on Windows
```

Useful while testing on a TV:

```bash
adb logcat -s HomeWatcher InputPlayer              # Home-button service and HDMI player logs
adb exec-out screencap -p > home.png      # grab a screenshot of the TV
```

To refresh the README pictures, run `./scripts/capture-screenshots.sh`. It walks through the home
screen with remote key presses and saves screenshots and a short clip in `docs/screenshots/`.

Please keep changes small and focused, test them on a real Fire TV when you can, and say in the
pull request which device and Fire OS version you tried.

## How the code is laid out

| File | What it does |
| --- | --- |
| `LauncherActivity` | The home screen, options panel and background glow |
| `HomeAdapter`, `RowAdapter`, `CardHolder` | The rows, grid and cards |
| `AppRepository` | Finds apps and HDMI inputs, stores favorites, hidden apps and launch counts |
| `HomeWatcherService` | Accessibility service that sends the Home button to Quick Launcher |
| `InputPlayerActivity` | Full-screen player for HDMI inputs |
| `Colors` | Picks a brand color from each app's logo |

## Publishing a release (maintainers)

Releases are built by GitHub Actions when a version tag is pushed:

```bash
git tag v1.0.0
git push origin v1.0.0
```

The workflow builds a signed release APK and attaches it to a new GitHub release as both
`QuickLauncher.apk` (same name every time, so the "latest" download link never changes) and
`QuickLauncher-1.0.0.apk`.

Every release must be signed with the **same key**, or people have to uninstall before each
update. One-time setup:

1. Create a key and keep a backup of it somewhere safe. Losing it means users must reinstall.

   ```bash
   keytool -genkeypair -v -keystore quicklauncher-release.jks -alias quicklauncher \
     -keyalg RSA -keysize 4096 -validity 10000
   ```

2. In the GitHub repo, open **Settings > Secrets and variables > Actions** and add:

   | Secret | Value |
   | --- | --- |
   | `QL_KEYSTORE_BASE64` | output of `base64 -w0 quicklauncher-release.jks` (macOS: `base64 -i quicklauncher-release.jks`) |
   | `QL_KEYSTORE_PASSWORD` | the keystore password |
   | `QL_KEY_ALIAS` | `quicklauncher` |
   | `QL_KEY_PASSWORD` | the key password |

To build a signed release on your own computer, create `keystore.properties` in the project folder
(it is ignored by git):

```properties
storeFile=quicklauncher-release.jks
storePassword=...
keyAlias=quicklauncher
keyPassword=...
```

Then run `./gradlew assembleRelease -PversionName=1.0.0`.
