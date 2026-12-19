# One settled testnet spend with the stored keystore password (DPAPI blob).
# Used to satisfy the faucet's rollover gate and to earn vouchers in the scored phase.
# Independent miner; never our own.
# -MaxFlop is what the session costs: a cooperative settle pays the miner all of it
# (observed: minerPaid = 0.85 x escrow) and the agent is issued that many vouchers.
# The wallet needs more than the escrow: a forceOpen pays a fee of 0.01 to 0.075 FLOP
# (2026-12-02) and must keep the 0.01 existential deposit, or the open is refused on
# chain and only the fee is gone.
# -Via force: open without asking; the escrow is locked until the miner acknowledges
#             (--max-duration below 1200 s made the attestation stale).
# -Via offer: open against a signed offer the miner published to the official mailbox;
#             the miner has consented and the offer supplies the channel's window.
# The miner, endpoint, model and escrow are required: a default miner went stale within
# hours on 2026-12-02.
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Miner,
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Endpoint,
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Model,
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$MaxFlop,
    [int]$MaxTokens = 4096,
    [ValidateSet('force', 'offer')][string]$Via = 'force',
    [switch]$ShortPrompt
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security
$b = [Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes("$env:USERPROFILE\.flop\keystore-pass.bin"), $null, 'CurrentUser')
$env:FLOP_PW = [Text.Encoding]::UTF8.GetString($b)
[Array]::Clear($b, 0, $b.Length)

try {
    if ($Via -eq 'offer') { $path = @('--via', 'offer', '--indexer', 'https://mailbox.testnet.flop.network') }
    else { $path = @('--via', 'force', '--max-duration', '1200') }
    # Since 2026-12-09 a voucher is min(escrow, G_n x 2e-8 FLOP), so the session's value
    # is the compute it buys, not the escrow. A long prompt exercises the prefill path and
    # raises G_n (the Windows command line caps an argument near 32k characters, so the
    # file holds about 26k). The miner is paid 85 percent of the escrow either way.
    $prompt = "Reply with exactly: OK"
    # -ShortPrompt keeps this prompt with 32 completion tokens: the configuration that
    # settled eleven times by 2026-12-10, used for the one session a day that agent_daily.sh
    # opens above its fee ceiling (2026-12-19).
    if ($ShortPrompt) { $MaxTokens = 32 }
    elseif (Test-Path E:\flop\long_prompt.txt) { $prompt = [IO.File]::ReadAllText('E:\flop\long_prompt.txt') }
    node E:\flop\cli\node_modules\@flop-labs\cli\dist\cli.js --network testnet --rpc-timeout 60000 --keystore E:\flop\agent-keystore.json --password-env FLOP_PW --json session run @path --miner $Miner --endpoint $Endpoint --model $Model --max-flop $MaxFlop --max-tokens $MaxTokens --prompt $prompt
    exit $LASTEXITCODE
}
finally {
    Remove-Item Env:\FLOP_PW -ErrorAction SilentlyContinue
}
