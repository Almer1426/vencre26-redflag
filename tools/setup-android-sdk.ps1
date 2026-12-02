<#
.SYNOPSIS
  Install the Android SDK components Godot 4.7.2 needs to export RedFlag (APK/AAB).

.DESCRIPTION
  Versions follow the Godot 4.7.2 Android build template (android_source.zip -> config.gradle):
  compileSdk/targetSdk 36, build-tools 36.1.0, NDK 29.0.14206865.
  The default SDK root is the path Godot's editor settings already point to.
  Running this script accepts the Android SDK license terms.

  Command-line tools 23+ ship the new `android` CLI (sdkmanager is deprecated and forwards to it).
  Package ids use slashes there, e.g. `build-tools/36.1.0` instead of `build-tools;36.1.0`.
#>
param(
    [string]$SdkRoot = (Join-Path $env:LOCALAPPDATA 'Android\Sdk')
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$toolsZipName = 'commandlinetools-win-16111833_latest.zip'
$toolsSha1 = '57d04f2d75eb8e8fffc5000a987e5de4b5a63e9d'
$packages = @(
    'platform-tools',
    'build-tools/36.1.0',
    'platforms/android-36',
    'ndk/29.0.14206865',
    'cmake/3.10.2.4988404',
    'cmdline-tools/latest'
)

$latestDir = Join-Path $SdkRoot 'cmdline-tools\latest'
$bootstrapDir = Join-Path $SdkRoot 'cmdline-tools\bootstrap'

function Get-AndroidCli {
    foreach ($dir in @($latestDir, $bootstrapDir)) {
        $exe = Join-Path $dir 'bin\android.exe'
        if (Test-Path $exe) { return $exe }
    }
    return $null
}

$androidCli = Get-AndroidCli
if (-not $androidCli) {
    # The standalone zip has no package metadata, so it only serves as a bootstrap
    # that installs the real 'cmdline-tools/latest' package.
    New-Item -ItemType Directory -Force -Path (Join-Path $SdkRoot 'cmdline-tools') | Out-Null
    $zip = Join-Path $env:TEMP $toolsZipName
    Write-Host "Downloading $toolsZipName ..."
    Invoke-WebRequest -UseBasicParsing -Uri "https://dl.google.com/android/repository/$toolsZipName" -OutFile $zip
    $actualSha1 = (Get-FileHash -Algorithm SHA1 -LiteralPath $zip).Hash.ToLower()
    if ($actualSha1 -ne $toolsSha1) {
        throw "Checksum mismatch for ${toolsZipName}: got $actualSha1"
    }
    $staging = Join-Path $env:TEMP 'android-cmdline-tools-staging'
    if (Test-Path $staging) { Remove-Item -Recurse -Force $staging }
    Write-Host 'Extracting command-line tools ...'
    Expand-Archive -LiteralPath $zip -DestinationPath $staging
    Move-Item -LiteralPath (Join-Path $staging 'cmdline-tools') -Destination $bootstrapDir
    Remove-Item -Force $zip
    Remove-Item -Recurse -Force $staging
    $androidCli = Join-Path $bootstrapDir 'bin\android.exe'
}

$answers = ('y' + [Environment]::NewLine) * 30
foreach ($package in $packages) {
    Write-Host "=== Installing $package"
    $answers | & $androidCli "--sdk=$SdkRoot" sdk install $package 2>&1 |
        Where-Object { $_ -notmatch '\[[#.]+\]\s+\d+%' } | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "Installing $package failed (exit code $LASTEXITCODE)" }
}

if ((Test-Path (Join-Path $latestDir 'bin')) -and (Test-Path $bootstrapDir)) {
    Remove-Item -Recurse -Force $bootstrapDir
}

& (Get-AndroidCli) "--sdk=$SdkRoot" sdk list 2>&1 | Out-Host
Write-Host 'ANDROID SDK SETUP DONE'
