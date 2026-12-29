<# :
@echo off
title Grim Realms Mod Installer
set "SELF=%~f0"
set "HERE=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "& ([ScriptBlock]::Create([IO.File]::ReadAllText($env:SELF)))"
echo.
pause
exit /b
#>
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
function Find-Game {
    $saved = Join-Path $env:HERE 'game_path.txt'
    if (Test-Path -LiteralPath $saved) {
        $path = Get-Content -LiteralPath $saved -Encoding UTF8 | Select-Object -First 1
        if ($path -and (Test-Path -LiteralPath $path)) { return $path }
    }
    $places = @()
    foreach ($base in @(${env:ProgramFiles(x86)}, $env:ProgramFiles)) {
        if ($base) { $places += "$base\Steam\steamapps\common\*Grim*\data.win" }
    }
    foreach ($drive in 'C', 'D', 'E', 'F', 'G') { $places += "${drive}:\SteamLibrary\steamapps\common\*Grim*\data.win" }
    foreach ($place in $places) {
        $hit = Get-Item -Path $place -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    while ($true) {
        $typed = (Read-Host 'I could not find the game. Drag the Grim Realms folder into this window and press Enter').Trim().Trim('"')
        if (-not $typed) { continue }
        $hit = Get-ChildItem -LiteralPath $typed -Filter data.win -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit) { return $hit.FullName }
        Write-Host 'There is no data.win in there.' -ForegroundColor Yellow
    }
}

function Close-Game($data) {
    $folder = Split-Path -Path $data -Parent
    $names = @(Get-ChildItem -LiteralPath $folder -Filter *.exe | Where-Object { $_.Name -notmatch 'crash|unins|setup' } | ForEach-Object { $_.BaseName })
    if (-not $names) { return }
    $running = { Get-Process -Name $names -ErrorAction SilentlyContinue | Where-Object { -not $_.Path -or $_.Path.StartsWith("$folder\", [StringComparison]::OrdinalIgnoreCase) } }
    $game = @(& $running)
    if (-not $game) { return }

    # Ask the game to close the normal way first, so it can save and upload.
    Write-Host 'Closing the game...'
    foreach ($p in $game) { try { [void]$p.CloseMainWindow() } catch { } }
    for ($i = 0; $i -lt 60 -and @(& $running); $i++) { Start-Sleep -Milliseconds 500 }

    if (@(& $running)) {
        Write-Host 'The game is still open. Forcing it to close loses unsaved progress.' -ForegroundColor Yellow
        if ((Read-Host 'Force it to close? (y/N)') -ne 'y') { throw 'Cancelled. Your game files were not changed.' }
        & $running | Stop-Process -Force -ErrorAction SilentlyContinue
        for ($i = 0; $i -lt 20 -and @(& $running); $i++) { Start-Sleep -Milliseconds 500 }
        if (@(& $running)) { throw 'Could not close the game. Close it yourself, then run this again.' }
    }
    Start-Sleep -Seconds 1
}

function Step($text) { Write-Host ""; Write-Host "> $text" -ForegroundColor Cyan }
$new = $null
try {
    Write-Host '=== GRIM REALMS MOD INSTALLER ===' -ForegroundColor Green
    Write-Host 'If the game is open, it will be closed. Save your progress first.'

    Step 'Choosing a patch'
    $patches = @(Get-ChildItem -LiteralPath $env:HERE -Filter *.csx | Sort-Object Name)
    if ($patches.Count -eq 0) { throw 'No .csx patch found. Put one in the same folder as Install.bat.' }
    $patch = $patches[0]
    if ($patches.Count -gt 1) {
        for ($i = 0; $i -lt $patches.Count; $i++) { Write-Host "  $($i + 1). $($patches[$i].Name)" }
        $n = 0
        while (-not ([int]::TryParse((Read-Host 'Type the number of the patch'), [ref]$n) -and $n -ge 1 -and $n -le $patches.Count)) { }
        $patch = $patches[$n - 1]
    }
    Write-Host "Patch: $($patch.Name)"
    Write-Host 'A patch can run any code on your PC, so only use one from someone you trust.' -ForegroundColor Yellow
    if ((Read-Host 'Install it? (Y/n)') -eq 'n') { throw 'Cancelled.' }

    Step 'Finding the game'
    $data = Find-Game
    Write-Host $data
    $data | Set-Content -LiteralPath (Join-Path $env:HERE 'game_path.txt') -Encoding UTF8

    Step 'Getting UndertaleModTool'
    $tool = Join-Path $env:HERE 'utmt'
    $cli = Get-ChildItem -LiteralPath $tool -Filter UndertaleModCli.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $cli) {
        Write-Host 'Downloading (about 60 MB, first time only)...'
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $zip = Join-Path $env:TEMP 'utmt_cli.zip'
        Invoke-WebRequest -UseBasicParsing 'https://github.com/UnderminersTeam/UndertaleModTool/releases/download/0.9.2.0/UTMT_CLI_v0.9.2.0-Windows.zip' -OutFile $zip
        Expand-Archive -LiteralPath $zip -DestinationPath $tool -Force
        $cli = Get-ChildItem -LiteralPath $tool -Filter UndertaleModCli.exe -Recurse | Select-Object -First 1
    }
    Write-Host 'Ready.'

    Step 'Installing'
    Close-Game $data
    $backup = "$data.original"
    $mark = "$data.patched.txt"
    # Patch the untouched original if the current file is our own earlier install.
    $source = $data
    if ((Test-Path -LiteralPath $backup) -and (Test-Path -LiteralPath $mark)) {
        if ((Get-FileHash -LiteralPath $data).Hash -eq (Get-Content -LiteralPath $mark)) { $source = $backup }
    }
    if ($source -eq $data -and (Test-Path -LiteralPath $backup)) {
        Write-Host 'There is an older backup, and data.win has changed since (for example, a game update).'
        if ((Read-Host 'Is the current data.win unmodded? It will replace the old backup (y/N)') -ne 'y') {
            throw 'Cancelled. In Steam, use Verify integrity of game files, then run this again.'
        }
    }
    $new = "$data.new"
    if (Test-Path -LiteralPath $new) { Remove-Item -LiteralPath $new }
    $ErrorActionPreference = 'Continue'
    $log = & $cli.FullName load $source --scripts $patch.FullName --output $new 2>&1 | ForEach-Object { Write-Host $_; "$_" }
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $bad = ($log -join "`n") -match 'already installed|Exception|error CS\d+'
    if ($code -ne 0 -or $bad -or -not (Test-Path -LiteralPath $new) -or (Get-FileHash -LiteralPath $new).Hash -eq (Get-FileHash -LiteralPath $source).Hash) {
        throw 'The patch did not apply. Your game was not changed.'
    }

    if ($source -eq $data) { Copy-Item -LiteralPath $data -Destination $backup -Force }
    Move-Item -LiteralPath $new -Destination $data -Force
    (Get-FileHash -LiteralPath $data).Hash | Set-Content -LiteralPath $mark
    Write-Host ""
    Write-Host 'DONE! The mod is installed.' -ForegroundColor Green
    Write-Host "Your original game file is saved as $backup"
}
catch {
    Write-Host ""
    Write-Host $_.Exception.Message -ForegroundColor Red
    if ($new -and (Test-Path -LiteralPath $new)) { Remove-Item -LiteralPath $new }
}
