$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$envPath = Join-Path $projectRoot '.env'
$hadEnv = Test-Path -LiteralPath $envPath
$originalBytes = if ($hadEnv) { [System.IO.File]::ReadAllBytes($envPath) } else { $null }
$publicKeys = @('CLERK_PUBLISHABLE_KEY','SUPABASE_URL','SUPABASE_ANON_KEY','MAPBOX_ACCESS_TOKEN','DEMO_MODE')
$publicLines = @()
if ($hadEnv) {
    foreach ($line in [System.IO.File]::ReadAllLines($envPath)) {
        if ($line -match '^\s*([A-Z_]+)\s*=') {
            if ($publicKeys -contains $Matches[1]) { $publicLines += $line }
        }
    }
}
if (-not ($publicLines | Where-Object { $_ -match '^\s*DEMO_MODE\s*=' })) {
    $publicLines += 'DEMO_MODE=true'
}
Push-Location $projectRoot
try {
    # Keep the APK asset public-only; restore local development config afterward.
    # Do not print configuration values or copy server keys into build output.
    [System.IO.File]::WriteAllLines($envPath,$publicLines,[System.Text.UTF8Encoding]::new($false))
    flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/debug-info
    if ($LASTEXITCODE -ne 0) { throw 'Build APK gagal. Lihat pesan build di atas.' }
    python scripts/inspect_apk.py
    if ($LASTEXITCODE -ne 0) { throw 'Pemeriksaan APK gagal. Jangan distribusikan artefak ini.' }
    Get-ChildItem -LiteralPath (Join-Path $projectRoot 'build/app/outputs/flutter-apk') -Filter '*.apk' |
        Select-Object Name,@{Name='SizeMB';Expression={[math]::Round($_.Length/1000000,2)}},@{Name='SizeMiB';Expression={[math]::Round($_.Length/1MB,2)}}
} finally {
    if ($hadEnv) {
        [System.IO.File]::WriteAllBytes($envPath,$originalBytes)
    } else {
        # Leave a safe public example instead of deleting a newly created file.
        [System.IO.File]::WriteAllText($envPath,"DEMO_MODE=true`n",[System.Text.UTF8Encoding]::new($false))
    }
    Pop-Location
}
