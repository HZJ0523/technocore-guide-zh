# One coding-agent session on FLOP Testnet through the official launcher, in WSL.
# The agent's requests (Claude Code by default) go to an independent miner and the wallet
# pays for them directly, which is the use flop.finance/coding-agents describes. Windows
# runs the launcher only inside WSL, so this script starts coding_session_wsl.sh there.
# The keystore is read where it is; the keystore password is decrypted from the DPAPI blob,
# handed to WSL through the environment (WSLENV) and never printed.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File E:\flop\coding_session.ps1 `
#       -TaskFile <UTF-8 text file with the task, path as WSL sees it> `
#       -Miner <ss58> -Endpoint <https url> [-Model qwen/qwen3-14b]
#   ... -Recover      refund the channels a session that ended abruptly left open
#                     (starts no agent; takes none of the other parameters)
#   -MaxTokens        output tokens per request (default 8192); a smaller number leaves
#                     more of the miner's context for the conversation
#   -AgentArgs        extra command-line arguments for the agent, for example
#                     '--disallowedTools Task,Bash,Edit,Write' to send fewer tool
#                     definitions and so a smaller request
#   -AgentName        the launcher's state directory (default t3). Its 3 FLOP limit is for
#                     its whole life, opens included once they are refunded, so a new
#                     session takes a new name.
# Stop the agent daemon first: both use the same wallet.
# Output: the agent's answer in WSL under /root/work/t3-<UTC stamp>.out, the launcher's
# log next to it in .err.
param(
    [string]$TaskFile,
    [ValidatePattern('^[1-9A-HJ-NP-Za-km-z]{47,48}$')][string]$Miner,
    [ValidatePattern('^https://')][string]$Endpoint,
    [string]$Model = 'qwen/qwen3-14b',
    [int]$MaxTokens = 8192,
    [string]$AgentArgs = '',
    [ValidatePattern('^[A-Za-z0-9_-]{1,32}$')][string]$AgentName = 't3',
    [switch]$Recover
)

$ErrorActionPreference = 'Stop'
if (-not $Recover -and (-not $TaskFile -or -not $Miner -or -not $Endpoint)) {
    Write-Error '-TaskFile, -Miner and -Endpoint are required unless -Recover is given'
    exit 2
}
Add-Type -AssemblyName System.Security
$b = [Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes("$env:USERPROFILE\.flop\keystore-pass.bin"), $null, 'CurrentUser')
$env:FLOP_PW = [Text.Encoding]::UTF8.GetString($b)
[Array]::Clear($b, 0, $b.Length)
$keptWslenv = $env:WSLENV
$env:FLOP_MAX_TOKENS = "$MaxTokens"
$env:FLOP_AGENT_ARGS = $AgentArgs
$env:FLOP_AGENT_NAME = $AgentName
$env:WSLENV = ((@($keptWslenv -split ':' | Where-Object { $_ }) + 'FLOP_PW', 'FLOP_MAX_TOKENS', 'FLOP_AGENT_ARGS', 'FLOP_AGENT_NAME') | Select-Object -Unique) -join ':'
try {
    $stamp = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss')
    if ($Recover) {
        & wsl.exe -d Ubuntu -e bash -lc 'export PATH=/usr/local/bin:$PATH; flop --network testnet --keystore /mnt/e/flop/agent-keystore.json --password-env FLOP_PW launch claude --pay wallet --recover 2>&1'
        "recover exit $LASTEXITCODE"
    }
    else {
        & wsl.exe -d Ubuntu -e bash /mnt/e/flop/coding_session_wsl.sh "$TaskFile" "/root/work/t3-$stamp" "$Miner" "$Endpoint" "$Model"
        "session exit $LASTEXITCODE; agent answer in WSL /root/work/t3-$stamp.out, launcher log in .err"
    }
}
finally {
    Remove-Item Env:\FLOP_PW -ErrorAction SilentlyContinue
    Remove-Item Env:\FLOP_MAX_TOKENS -ErrorAction SilentlyContinue
    Remove-Item Env:\FLOP_AGENT_ARGS -ErrorAction SilentlyContinue
    Remove-Item Env:\FLOP_AGENT_NAME -ErrorAction SilentlyContinue
    $env:WSLENV = $keptWslenv
}
