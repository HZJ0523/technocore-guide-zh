# One settled testnet spend with the stored keystore password (DPAPI blob).
# Used to satisfy the faucet's rolloverRequiresSpend gate and to rehearse the
# scored-phase path. Independent miner; never our own.
# Since runtime 1014040 a miner refuses an escrow below 3.5 FLOP for a one-turn
# session (HTTP 503 escrow_below_minimum: registerSessionEvidence costs the miner
# ~1.31 FLOP per call, #163), and a cooperative settle pays out the whole escrow
# (observed: minerPaid = 0.85 x escrow). So -MaxFlop is what the session costs.
# Defaults are the miner that welcomed outside buyers in flop-labs/network#1338.
param(
    [string]$Miner = '5E7UL5m78rSv2wkbijywrbCL94sE1NswpVCTtYT4dRZZtEA5',
    [string]$Endpoint = 'https://antju2.5-am.fr',
    [string]$Model = 'qwen/qwen3-14b',
    [string]$MaxFlop = '3.5',
    [int]$MaxTokens = 32
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security
$b = [Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes("$env:USERPROFILE\.flop\keystore-pass.bin"), $null, 'CurrentUser')
$env:FLOP_PW = [Text.Encoding]::UTF8.GetString($b)
[Array]::Clear($b, 0, $b.Length)

try {
    node E:\flop\cli\node_modules\@flop-labs\cli\dist\cli.js --network testnet --keystore E:\flop\agent-keystore.json --password-env FLOP_PW --json session run --via force --miner $Miner --endpoint $Endpoint --model $Model --max-duration 1200 --max-flop $MaxFlop --max-tokens $MaxTokens --prompt "Reply with exactly: OK"
    exit $LASTEXITCODE
}
finally {
    Remove-Item Env:\FLOP_PW -ErrorAction SilentlyContinue
}
