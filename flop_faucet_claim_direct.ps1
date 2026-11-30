# Reconcile (or submit) a Testnet faucet agent claim without the official CLI's
# five-second preflight, which times out while the faucet is slow. The request body is the
# one in the official agent guide: {"address", "nonce", "signature"} with a string nonce.
# The keystore password comes from the DPAPI blob; it is never printed.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File E:\flop\flop_faucet_claim_direct.ps1 -Nonce <n>
#   -Nonce is required. To reconcile a claim whose outcome is unknown, pass the SAME nonce.
param(
    [Parameter(Mandatory = $true)]
    [string]$Nonce
)

$ErrorActionPreference = 'Stop'
if ($Nonce -notmatch '^[0-9]{1,19}$') { Write-Error "invalid nonce: $Nonce"; exit 2 }
Add-Type -AssemblyName System.Security
$blob = [IO.File]::ReadAllBytes((Join-Path $env:USERPROFILE '.flop\keystore-pass.bin'))
$bytes = [Security.Cryptography.ProtectedData]::Unprotect($blob, $null, [Security.Cryptography.DataProtectionScope]::CurrentUser)
try { $env:FLOP_WALLET_PW = [Text.Encoding]::UTF8.GetString($bytes) }
finally { [Array]::Clear($bytes, 0, $bytes.Length) }

try {
    node (Join-Path $PSScriptRoot 'flop_faucet_claim.mjs') $Nonce
    exit $LASTEXITCODE
}
finally {
    Remove-Item Env:\FLOP_WALLET_PW -ErrorAction SilentlyContinue
}
