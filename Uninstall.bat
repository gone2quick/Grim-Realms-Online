<# :
@echo off
title Grim Realms Mod Uninstaller
set "SELF=%~f0"
set "HERE=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "& ([ScriptBlock]::Create([IO.File]::ReadAllText($env:SELF)))"
if %errorlevel%==10 exit
echo.
pause
exit /b
#>
$ErrorActionPreference = 'Stop'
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

try {
    Write-Host '=== GRIM REALMS MOD UNINSTALLER ===' -ForegroundColor Green
    Write-Host 'If the game is open, it will be closed. Save your progress first.'
    $data = Find-Game
    $backup = "$data.original"
    $mark = "$data.patched.txt"
    if (-not (Test-Path -LiteralPath $backup)) { throw 'No backup found, so nothing was changed. In Steam, use Verify integrity of game files.' }
    Write-Host "Game: $data"
    if ((Test-Path -LiteralPath $mark) -and (Test-Path -LiteralPath $data) -and (Get-FileHash -LiteralPath $data).Hash -ne (Get-Content -LiteralPath $mark)) {
        Write-Host 'data.win changed after the mod was installed (maybe a game update). The backup may be older.' -ForegroundColor Yellow
    }
    Write-Host ''
    Write-Host '  1. Restore the original game only (keeps the installer, so you can install another patch)'
    Write-Host '  2. Restore the original game and delete the installer'
    $choice = Read-Host 'Type 1 or 2 (anything else cancels)'
    if ($choice -ne '1' -and $choice -ne '2') { throw 'Cancelled. Nothing was changed.' }

    Close-Game $data

    # Replacing in one move means data.win is never missing if something goes wrong.
    Move-Item -LiteralPath $backup -Destination $data -Force
    if (Test-Path -LiteralPath $mark) { Remove-Item -LiteralPath $mark }
    Write-Host 'Original game restored.' -ForegroundColor Green
    if ($choice -eq '1') {
        Write-Host 'The installer was kept. Put the new .csx patch in this folder and run Install.bat.'
        return
    }

    # A second window removes the installer after this one closes.
    $cleanup = Join-Path $env:TEMP 'grim_cleanup.bat'
    @'
@echo off
title Removing the installer
timeout /t 3 /nobreak >nul
rmdir /s /q "%HERE%utmt" 2>nul
del /q "%HERE%Install.bat" "%HERE%Play_Online.bat" "%HERE%game_path.txt" "%HERE%Instructions.md" "%HERE%Uninstall.bat" 2>nul
rmdir "%HERE%." 2>nul
echo The installer has been removed.
timeout /t 4 >nul
del "%~f0"
'@ | Set-Content -LiteralPath $cleanup -Encoding ASCII
    Start-Process -FilePath $cleanup -WorkingDirectory $env:TEMP
    exit 10
}
catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
}
