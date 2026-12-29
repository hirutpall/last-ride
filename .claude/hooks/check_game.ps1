# Runs by itself when Claude Code finishes a turn (registered under "Stop" in .claude/settings.json).
# If a .gd, .tscn, .gdshader or .cfg file changed since the last good check, it runs the checks "compile" and "settings" of
# tests/quick_test.gd (about 17 seconds). New errors: exit code 2, and Claude Code goes on and repairs them. It blocks only once.
# Switch it off: delete the "Stop" part in .claude/settings.json.

$ErrorActionPreference = 'Stop'
$godot = 'C:\game DeV\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe'
$limit = 90
$game = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$work = Join-Path $game '.godot\quick_test'
$stamp = Join-Path $work 'last_good.txt'

# A line for the designer; the turn ends normally.
function Send-Note([string]$text) {
    [Console]::Out.WriteLine((@{ systemMessage = $text } | ConvertTo-Json -Compress))
    exit 0
}

# One text for the state of all files that matter: name, time and size.
function Get-State {
    $files = foreach ($top in 'scripts', 'scenes', 'shaders', 'data', 'assets') {
        $dir = Join-Path $game $top
        if (Test-Path -LiteralPath $dir) {
            foreach ($kind in '*.gd', '*.tscn', '*.gdshader', '*.cfg') { [IO.Directory]::GetFiles($dir, $kind, 'AllDirectories') }
        }
    }
    $text = ($files | Sort-Object -Unique | ForEach-Object { $i = [IO.FileInfo]$_; "$($_)|$($i.LastWriteTimeUtc.Ticks)|$($i.Length)" }) -join "`n"
    $sha = [Security.Cryptography.SHA256]::Create()
    [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($text)))
}

$mutex = $null
$mine = $false
try {
    # A fresh copy of the project that Godot has never opened: every class would look unknown.
    if (-not (Test-Path -LiteralPath (Join-Path $game '.godot\global_script_class_cache.cfg'))) { exit 0 }

    $again = $false
    if ([Console]::IsInputRedirected) {
        $in = [Console]::In.ReadToEnd()
        if ($in.Trim()) { $again = [bool]($in | ConvertFrom-Json).stop_hook_active }
    }

    $state = Get-State
    if ((Test-Path -LiteralPath $stamp) -and ([IO.File]::ReadAllText($stamp) -eq $state)) { exit 0 }
    if (-not (Test-Path -LiteralPath $godot)) { Send-Note "Error check: Godot was not found at $godot, nothing was checked." }

    $mutex = New-Object Threading.Mutex($false, 'Local\LastRideCheckGame')
    try { $mine = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $mine = $true }
    if (-not $mine) { exit 0 }

    $saves = Join-Path $work 'appdata'
    [void][IO.Directory]::CreateDirectory($saves)
    $start = New-Object Diagnostics.ProcessStartInfo
    $start.FileName = $godot
    $start.Arguments = '--headless --path "{0}\tests\runner" --script "{0}\tests\quick_test.gd" -- compile settings' -f $game
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.EnvironmentVariables['APPDATA'] = $saves     # never the real saves
    $run = [Diagnostics.Process]::Start($start)
    $out = $run.StandardOutput.ReadToEndAsync()
    [void]$run.StandardError.ReadToEndAsync()
    if (-not $run.WaitForExit($limit * 1000)) {
        & taskkill.exe /PID $run.Id /T /F *> $null
        Send-Note "Error check: not finished after $limit seconds, so it was stopped. The game was not checked."
    }
    [void]$out.Wait(5000)
    $lines = $out.Result -split "`r?`n"

    if (-not ($lines -match '^TOTAL\|')) { Send-Note 'Error check: it could not run, the game was not checked.' }
    if ($run.ExitCode -eq 0) {
        [IO.File]::WriteAllText($stamp, $state)
        exit 0
    }
    if ($lines -match '\|stuck: ') { Send-Note 'Error check: Godot took too long, the game was not checked.' }

    $bad = @($lines -match '^NEW ERROR\|' | ForEach-Object { ($_ -split '\|', 3)[2] })
    $bad += @($lines -match '^RESULT\|[^|]*\|FAIL\|' | ForEach-Object { $p = $_ -split '\|', 5; "$($p[1]): $($p[4])" })
    $list = ($bad | Select-Object -First 20) -join "`n"
    if ($again) { Send-Note "Error check: the game still has errors:`n$list" }
    [Console]::Error.WriteLine("The game no longer compiles, or data/draft4.cfg is damaged. Repair this before ending the turn:`n$list")
    exit 2
}
catch {
    Send-Note "Error check: it broke off itself ($($_.Exception.Message)). The game was not checked."
}
finally {
    if ($mutex) { if ($mine) { $mutex.ReleaseMutex() }; $mutex.Dispose() }
}
