<#
.SYNOPSIS
  Installs Quick Launcher on a Fire TV over ADB and turns on the Home-button service.

.EXAMPLE
  .\deploy.ps1 -Tv 192.168.1.50                           # build from source, install, set up Home button
.EXAMPLE
  .\deploy.ps1 -Tv 192.168.1.50 -Apk QuickLauncher.apk    # install a downloaded APK, no build needed
.EXAMPLE
  .\deploy.ps1 -Uninstall                                 # give Home back to Amazon and remove the app

.NOTES
  The TV address is remembered in .tv-address (not committed), so next time .\deploy.ps1 is enough.
  You can also set $env:FIRETV_ADDRESS.
#>
param(
    [string]$Tv,
    [string]$Apk,
    [switch]$Uninstall,
    [switch]$NoService
)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$package = "com.nick.tvlauncher"
$service = "$package/$package.HomeWatcherService"
$addressFile = Join-Path $PSScriptRoot ".tv-address"

# --- TV address: argument, then environment, then the remembered one, then ask. ---
if (-not $Tv) { $Tv = $env:FIRETV_ADDRESS }
if (-not $Tv -and (Test-Path $addressFile)) { $Tv = (Get-Content $addressFile -Raw).Trim() }
if (-not $Tv) {
    Write-Host "Find your TV's IP address in Settings > My Fire TV > About > Network."
    $Tv = Read-Host "Fire TV IP address"
}
if (-not $Tv) { throw "No TV address given." }
if ($Tv -notmatch ':\d+$') { $Tv = "${Tv}:5555" }
Set-Content -Path $addressFile -Value $Tv -NoNewline

# --- Find adb: PATH first, then the usual Android SDK locations. ---
$adb = (Get-Command adb -ErrorAction SilentlyContinue).Source
if (-not $adb) {
    foreach ($sdk in @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, "$env:LOCALAPPDATA\Android\Sdk")) {
        if ($sdk -and (Test-Path "$sdk\platform-tools\adb.exe")) { $adb = "$sdk\platform-tools\adb.exe"; break }
    }
}
if (-not $adb) {
    throw "adb not found. Install Android Platform Tools (https://developer.android.com/tools/releases/platform-tools) and add it to PATH."
}

# Runs adb and returns its output as one string. Windows PowerShell turns a native
# program's stderr into errors, so errors are relaxed just for this call.
function Adb {
    $saved = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try { "$(& $adb @args 2>&1)".Trim() } finally { $ErrorActionPreference = $saved }
}

Write-Host "Connecting to $Tv ..."
$connect = Adb connect $Tv
if ($connect -match 'failed|cannot|refused|unable') {
    throw "Could not reach $Tv. Check that the TV is on, on the same network, and has ADB debugging on. ($connect)"
}
$state = Adb -s $Tv get-state
if ($state -ne 'device') {
    throw "The TV has not allowed this computer yet. On the TV, tick 'Always allow from this computer' and choose OK, then run this again. ($state)"
}

$current = Adb -s $Tv shell settings get secure enabled_accessibility_services
$others = @($current -split ':' | Where-Object { $_ -and $_ -ne 'null' -and $_ -ne $service })
$without = if ($others.Count) { $others -join ':' } else { 'null' }

if ($Uninstall) {
    # Turn off only our service so any other accessibility services keep working.
    if ($others.Count) {
        Adb -s $Tv shell settings put secure enabled_accessibility_services $without | Out-Null
    } else {
        Adb -s $Tv shell settings delete secure enabled_accessibility_services | Out-Null
    }
    Write-Host (Adb -s $Tv uninstall $package)
    Write-Host "Quick Launcher removed. The Home button opens Amazon's home screen again."
    exit 0
}

# --- Build (unless an APK was given) and install. ---
if (-not $Apk) {
    if (-not $env:JAVA_HOME) {
        $jdk = @(
            (Get-ChildItem "C:\Program Files\Microsoft" -Directory -Filter "jdk-17*" -ErrorAction SilentlyContinue | Select-Object -First 1),
            (Get-Item "C:\Program Files\Android\Android Studio\jbr" -ErrorAction SilentlyContinue)
        ) | Where-Object { $_ } | Select-Object -First 1
        if ($jdk) { $env:JAVA_HOME = $jdk.FullName }
    }
    Write-Host "Building ..."
    .\gradlew.bat assembleDebug -q --console=plain
    if ($LASTEXITCODE -ne 0) { throw "Build failed" }
    $Apk = "app\build\outputs\apk\debug\app-debug.apk"
}
if (-not (Test-Path $Apk)) { throw "APK not found: $Apk" }

Write-Host "Installing $Apk ..."
$install = Adb -s $Tv install -r $Apk
if ($install -notmatch 'Success') {
    if ($install -match 'UPDATE_INCOMPATIBLE') {
        throw "This build is signed differently from the copy on the TV. Run .\deploy.ps1 -Uninstall first (favorites and hidden apps reset), then try again."
    }
    throw "Install failed: $install"
}

if (-not $NoService) {
    # Reinstalling unbinds the accessibility service; toggling the setting rebinds it.
    # Other enabled services are kept so deploying never turns off the user's own.
    Adb -s $Tv shell settings put secure enabled_accessibility_services $without | Out-Null
    Adb -s $Tv shell settings put secure enabled_accessibility_services (@($others) + $service -join ':') | Out-Null
    Adb -s $Tv shell settings put secure accessibility_enabled 1 | Out-Null
}
Adb -s $Tv shell am start -n "$package/.LauncherActivity" | Out-Null
Write-Host "Done. Quick Launcher is on $Tv. Press Home on the remote to try it."
