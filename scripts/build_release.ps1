# Builds the release zip: release\NeedleCrew-<version>.zip
# Contains only what players need: the mod, the installer, README.txt, LICENSE.
# Run from the repository root:  powershell -ExecutionPolicy Bypass -File scripts\build_release.ps1
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$mp = Join-Path $root "mods\needle_party\mp.gd"
$m = [regex]::Match((Get-Content $mp -Raw), 'const VERSION := "([^"]+)"')
if (-not $m.Success) { throw "VERSION not found in $mp" }
$version = $m.Groups[1].Value

$out = Join-Path $root "release"
$stage = Join-Path $out "stage"
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force "$stage\mods", "$stage\installer" | Out-Null

Copy-Item (Join-Path $root "mods\needle_party") "$stage\mods\needle_party" -Recurse
# dev hooks only load files that are not shipped; make sure none slipped in
Get-ChildItem "$stage\mods\needle_party" -Filter "mp_probe*.gd" | Remove-Item
Get-ChildItem "$stage\mods\needle_party" -Filter "mp_selftest*.gd" | Remove-Item
# no binary ever ships (2026-11-16, owner: no DLL, Smart App Control blocks unsigned ones):
# the dev belt core in mods\needle_party\native stays out, and any other library too
if (Test-Path "$stage\mods\needle_party\native") { Remove-Item "$stage\mods\needle_party\native" -Recurse -Force }
Get-ChildItem "$stage\mods\needle_party" -Recurse -Include "*.dll", "*.so", "*.dylib", "*.exe", "*.np-orig" | Remove-Item -Force
# the test build's log reporter and its webhook address never go in a release
Get-ChildItem "$stage\mods\needle_party" -Filter "mp_report*.gd" | Remove-Item
Get-ChildItem "$stage\mods\needle_party" -Filter "report.cfg" | Remove-Item
# the test tool's remote control never goes in a release either
Get-ChildItem "$stage\mods\needle_party" -Filter "mp_control*.gd" | Remove-Item
Get-ChildItem "$stage\mods\needle_party" -Filter "ctl.cfg" | Remove-Item
# NEEDLE CREW sends no logs: no rig.dat, no mp_logs.gd, ever.
Get-ChildItem "$stage\mods\needle_party" -Recurse -Include "rig.dat", "mp_logs*.gd" | Remove-Item -Force
Copy-Item (Join-Path $root "installer\install.ps1") "$stage\installer\"
Copy-Item (Join-Path $root "install.bat"), (Join-Path $root "uninstall.bat") $stage
Copy-Item (Join-Path $root "LICENSE") "$stage\LICENSE.txt"
Copy-Item (Join-Path $root "docs\README.txt") "$stage\README.txt"

$zip = Join-Path $out "NeedleCrew-$version.zip"
if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive -Path "$stage\*" -DestinationPath $zip

# The same mod without installer scripts: Nexus quarantines .bat and .ps1 files
foreach ($p in @("$stage\installer", "$stage\install.bat", "$stage\uninstall.bat")) { Remove-Item $p -Recurse -Force }
$manual = @"
NEEDLE CREW $version - Find The Needle multiplayer mod. Based on NEEDLE PARTY by Luna and Lolfa.

EASY INSTALL (recommended): get the one-click installer here:
https://github.com/Xerionty/needle-crew/releases/latest

MANUAL INSTALL:
1. Close the game. Back up your saves.
2. Copy the "mods" folder into the game folder (next to FindTheNeedle.exe).
3. Open or create override.cfg in the game folder and add:

[autoload]

MPMod="*mods/needle_party/mp.gd"

[steam]

multiplayer_peer/max_channels=16

[debug]

settings/gdscript/always_track_call_stacks=true

4. Start the game from Steam, then NEEDLE CREW in the main menu.

Everyone needs the same version.
Unofficial mod, not affiliated with FindTheNeedleDev.
"@
Set-Content "$stage\README.txt" $manual -Encoding utf8
$manualZip = Join-Path $out "NeedleParty-$version-manual.zip"
if (Test-Path $manualZip) { Remove-Item $manualZip }
Compress-Archive -Path "$stage\*" -DestinationPath $manualZip
Remove-Item $stage -Recurse -Force
Write-Host "Built $zip and $manualZip"
