<#
.SYNOPSIS
  Builds RedFlag for Android: build\redflag.aab (Google Play) and build\redflag.apk (test phone).

.DESCRIPTION
  Release-signed with the upload key in %USERPROFILE%\.redflag-signing (see credentials.txt there).
  The key never lives in the project: it is passed to Godot through environment variables.
  Gradle builds in %USERPROFILE%\.redflag-build so build output stays out of the synced folder.
  Requires the Android SDK from tools\setup-android-sdk.ps1.
#>
param(
    [ValidateSet('aab', 'apk', 'both')] [string]$Target = 'both',
    [string]$Godot = 'C:\Users\almer\Godot\Godot_v4.7.2-stable_win64_console.exe'
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$credentialsFile = Join-Path $env:USERPROFILE '.redflag-signing\credentials.txt'
$gradleDir = Join-Path $env:USERPROFILE '.redflag-build\android'

if (-not (Test-Path $credentialsFile)) { throw "Signing credentials not found: $credentialsFile" }
$credentials = @{}
foreach ($line in Get-Content -LiteralPath $credentialsFile) {
    if ($line -match '^\s*([a-z]+)=(.*)$') { $credentials[$Matches[1]] = $Matches[2] }
}
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $credentials.keystore
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $credentials.alias
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $credentials.password
# No lingering Gradle/Kotlin daemons: they would outlive the build and hold its output open.
$env:GRADLE_OPTS = '-Dorg.gradle.daemon=false -Dkotlin.compiler.execution.strategy=in-process'

New-Item -ItemType Directory -Force (Join-Path $project 'build') | Out-Null
$jobs = @()
if ($Target -in 'aab', 'both') { $jobs += , @('Android AAB', 'build\redflag.aab') }
if ($Target -in 'apk', 'both') { $jobs += , @('Android APK', 'build\redflag.apk') }

foreach ($job in $jobs) {
    $output = Join-Path $project $job[1]
    if (Test-Path $output) { Remove-Item -LiteralPath $output }
    $exportArgs = @('--headless', '--path', "`"$project`"")
    if (-not (Test-Path (Join-Path $gradleDir 'build.gradle'))) {
        # First build: copy Godot's Android build template into the Gradle directory.
        $exportArgs += '--install-android-build-template'
    }
    $exportArgs += @('--export-release', "`"$($job[0])`"", "`"$output`"")
    $log = Join-Path $project "build\export-$($job[0] -replace '\W', '-').log"
    Write-Host "=== Exporting $($job[0]) -> $output (log: $log)"
    # Wait for Godot itself only, never for helper processes it may have spawned.
    $process = Start-Process -FilePath $Godot -ArgumentList $exportArgs -NoNewWindow -PassThru `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err"
    $null = $process.Handle  # cache the handle, or ExitCode stays empty in Windows PowerShell
    $process.WaitForExit()
    $exitCode = $process.ExitCode
    if ($exitCode -ne 0 -or -not (Test-Path $output)) {
        Get-Content -LiteralPath $log, "$log.err" -Tail 40 | Out-Host
        throw "Export of '$($job[0])' failed (exit code $exitCode)"
    }
    Write-Host ("=== Done: {0} ({1:N1} MB)" -f $output, ((Get-Item $output).Length / 1MB))
}
