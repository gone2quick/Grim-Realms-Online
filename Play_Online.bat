<# :
@echo off
title Grim Realms Online
set "SELF=%~f0"
set "HERE=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "& ([ScriptBlock]::Create([IO.File]::ReadAllText($env:SELF)))"
echo.
pause
exit /b
#>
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

$addr = 'nostreams.tail1be5a7.ts.net'
$port = 8443
$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 6510)
$listener.Start()

# Start the game, through Steam when it is a Steam copy.
try {
    $data = Find-Game
    $folder = Split-Path -Path $data -Parent
    $exe = Get-ChildItem -LiteralPath $folder -Filter *.exe | Where-Object { $_.Name -notmatch 'crash|unins|setup' } | Sort-Object Length -Descending | Select-Object -First 1
    if ($exe -and (Get-Process -Name $exe.BaseName -ErrorAction SilentlyContinue)) {
        Write-Host 'The game is already running.'
    }
    else {
        $id = $null
        $common = Split-Path -Path $folder -Parent
        if ((Split-Path -Path $common -Leaf) -eq 'common') {
            $name = [regex]::Escape((Split-Path -Path $folder -Leaf))
            foreach ($file in Get-ChildItem -LiteralPath (Split-Path -Path $common -Parent) -Filter appmanifest_*.acf) {
                if ((Get-Content -LiteralPath $file.FullName -Raw) -match "`"installdir`"\s+`"$name`"") { $id = $file.BaseName -replace 'appmanifest_' }
            }
        }
        if ($id) { Start-Process "steam://rungameid/$id" }
        elseif ($exe) { Start-Process -FilePath $exe.FullName -WorkingDirectory $folder }
        Write-Host 'Starting Grim Realms...'
    }
}
catch { Write-Host "Could not start the game: $($_.Exception.Message). Start it yourself." }
try {
    while ($true) {
        Write-Host "Waiting for the game. Choose ONLINE and log in."
        while (-not $listener.Pending()) { Start-Sleep -Milliseconds 200 }
        $game = $listener.AcceptTcpClient()
        $remote = $null
        try {
            $remote = [System.Net.Sockets.TcpClient]::new($addr, $port)
            $tls = [System.Net.Security.SslStream]::new($remote.GetStream())
            $tls.AuthenticateAsClient($addr, $null, [System.Security.Authentication.SslProtocols]::Tls12, $false)
            Write-Host "Linked to $addr"
            $local = $game.GetStream()
            $up = $local.CopyToAsync($tls)
            $down = $tls.CopyToAsync($local)
            while (-not ($up.IsCompleted -or $down.IsCompleted)) { Start-Sleep -Milliseconds 200 }
            Write-Host "Link closed."
        }
        catch { Write-Host "Could not link: $($_.Exception.Message)" }
        finally {
            $game.Close()
            if ($remote) { $remote.Close() }
        }
    }
}
finally { $listener.Stop() }