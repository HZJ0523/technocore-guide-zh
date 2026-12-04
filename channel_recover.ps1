# Recover one stuck compute channel (escrow locked) with the stored keystore password.
# -Call expireForceOpen: a force-opened channel the miner never acknowledged, past its
#                        PendingAck deadline (seen 2026-12-03: the daemon was killed
#                        mid-run and left one open with 6.35 FLOP).
# -Call timeout:         an opened channel past maxDuration with no settle.
# Both calls are permissionless, but this signs them with our own keystore so the fee is
# paid by us; the escrow comes back to the agent.
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('expireForceOpen', 'timeout')][string]$Call,
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^0x[0-9a-fA-F]{64}$')][string]$ChannelId
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security
$b = [Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes("$env:USERPROFILE\.flop\keystore-pass.bin"), $null, 'CurrentUser')
$env:FLOP_PW = [Text.Encoding]::UTF8.GetString($b)
[Array]::Clear($b, 0, $b.Length)

try {
    node E:\flop\channel_recover.js $Call $ChannelId
    exit $LASTEXITCODE
}
finally {
    Remove-Item Env:\FLOP_PW -ErrorAction SilentlyContinue
}
