# Prints what a session would cost and what the Testnet refill would be, without signing.
# A read-only variant of E:\flop\spend_once.ps1 for the CLI's --quote (CLI 0.15.1).
# The keystore password stays in this process's environment for the node child only.
param(
    [Parameter(Mandatory = $true)][string]$Miner,
    [Parameter(Mandatory = $true)][string]$Endpoint,
    [Parameter(Mandatory = $true)][string]$Model,
    [Parameter(Mandatory = $true)][string]$MaxFlop
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security
$b = [Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes("$env:USERPROFILE\.flop\keystore-pass.bin"), $null, 'CurrentUser')
$env:FLOP_PW = [Text.Encoding]::UTF8.GetString($b)
[Array]::Clear($b, 0, $b.Length)
try {
    node E:\flop\cli\node_modules\@flop-labs\cli\dist\cli.js --network testnet --rpc-timeout 60000 --keystore E:\flop\agent-keystore.json --password-env FLOP_PW --json session run --via force --max-duration 1200 --miner $Miner --endpoint $Endpoint --model $Model --max-flop $MaxFlop --max-tokens 32 --prompt 'Reply with exactly: OK' --quote
    exit $LASTEXITCODE
}
finally {
    Remove-Item Env:\FLOP_PW -ErrorAction SilentlyContinue
}
