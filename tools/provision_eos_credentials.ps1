param(
    [string]$ClientSecret = $env:EOS_CLIENT_SECRET,
    [string]$EncryptionKey = $env:EOS_ENCRYPTION_KEY
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($ClientSecret)) {
    throw 'Defina EOS_CLIENT_SECRET ou informe -ClientSecret.'
}

if (-not [string]::IsNullOrWhiteSpace($EncryptionKey) -and $EncryptionKey -notmatch '^[0-9A-Fa-f]{64}$') {
    throw 'EOS_ENCRYPTION_KEY deve conter exatamente 64 caracteres hexadecimais.'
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
if ([string]::IsNullOrWhiteSpace($EncryptionKey)) {
    Write-Warning 'Login EOS habilitado, mas Cloud Save continuará desabilitado até definir EOS_ENCRYPTION_KEY com 64 caracteres hexadecimais.'
} else {
    Write-Host 'Login EOS e chave do Cloud Save configurados.'
}
