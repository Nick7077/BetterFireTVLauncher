# Quick Launcher for Fire TV

[![Build](https://github.com/Nick7077/BetterFireTVLauncher/actions/workflows/build.yml/badge.svg)](https://github.com/Nick7077/BetterFireTVLauncher/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/Nick7077/BetterFireTVLauncher?label=download)](https://github.com/Nick7077/BetterFireTVLauncher/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**A fast, clean, ad-free home screen for Fire TV.** Press Home and get your apps and HDMI inputs,
not a wall of sponsored rows.

Built and tested on a 4K Insignia Fire TV smart TV (Fire OS 8). It should also work on other
Fire TV devices running Fire OS 7 or 8.

## Why you might like it

- **No ads, no sponsored content.** Just the apps you installed.
- **Your favorites up front.** Star the apps you use, put them in any order, and the row fills up
  with your most-used apps on its own.
- **HDMI inputs one click away.** On Fire TV smart TVs, each connected input gets its own card
  and opens straight into a full-screen player.
- **Looks good without effort.** Apps with no TV banner get a card built from their logo and
  brand color, and the background glows in the color of whatever you're pointing at.
- **The Home button goes here.** A small helper service sends the remote's Home button to Quick
  Launcher instead of Amazon's screen. Hold Home to open Settings.
- **Hide what you don't use.** Press the Menu (≡) button, or hold Select, on any card to
  favorite, reorder, hide, or open app info.
- **Private.** The app has no internet permission, so it can't send anything anywhere.

## Install

You'll do three things: let your TV install apps from outside the Appstore, install Quick
Launcher, and point the Home button at it. Pick whichever install path suits you.

### Step 1: Prepare your Fire TV

1. Open **Settings > My Fire TV > About**, highlight your TV's name, and press **Select seven
   times** until it says you're a developer.
2. Go back to **Settings > My Fire TV > Developer options** and turn on **ADB debugging**.
3. Write down your TV's IP address from **Settings > My Fire TV > About > Network**. You'll need it
   if you use a computer.

### Step 2, option A: Install on the TV itself (no computer)

1. Install the free **Downloader** app from the Amazon Appstore.
2. In **Settings > My Fire TV > Developer options > Install unknown apps**, turn on **Downloader**.
3. Open Downloader and enter this address:

   ```
   https://github.com/Nick7077/BetterFireTVLauncher/releases/latest/download/QuickLauncher.apk
   ```

4. Choose **Install**, then **Open**.

Now set up the Home button. Open **Settings > Accessibility** and look for **Quick Launcher home
button**. If it's there, turn it on and you're done. Many Fire TVs don't list outside apps in that
menu. If yours doesn't, follow option B once from a computer: it reinstalls the same app and
turns the Home button on for you.

Until the Home button is set up, you can open Quick Launcher from **Your Apps & Channels**, and
it shows a tip at the top of the screen.

### Step 2, option B: Install from a computer (Windows, macOS or Linux)

This installs the app and sets up the Home button in one go.

1. Install ADB (Android's device tool):
   - **Windows:** download [Platform Tools](https://developer.android.com/tools/releases/platform-tools),
     unzip it, and add the folder to your PATH.
   - **macOS:** `brew install android-platform-tools`
   - **Linux:** `sudo apt install adb` (Debian/Ubuntu) or `sudo dnf install android-tools` (Fedora)
2. Download this repository (green **Code** button > **Download ZIP**) and unzip it, or `git clone` it.
3. Download `QuickLauncher.apk` from the [latest release](https://github.com/Nick7077/BetterFireTVLauncher/releases/latest)
   into that folder.
4. Open a terminal in the folder and run:

   ```powershell
   # Windows (PowerShell)
   .\deploy.ps1 -Tv 192.168.1.50 -Apk QuickLauncher.apk
   ```

   ```bash
   # macOS / Linux
   ./deploy.sh --tv 192.168.1.50 --apk QuickLauncher.apk
   ```

   Use your own TV's IP address. The first time, your TV asks whether to allow this computer:
   tick **Always allow** and choose **OK**, then run the command again.

The script remembers your TV's address, so next time you can leave it out. Leave out the APK too
and it builds the app from source instead (see [Build from source](#build-from-source)).

## Using it

| Remote button | What it does |
| --- | --- |
| **Home** | Opens Quick Launcher. Pressing it again jumps back to the top. |
| **Hold Home** | Opens Fire TV Settings |
| **Menu (≡)** or **hold Select** | Options for the highlighted app: favorite, move, hide, app info |
| **Back** | Closes the options panel or leaves the hidden-apps view |

To see hidden apps again, open the options on any app and choose **Show hidden apps**.

## Updating

Install the new APK the same way you installed the first one (Downloader with the same address,
or the deploy script). Your favorites and hidden apps are kept.

An update can switch the Home-button helper off. The deploy script turns it back on for you. If
you updated with Downloader and Home goes to Amazon's screen again, Quick Launcher shows a tip;
see [Troubleshooting](#troubleshooting).

## Uninstall and go back to Amazon's home screen

From a computer:

```powershell
.\deploy.ps1 -Uninstall      # Windows
```

```bash
./deploy.sh --uninstall      # macOS / Linux
```

Or on the TV: **Settings > Applications > Manage Installed Applications > Quick Launcher >
Uninstall**. The Home button goes back to Amazon's screen as soon as the app is gone.

## Troubleshooting

**The Home button still opens Amazon's screen.**
The helper service is off. This happens after some updates and on a first install with
Downloader. Run the deploy script again, or turn on **Quick Launcher home button** in **Settings >
Accessibility** if your TV lists it. You can also run these two commands from a computer:

```bash
adb shell settings put secure enabled_accessibility_services com.nick.tvlauncher/com.nick.tvlauncher.HomeWatcherService
adb shell settings put secure accessibility_enabled 1
```

(This replaces any other accessibility services you had on. The deploy scripts keep them.)

**The script says the TV hasn't allowed this computer, or `adb devices` shows "unauthorized".**
Look at the TV: a prompt asks to allow USB debugging. Tick **Always allow from this computer**
and choose **OK**. If you missed it, turn **ADB debugging** off and on again.

**The script can't reach the TV.**
Check that the TV and computer are on the same network, the IP address is current, and ADB
debugging is on.

**Install fails with `INSTALL_FAILED_UPDATE_INCOMPATIBLE`.**
The copy on your TV was signed differently (for example, built on another computer). Uninstall it
first with `--uninstall` / `-Uninstall`, then install again. Your favorites will reset.

**No Inputs row.**
Inputs only appear on Fire TV smart TVs with HDMI ports, and only for inputs that have something
connected. Streaming sticks and cubes don't have inputs.

**Holding Home opens full Settings, not the quick-settings panel.**
That's expected: Amazon's quick-settings panel can only be opened by Amazon's own apps.

## How the Home button works

![The Home button goes to a small accessibility service, which opens Quick Launcher and skips Amazon's home screen](docs/how-it-works.svg)

Fire OS ignores third-party home screens, so Quick Launcher uses an accessibility service. It
watches for exactly two things: the Home key, and Amazon's home screen coming to the front. When
either happens, it opens Quick Launcher instead. It can't read what's on screen, it ignores every
other key, and it never logs key presses.

## Build from source

You need **JDK 17** and the **Android SDK** (platform 35). [Android Studio](https://developer.android.com/studio)
includes both.

```bash
./gradlew assembleDebug
# APK: app/build/outputs/apk/debug/app-debug.apk
```

Or build and install on your TV in one step with `./deploy.sh --tv <ip>` (macOS/Linux) or
`.\deploy.ps1 -Tv <ip>` (Windows). See [CONTRIBUTING.md](CONTRIBUTING.md) for more.

## Versions

- `v1-grid`: the original simple grid launcher
- `v2-modern`: redesigned home with sections, colored cards and the options panel
- `v1.0.0` and later: published releases, see [Releases](https://github.com/Nick7077/BetterFireTVLauncher/releases)

## License

Quick Launcher is open source under the [MIT License](LICENSE). You're free to use, change and
share it.
