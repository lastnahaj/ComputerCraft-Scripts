param(
    [string]$OutputDirectory = 'cc-mek-scada-v1.11.1',
    [ValidateSet('all', 'reactor-plc', 'rtu', 'supervisor', 'coordinator', 'pocket')]
    [string]$Role = 'all'
)

$ErrorActionPreference = 'Stop'
$release = 'v1.11.1'
$base = "https://github.com/MikaylaFischler/cc-mek-scada/releases/download/$release"
$hashes = [ordered]@{
    common        = '97a572490463aa39c84c95ae42e50f04df8c0e3f41eeea66aafdda449268083f'
    'reactor-plc' = '7b3480d4d505c7b205d917c7034392b25c017fae3e8e2ece186fea5f470d4b42'
    rtu           = '1e9ae6ce3f11d8e1a1c33c72735c929c3d5916c40578e43e720dba643f88b2f4'
    supervisor    = '7052a773a095f876a68220eee9702a49b5a5f0befb06b5556e057826aeb44243'
    coordinator   = '6323719e9264e894787ddf862f953fa28aea8383c421be30583d7105a341f774'
    pocket        = 'ef90d2d81901e9198e3c8c90ad108f053b1ef55ef1dfcc0aa8141eee3c9f81cd'
}

$destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
if (Test-Path -LiteralPath $destination) { throw "Destination already exists: $destination" }
$parent = Split-Path -Parent $destination
if (-not (Test-Path -LiteralPath $parent -PathType Container)) { throw "Parent directory does not exist: $parent" }
$stage = Join-Path $parent ('.scada-download-' + [Guid]::NewGuid())
$roles = if ($Role -eq 'all') { $hashes.Keys } else { 'common', $Role }

New-Item -ItemType Directory -Path $stage | Out-Null
try {
    foreach ($component in $roles) {
        $name = "${component}_$release.lua"
        $file = Join-Path $stage $name
        Invoke-WebRequest -Uri "$base/$name" -OutFile $file -UseBasicParsing
        if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ine $hashes[$component]) {
            throw "SHA-256 mismatch for $name"
        }
        Write-Output "Verified $name"
    }
    if (Test-Path -LiteralPath $destination) { throw "Destination already exists: $destination" }
    [IO.Directory]::Move($stage, $destination)
    Write-Output "Bundles saved to $destination"
}
finally {
    if (Test-Path -LiteralPath $stage) {
        foreach ($component in $roles) {
            $file = Join-Path $stage "${component}_$release.lua"
            if (Test-Path -LiteralPath $file -PathType Leaf) { Remove-Item -LiteralPath $file }
        }
        Remove-Item -LiteralPath $stage
    }
}
