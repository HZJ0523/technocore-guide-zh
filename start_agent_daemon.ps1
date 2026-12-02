# Start the scored-phase agent daemon (agent_daily.sh --daemon) detached from the
# current console, unless it is already running. Used by hand and by the Windows
# scheduled task "FLOP Agent Daily" at sign-in; the daemon keeps trying the faucet
# and spending the daily grant even when no terminal or Claude session is open.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File E:\flop\start_agent_daemon.ps1
# Stop it with:  powershell -File E:\flop\start_agent_daemon.ps1 -Stop
# Remove the sign-in task with:  schtasks /Delete /TN "FLOP Agent Daily" /F
param([switch]$Stop)

$bash = 'D:\Program Files\Git\bin\bash.exe'
$script = '/e/flop/agent_daily.sh'
if (-not (Test-Path -LiteralPath $bash)) { Write-Error "Git Bash not found at $bash"; exit 2 }

$running = Get-CimInstance Win32_Process | Where-Object {
    ($_.Name -eq 'bash.exe') -and ($_.CommandLine -match 'agent_daily\.sh') -and ($_.ProcessId -ne $PID)
}
if ($Stop) {
    foreach ($p in $running) { Stop-Process -Id $p.ProcessId -Force -Confirm:$false -ErrorAction SilentlyContinue }
    "stopped $(@($running).Count) agent_daily process(es)"
    exit 0
}
if ($running) { "already running (pid $($running[0].ProcessId))"; exit 0 }
Start-Process -FilePath "$env:SystemRoot\System32\conhost.exe" `
    -ArgumentList @('--headless', "`"$bash`"", $script, '--daemon') -WindowStyle Hidden
Start-Sleep -Seconds 3
$running = Get-CimInstance Win32_Process | Where-Object {
    ($_.Name -eq 'bash.exe') -and ($_.CommandLine -match 'agent_daily\.sh') -and ($_.ProcessId -ne $PID)
}
if ($running) { "started (pid $($running[0].ProcessId))" } else { Write-Error 'the daemon did not start; see E:\flop\agent_daily.log'; exit 1 }
