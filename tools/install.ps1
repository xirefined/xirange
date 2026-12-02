# Runs xirange's tests (in WSL, LuaJIT) and copies the addon into Ashita's addons folder (a folder of its own:
# ashita\addons\xirange), or Windower's (Windower\addons\xirange: the files windower\MANIFEST lists, and its DLL,
# built by dll\build.sh in WSL). The copies carry this checkout's build version (tools\xiver.py build: needs Python 3
# and git). Loading it is your step:
#   /addon load xirange      on Ashita (xihdui draws the distance in the Target window)
#   //lua load xirange       on Windower
#   tools\install.ps1 [-Ashita C:\Games\FFXI\ashita] [-AshitaOnly]
#   tools\install.ps1 -Windower C:\Games\FFXI\Windower      (Windower only; add -Ashita for both)
# The folders can be set in local.env (beside README.md; not committed): XR_ASHITA, and XR_WINDOWER. With XR_WINDOWER
# set, a plain run installs both loaders, from one run with one build and one version: two runs named the second's
# files with another version when a commit landed in between (ximap, 2026-12-01). -AshitaOnly: Ashita's alone.
param([string]$Ashita = '', [string]$Windower = '', [switch]$AshitaOnly)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$local = Join-Path $root 'local.env'
if (Test-Path $local) {                          # (its XR_ lines; the environment's own values win)
    foreach ($line in Get-Content $local) {
        if ($line -match '^\s*(XR_[A-Z_]+)\s*=\s*(.*?)\s*$' -and -not (Test-Path "env:$($Matches[1])")) {
            Set-Item "env:$($Matches[1])" $Matches[2]
        }
    }
}
if ($AshitaOnly -and $Windower -ne '') { throw '-AshitaOnly and -Windower: give one or the other' }
if (-not $Ashita) { $Ashita = $env:XR_ASHITA }
if (-not $Ashita) { $Ashita = 'C:\Games\FFXI\ashita' }
$both = $false                                   # (XR_WINDOWER and no -Windower: both loaders, from this one run)
if ($Windower -eq '' -and $env:XR_WINDOWER -and -not $AshitaOnly) { $Windower = $env:XR_WINDOWER; $both = $true }
# (this checkout's build: the release, or between releases the release and a fourth number from git (0.4.0.7), never
# committed: tools\xiver.py build. Read once, here: it names Windower's DLL and goes into every entry this run installs,
# both loaders' alike)
$version = "$(python -I (Join-Path $root 'tools\xiver.py') build)".Trim()
if ($LASTEXITCODE -or -not $version) { throw 'tools\xiver.py build failed (it needs Python 3 and git)' }
Push-Location "$root\tests"
try {
    foreach ($d in 'addon', 'windower') {
        foreach ($f in Get-ChildItem "..\$d\xirange\*.lua") {
            wsl -e luajit -e "assert(loadfile([[../$d/xirange/$($f.Name)]]))"
            if ($LASTEXITCODE) { throw "syntax error in $d\xirange\$($f.Name)" }
        }
    }
    foreach ($t in 'test_core.lua', 'test_share.lua', 'test_addon.lua', 'test_windower.lua', 'lua51_check.lua', 'test_xireport.lua') {
        wsl -e luajit $t
        if ($LASTEXITCODE) { throw "test failed (tests\$t)" }
    }
} finally { Pop-Location }
if ($Windower -eq '' -or $both -or $PSBoundParameters.ContainsKey('Ashita')) {
    $dest = Join-Path $Ashita 'addons\xirange'
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    Copy-Item "$root\addon\xirange\*.lua", "$root\addon\xirange\LICENSE-DistancePlus.txt" $dest -Force
    python -I (Join-Path $root 'tools\xiver.py') stamp $version (Join-Path $dest 'xirange.lua')   # (the copy's version: this build's)
    if ($LASTEXITCODE) { throw 'tools\xiver.py stamp failed' }
    "xirange $version installed in $dest"
}
if ($Windower -ne '') {
    $dest = Join-Path $Windower 'addons\xirange'
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    # (its DLL, by version: Windower keeps a loaded one until the game closes, so each build has a new name. It goes
    # first, so a DLL the game holds stops the run before any other file changes; the same bytes are left as they are,
    # as dll/build.sh makes the same bytes from the same code)
    Push-Location $root
    try { wsl bash dll/build.sh $version; if ($LASTEXITCODE) { throw 'dll/build.sh failed' } } finally { Pop-Location }
    $dll = "$root\dll\xirange-$version-windower.dll"; $there = Join-Path $dest "xirange-$version-windower.dll"
    if (-not (Test-Path $there) -or (Get-FileHash $dll).Hash -ne (Get-FileHash $there).Hash) {
        try { Copy-Item $dll $dest -Force -ErrorAction Stop }
        catch { throw "the game holds $there (a build of the same version with other bytes): close it, or commit so the build has a new number" }
    }
    foreach ($p in Get-Content "$root\windower\MANIFEST") {
        if ($p.Trim() -ne '') { Copy-Item (Join-Path $root $p) $dest -Force }
    }
    python -I (Join-Path $root 'tools\xiver.py') stamp $version (Join-Path $dest 'xirange.lua')
    if ($LASTEXITCODE) { throw 'tools\xiver.py stamp failed' }
    "xirange $version (Windower) installed in $dest"
}
