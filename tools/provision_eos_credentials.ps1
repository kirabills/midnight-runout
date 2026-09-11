param(
    [string]$ClientSecret = $env:EOS_CLIENT_SECRET,
    [string]$EncryptionKey = $env:EOS_ENCRYPTION_KEY
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($ClientSecret)) {
    throw 'Defina EOS_CLIENT_SECRET ou informe -ClientSecret.'
}

$projectRoot = Split-Path -Parent $PSScriptRoot
$credentialsPath = Join-Path $projectRoot 'eos_credentials.local.cfg'
$secretLiteral = ConvertTo-Json $ClientSecret -Compress
$lines = @(
    '[eos]'
    "client_secret=$secretLiteral"
)

if (-not [string]::IsNullOrWhiteSpace($EncryptionKey)) {
    $encryptionLiteral = ConvertTo-Json $EncryptionKey -Compress
    $lines += "encryption_key=$encryptionLiteral"
}

$contents = ($lines -join "`n") + "`n"
$utf8WithoutBom = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText($credentialsPath, $contents, $utf8WithoutBom)
Write-Host "Credenciais EOS locais gravadas em $credentialsPath."
