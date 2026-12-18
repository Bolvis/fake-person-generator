# Builds the Windows release: an Inno Setup installer and a portable zip.
# Usage: powershell -ExecutionPolicy Bypass -File tool\release_windows.ps1
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

$version = (Select-String -Path pubspec.yaml -Pattern '^version:\s*([^+\s]+)').
  Matches[0].Groups[1].Value
$release = 'build\windows\x64\runner\Release'
$out = 'build\release'

flutter build windows --release
if ($LASTEXITCODE -ne 0) { throw 'flutter build windows failed' }

# Ship the Visual C++ runtime next to the exe (app-local deployment), so the
# app runs on machines without the redistributable installed.
foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
  Copy-Item (Join-Path $env:SystemRoot "System32\$dll") $release -Force
}

New-Item -ItemType Directory -Force $out | Out-Null
$zip = "$out\fake-person-generator-v$version-windows-x64-portable.zip"
Compress-Archive -Force -Path "$release\*" -DestinationPath $zip

$iscc = @(
  "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe",
  "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
  "$env:ProgramFiles\Inno Setup 6\ISCC.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) {
  throw 'Inno Setup 6 not found: winget install JRSoftware.InnoSetup'
}
& $iscc /Q "/DAppVersion=$version" `
  "/DSourceDir=$(Resolve-Path $release)" `
  "/DOutputDir=$(Join-Path (Get-Location) $out)" `
  windows\installer\setup.iss
if ($LASTEXITCODE -ne 0) { throw 'Inno Setup compile failed' }

Get-ChildItem $out -Filter "*v$version-windows*"
