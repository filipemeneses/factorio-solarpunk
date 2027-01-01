<#
.SYNOPSIS
  Runs Factorio against the mod in an isolated test profile.

.DESCRIPTION
  Each setup gets its own write-data folder under dev/profiles/<setup>, with its own mods,
  saves and logs, so your normal Factorio install and mods folder are never touched.
  The mod folder is linked into the profile with a directory junction, so edits are live.

  Setups:
    base       base game only (space-age, quality, elevated-rails and recycler off)
    recycler   base game + the built-in recycler mod
    space-age  Space Age with all its built-in mods

  Modes:
    play       start the game normally with this profile
    dump-data  write data.raw to dev/profiles/<setup>/script-output/data-raw-dump.json and exit
    smoke      create a fresh map, run it headless for -Ticks ticks, fail on any script error
    planter    test planter boxes: absorbing, drying out and recovering (dev/scenarios/planter)
    gardens    test garden tiles growing in clean air (dev/scenarios/gardens)
    restoration  test restoration ports greening a desert (dev/scenarios/restoration)
    restoration-fade  test the desert's return under the setting for it (dev/scenarios/restoration-fade)
    seed-bomb  test grove placement in a fresh scenario
    test       create a fresh map with the test mod (dev/tests) and run the headless test named
               by -Test; fails unless the test reports PASS within -Ticks ticks

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File dev\run.ps1 -Setup base -Mode smoke

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File dev\run.ps1 -Setup base -Mode test -Test sunflower-tracker
#>
param(
  [ValidateSet('base', 'recycler', 'space-age')]
  [string]$Setup = 'space-age',

  [ValidateSet('play', 'dump-data', 'smoke', 'planter', 'gardens', 'restoration', 'restoration-fade', 'seed-bomb', 'test')]
  [string]$Mode = 'play',

  [int]$Ticks = $(if ($Mode -eq 'test') { 6000 } else { 600 }),

  [string]$Test = 'sunflower-tracker',

  # Added to the profile folder's name, so runs of the same setup can go side by side.
  [string]$ProfileSuffix = '',

  # A folder with other mods to load too, each unpacked in a folder of its own. Keep it outside the
  # repository: they are other people's. Use a -ProfileSuffix with it.
  [string]$ExtraMods = '',

  [string]$Factorio = $(if ($env:FACTORIO_EXE) { $env:FACTORIO_EXE } else { 'D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe' })
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $Factorio)) {
  throw "Factorio not found at '$Factorio'. Pass -Factorio <path to factorio.exe> or set FACTORIO_EXE."
}

$repo = Split-Path -Parent $PSScriptRoot
$modName = (Get-Content (Join-Path $repo 'solarpunk\info.json') -Raw | ConvertFrom-Json).name
$profileName = if ($Mode -in 'seed-bomb', 'restoration-fade') { "$Mode-$Setup" } else { $Setup }
if ($ProfileSuffix) { $profileName += "-$ProfileSuffix" }
$profileDir = Join-Path $PSScriptRoot "profiles\$profileName"
$modsDir = Join-Path $profileDir 'mods'
$utf8 = New-Object System.Text.UTF8Encoding($false)

New-Item -ItemType Directory -Force $modsDir | Out-Null

# Link the mod source into the profile so edits show up without copying.
$link = Join-Path $modsDir $modName
if (-not (Test-Path $link)) {
  New-Item -ItemType Junction -Path $link -Target (Join-Path $repo 'solarpunk') | Out-Null
}

# The test mod is linked too, but only enabled in test mode.
$testMod = 'solarpunk-tests'
$testLink = Join-Path $modsDir $testMod
if (-not (Test-Path $testLink)) {
  New-Item -ItemType Junction -Path $testLink -Target (Join-Path $PSScriptRoot 'tests') | Out-Null
}

# Which built-in mods are on in each setup.
$spaceAge = $Setup -eq 'space-age'
$recycler = $Setup -ne 'base'
$modList = @{
  mods = @(
    @{ name = 'base';           enabled = $true },
    @{ name = 'elevated-rails'; enabled = $spaceAge },
    @{ name = 'quality';        enabled = $spaceAge },
    @{ name = 'recycler';       enabled = $recycler },
    @{ name = 'space-age';      enabled = $spaceAge },
    @{ name = $modName;         enabled = $true },
    @{ name = $testMod;         enabled = $Mode -eq 'test' }
  )
}

# Other mods are linked in as well. Those linked by an earlier run and not asked for now are turned off, as the
# game turns on whatever its list doesn't name.
$extra = @()
if ($ExtraMods) {
  foreach ($folder in Get-ChildItem $ExtraMods -Directory) {
    $extraLink = Join-Path $modsDir $folder.Name
    if (-not (Test-Path $extraLink)) { New-Item -ItemType Junction -Path $extraLink -Target $folder.FullName | Out-Null }
    $extra += $folder.Name
  }
}
foreach ($folder in Get-ChildItem $modsDir -Directory) {
  if ($folder.Name -notin $modName, $testMod) {
    $info = Get-Content (Join-Path $folder.FullName 'info.json') -Raw | ConvertFrom-Json
    $modList.mods += @{ name = $info.name; enabled = $folder.Name -in $extra }
  }
}
[IO.File]::WriteAllText((Join-Path $modsDir 'mod-list.json'), ($modList | ConvertTo-Json -Depth 3), $utf8)

# Point write-data at the profile folder; read-data stays the game's own data folder.
$config = Join-Path $profileDir 'config.ini'
$writeData = $profileDir -replace '\\', '/'
# Once the game has filled the file in, keep it: without its version line, playing starts with a question about
# invalid contents, and settings changed in the game would be lost.
$filledIn = (Test-Path $config) -and (Select-String -Path $config -Pattern '^; version=' -Quiet) -and
  (Select-String -Path $config -Pattern "write-data=$writeData" -SimpleMatch -Quiet)
if (-not $filledIn) {
  [IO.File]::WriteAllText($config, "; version=14`r`n[path]`r`nread-data=__PATH__executable__/../../data`r`nwrite-data=$writeData`r`n", $utf8)
}

$common = @('-c', $config, '--disable-audio')
$log = Join-Path $profileDir 'factorio-current.log'

function Show-LogErrors {
  if (Test-Path $log) {
    Select-String -Path $log -Pattern 'Error|error:|failed' | Select-Object -Last 20 | ForEach-Object { $_.Line }
  }
}

switch ($Mode) {
  'seed-bomb' {
    $scenario = Join-Path $profileDir 'scenarios\seed-bomb'
    New-Item -ItemType Directory -Force $scenario | Out-Null
    Copy-Item (Join-Path $PSScriptRoot 'scenarios\seed-bomb\control.lua') $scenario
    & $Factorio @common --test-scenario seed-bomb --test-ticks 180 | Out-Null
    if ($LASTEXITCODE -ne 0) { Show-LogErrors; throw "Seed bomb test failed. Log: $log" }
    Write-Host "OK: '$Setup' passed the seed bomb test."
  }

  { $_ -in 'planter', 'gardens', 'restoration', 'restoration-fade' } {
    $scenario = Join-Path $profileDir "scenarios\$Mode"
    New-Item -ItemType Directory -Force $scenario | Out-Null
    Copy-Item (Join-Path $PSScriptRoot "scenarios\$Mode\control.lua") $scenario
    & $Factorio @common --test-scenario $Mode --test-ticks 1500000 | Out-Null
    # Running out of ticks also exits 0, so ask for the scenario's own word.
    if ($LASTEXITCODE -ne 0 -or -not (Select-String -Path $log -Pattern "PASS $Mode" -SimpleMatch -Quiet)) {
      Show-LogErrors; throw "The $Mode test failed. Log: $log"
    }
    Write-Host "OK: '$Setup' passed the $Mode test."
  }

  'play' {
    Start-Process -FilePath $Factorio -ArgumentList @('-c', "`"$config`"")
    Write-Host "Started Factorio with the '$Setup' profile."
  }

  'dump-data' {
    & $Factorio @common --dump-data | Out-Null
    if ($LASTEXITCODE -ne 0) { Show-LogErrors; throw "dump-data failed (exit $LASTEXITCODE). Log: $log" }
    Write-Host "OK: $(Join-Path $profileDir 'script-output\data-raw-dump.json')"
  }

  'smoke' {
    $save = Join-Path $profileDir 'saves\smoke.zip'
    New-Item -ItemType Directory -Force (Split-Path $save) | Out-Null
    if (Test-Path $save) { Remove-Item $save }

    & $Factorio @common --create $save | Out-Null
    if ($LASTEXITCODE -ne 0) { Show-LogErrors; throw "Map creation failed (exit $LASTEXITCODE). Log: $log" }

    & $Factorio @common --test-save $save --test-ticks $Ticks | Out-Null
    if ($LASTEXITCODE -ne 0) { Show-LogErrors; throw "Smoke test failed (exit $LASTEXITCODE). Log: $log" }

    Write-Host "OK: '$Setup' loaded, created a map and ran $Ticks ticks without errors."
  }

  'test' {
    $save = Join-Path $profileDir 'saves\test.zip'
    New-Item -ItemType Directory -Force (Split-Path $save) | Out-Null
    if (Test-Path $save) { Remove-Item $save }

    # Some tests need a map of their own: what the player would choose for it in the map generator.
    $own = Join-Path $PSScriptRoot "tests\maps\$Test.json"
    $chosen = if (Test-Path $own) { @('--map-gen-settings', $own) } else { @() }
    & $Factorio @common --create $save @chosen | Out-Null
    if ($LASTEXITCODE -ne 0) { Show-LogErrors; throw "Map creation failed (exit $LASTEXITCODE). Log: $log" }

    & $Factorio @common --test-save $save --test-ticks $Ticks --test-arg $Test | Out-Null
    $exit = $LASTEXITCODE
    $lines = @(Select-String -Path $log -Pattern 'TEST: ' | ForEach-Object { $_.Line -replace '^.*TEST: ', '' })
    $lines | ForEach-Object { Write-Host $_ }
    # --test-ticks ends a test that never finished with exit code 0, so look for its PASS line too.
    if ($exit -ne 0 -or -not ($lines -match "^PASS $Test ")) {
      Show-LogErrors
      throw "Test '$Test' failed on '$Setup' (exit $exit). Log: $log"
    }
    Write-Host "OK: test '$Test' passed on '$Setup'."
  }
}
