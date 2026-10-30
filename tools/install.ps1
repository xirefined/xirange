# Runs xirange's tests (in WSL, LuaJIT) and copies the addon into Ashita's addons folder (a folder of its own:
# ashita\addons\xirange). Loading it is your step:
#   /addon load xirange      (xihdui draws the distance in the Target window)
param([string]$Ashita = 'C:\Games\FFXI\ashita')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$version = (Select-String -Path "$root\addon\xirange\xirange.lua" -Pattern "addon.version\s*=\s*'([^']+)'").Matches[0].Groups[1].Value
Push-Location "$root\tests"
try {
    foreach ($f in Get-ChildItem ..\addon\xirange\*.lua) {
        wsl -e luajit -e "assert(loadfile([[../addon/xirange/$($f.Name)]]))"
        if ($LASTEXITCODE) { throw "syntax error in $($f.Name)" }
    }
    foreach ($t in 'test_core.lua', 'test_share.lua', 'test_addon.lua', 'test_xireport.lua') {
        wsl -e luajit $t
        if ($LASTEXITCODE) { throw "test failed (tests\$t)" }
    }
} finally { Pop-Location }
$dest = Join-Path $Ashita 'addons\xirange'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item "$root\addon\xirange\*.lua", "$root\addon\xirange\LICENSE-DistancePlus.txt" $dest -Force
"xirange $version installed in $dest"
