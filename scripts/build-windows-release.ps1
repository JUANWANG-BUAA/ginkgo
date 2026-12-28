param(
  [string]$OutDir = '',
  [switch]$VerifyInstaller
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new()

$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if ([string]::IsNullOrWhiteSpace($OutDir)) {
  $OutDir = Join-Path $root 'artifacts\local\windows-release'
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$pubspecLine = Get-Content -LiteralPath (Join-Path $root 'flutter\pubspec.yaml') |
  Where-Object { $_ -match '^version:' } | Select-Object -First 1
if (-not $pubspecLine) { throw 'Cannot read version from flutter/pubspec.yaml' }
$version = (($pubspecLine -replace '^version:\s*', '') -replace '\+.*$', '').Trim()
Write-Host "Building Ginkgo Windows x64 Release: $version"

Push-Location (Join-Path $root 'flutter')
try {
  $ErrorActionPreference = 'Continue'
  & flutter.bat build windows --release --no-pub --target lib/main.dart "--dart-define=GINKGO_RELEASE_VERSION=$version"
  if ($LASTEXITCODE -ne 0) { throw "flutter build windows --release failed ($LASTEXITCODE)" }
} finally {
  Pop-Location
}
$ErrorActionPreference = 'Stop'

$bundle = (Resolve-Path (Join-Path $root 'flutter\build\windows\x64\runner\Release')).Path
Copy-Item -LiteralPath (Join-Path $root 'LICENSE') -Destination $bundle -Force
& rustc --edition=2024 -O (Join-Path $root 'packaging\updater\main.rs') -o (Join-Path $bundle 'ginkgo_updater.exe')
if ($LASTEXITCODE -ne 0) { throw 'Could not build the desktop updater.' }
# MSVC writes the helper's symbols beside the executable, even with -O.
# The Beta.18 portable updater rejects all unrecognised top-level files.
$symbols = Join-Path $bundle 'ginkgo_updater.pdb'
if (Test-Path -LiteralPath $symbols -PathType Leaf) {
  Remove-Item -LiteralPath $symbols -Force
}
$requiredFiles = @('file_selector_windows_plugin.dll', 'url_launcher_windows_plugin.dll', 'ginkgo_updater.exe', 'LICENSE', 'ginkgo_mirror.exe', 'ginkgo_flutter_bridge.dll', 'flutter_windows.dll', 'data\icudtl.dat', 'data\flutter_assets\AssetManifest.bin', 'data\app.so')
foreach ($relative in $requiredFiles) {
  if (-not (Test-Path -LiteralPath (Join-Path $bundle $relative) -PathType Leaf)) {
    throw "Missing Windows release asset: $relative"
  }
}

$isccCandidates = @(
  (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
  (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe')
)
$iscc = $isccCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $iscc) { throw 'Inno Setup 6 (ISCC.exe) was not found' }

Push-Location $root
try {
  $ErrorActionPreference = 'Continue'
  & $iscc "/DAppVersion=$version" "/DBundleDir=$bundle" 'packaging\windows\Ginkgo.iss'
  if ($LASTEXITCODE -ne 0) { throw "Inno Setup failed ($LASTEXITCODE)" }
} finally {
  Pop-Location
}
$ErrorActionPreference = 'Stop'

$installerName = "Ginkgo-$version-windows-x64-setup.exe"
$builtInstaller = Join-Path $root "dist\$installerName"
if (-not (Test-Path -LiteralPath $builtInstaller -PathType Leaf)) {
  throw "Missing compiled installer: $builtInstaller"
}
$destInstaller = Join-Path $OutDir $installerName
Copy-Item -LiteralPath $builtInstaller -Destination $destInstaller -Force

if ($VerifyInstaller) {
  $installDir = Join-Path ([System.IO.Path]::GetTempPath()) "GinkgoInstallVerify-$PID"
  Remove-Item -LiteralPath $installDir -Recurse -Force -ErrorAction SilentlyContinue
  $installArgs = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', ('/DIR="{0}"' -f $installDir))
  $proc = Start-Process -FilePath $destInstaller -ArgumentList $installArgs -Wait -PassThru
  if ($proc.ExitCode -ne 0) { throw "Installer verification failed ($($proc.ExitCode))" }
  $missing = @($requiredFiles | Where-Object {
    -not (Test-Path -LiteralPath (Join-Path $installDir $_) -PathType Leaf)
  })
  $uninstaller = Join-Path $installDir 'unins000.exe'
  $uproc = Start-Process -FilePath $uninstaller -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') -Wait -PassThru
  if ($uproc.ExitCode -ne 0) { throw "Uninstaller verification failed ($($uproc.ExitCode))" }
  Remove-Item -LiteralPath $installDir -Recurse -Force -ErrorAction SilentlyContinue
  if ($missing.Count) { throw "Missing installed files: $missing" }
  Write-Host 'Verified installer silent install & uninstall round-trip.'
}

$zipName = "Ginkgo-$version-windows-x64.zip"
$destZip = Join-Path $OutDir $zipName
Remove-Item -LiteralPath $destZip -ErrorAction SilentlyContinue
Compress-Archive -Path (Join-Path $bundle '*') -DestinationPath $destZip -CompressionLevel Optimal

Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::OpenRead($destZip)
try {
  $paths = @($archive.Entries | ForEach-Object { $_.FullName.Replace('/', '\') })
  $allowedRoots = @($requiredFiles | ForEach-Object { $_.Split('\')[0] })
  foreach ($entry in $paths) {
    if ($allowedRoots -cnotcontains $entry.Split('\')[0]) {
      throw "Portable updater would reject unexpected ZIP entry: $entry"
    }
  }
  foreach ($relative in $requiredFiles) {
    if ($paths -notcontains $relative) { throw "Missing portable ZIP file: $relative" }
  }
  if ($archive.Entries.Count -lt 10) {
    throw "Windows release ZIP has too few entries: $($archive.Entries.Count)"
  }
} finally {
  $archive.Dispose()
}

$exeHash = (Get-FileHash -LiteralPath $destInstaller -Algorithm SHA256).Hash.ToLowerInvariant()
$zipHash = (Get-FileHash -LiteralPath $destZip -Algorithm SHA256).Hash.ToLowerInvariant()
@(
  "$exeHash  $installerName"
  "$zipHash  $zipName"
) | Set-Content -LiteralPath (Join-Path $OutDir 'windows-checksums.txt') -Encoding ascii
Get-Content -LiteralPath (Join-Path $OutDir 'windows-checksums.txt')
Write-Host "Successfully built Windows release artifacts in $OutDir"
