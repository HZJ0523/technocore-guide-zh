# Start the scored-phase agent daemon (agent_daily.sh --daemon) detached from the
# current console, unless it is already running. The daemon keeps trying the faucet
# and spending the daily grant; start it again after the Claude session that launched
# it ends or the machine restarts. There is no scheduled task: on 2026-12-02 the user
# chose not to have one.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File E:\flop\start_agent_daemon.ps1
# Stop it with:  powershell -File E:\flop\start_agent_daemon.ps1 -Stop
param([switch]$Stop)

$bash = 'D:\Program Files\Git\bin\bash.exe'
$script = '/e/flop/agent_daily.sh'
$lock = 'E:\flop\agent_daily.lock'
if (-not (Test-Path -LiteralPath $bash)) { Write-Error "Git Bash not found at $bash"; exit 2 }

# Only bash processes that run the script itself. A looser match on the file name also
# hits any shell whose command line merely mentions it (an editor, a grep, the caller),
# and -Stop then kills the caller.
function Get-AgentDailyProcess {
    Get-CimInstance Win32_Process | Where-Object {
        ($_.Name -eq 'bash.exe') -and
        ($_.CommandLine -match 'bash\.exe"?\s+/e/flop/agent_daily\.sh(\s+--[a-z-]+(\s+[0-9.]+)?)*\s*$')
    }
}

$running = @(Get-AgentDailyProcess)
if ($Stop) {
    foreach ($p in $running) { Stop-Process -Id $p.ProcessId -Force -Confirm:$false -ErrorAction SilentlyContinue }
    "stopped $($running.Count) agent_daily process(es)"
    exit 0
}
if ($running.Count -gt 0) { "already running (bash pid $($running[0].ProcessId))"; exit 0 }
# No process is running, so a lock file left behind is stale (the daemon removes it on exit).
if (Test-Path -LiteralPath $lock) { Remove-Item -LiteralPath $lock -Force }

Start-Process -FilePath "$env:SystemRoot\System32\conhost.exe" `
    -ArgumentList @('--headless', "`"$bash`"", $script, '--daemon') -WindowStyle Hidden
# The script takes the lock as one of its first steps; that is the proof it is running.
$started = $false
foreach ($i in 1..10) {
    Start-Sleep -Seconds 1
    if (Test-Path -LiteralPath $lock) { $started = $true; break }
}
if ($started) {
    $running = @(Get-AgentDailyProcess)
    "started (bash pid $($running[0].ProcessId))"
} else {
    Write-Error 'the daemon did not start; see E:\flop\agent_daily.log'
    exit 1
}
