# Runs xirange's tests (in WSL, LuaJIT) and copies the addon into Ashita's addons folder (a folder of its own:
# ashita\addons\xirange), or Windower's (Windower\addons\xirange: the files windower\MANIFEST lists, and its DLL,
# built by dll\build.sh in WSL). Loading it is
# your step:
#   /addon load xirange      on Ashita (xihdui draws the distance in the Target window)
#   //lua load xirange       on Windower
#   tools\install.ps1 [-Ashita C:\Games\FFXI\ashita]
#   tools\install.ps1 -Windower C:\Games\FFXI\Windower      (Windower only; add -Ashita for both)
param([string]$Ashita = 'C:\Games\FFXI\ashita', [string]$Windower = '')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$version = (Select-String -Path "$root\addon\xirange\xirange.lua" -Pattern "addon.version\s*=\s*'([^']+)'").Matches[0].Groups[1].Value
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
if ($Windower -eq '' -or $PSBoundParameters.ContainsKey('Ashita')) {
    $dest = Join-Path $Ashita 'addons\xirange'
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    Copy-Item "$root\addon\xirange\*.lua", "$root\addon\xirange\LICENSE-DistancePlus.txt" $dest -Force
    "xirange $version installed in $dest"
}
if ($Windower -ne '') {
    $dest = Join-Path $Windower 'addons\xirange'
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    foreach ($p in Get-Content "$root\windower\MANIFEST") {
        if ($p.Trim() -ne '') { Copy-Item (Join-Path $root $p) $dest -Force }
    }
    # (its DLL, by version: Windower keeps a loaded one until the game closes, so each build has a new name)
    Push-Location $root
    try { wsl bash dll/build.sh; if ($LASTEXITCODE) { throw 'dll/build.sh failed' } } finally { Pop-Location }
    Copy-Item "$root\dll\xirange-$version-windower.dll" $dest -Force
    "xirange $version (Windower) installed in $dest"
}
