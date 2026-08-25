param(
    [string]$ClientId = $env:EOS_CLIENT_ID
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$gradlePath = Join-Path $projectRoot 'android/build/build.gradle'
$activityPath = Join-Path $projectRoot 'android/build/src/main/java/com/godot/game/GodotApp.java'
$aarPath = Join-Path $projectRoot 'addons/epic-online-services-godot/bin/android/eossdk-StaticSTDC-release.aar'

foreach ($requiredPath in @($gradlePath, $activityPath, $aarPath)) {
    if (-not (Test-Path -LiteralPath $requiredPath)) {
        throw "Arquivo obrigatório não encontrado: $requiredPath"
    }
}

$gradle = Get-Content -LiteralPath $gradlePath -Raw
if ($gradle -notmatch 'eossdk-StaticSTDC-release\.aar') {
    $dependencyAnchor = '    implementation "androidx.documentfile:documentfile:$versions.documentfileVersion"'
    $dependencies = @'


    // Epic Online Services Android runtime used by the EOSG GDExtension.
    implementation 'androidx.appcompat:appcompat:1.7.0'
    implementation 'androidx.constraintlayout:constraintlayout:2.2.1'
    implementation 'androidx.security:security-crypto:1.1.0'
    implementation 'androidx.browser:browser:1.8.0'
    implementation 'androidx.webkit:webkit:1.14.0'
    implementation files('../../addons/epic-online-services-godot/bin/android/eossdk-StaticSTDC-release.aar')
    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.5'
'@
    $gradle = $gradle.Replace($dependencyAnchor, $dependencyAnchor + $dependencies)
}
if ($gradle -notmatch 'eos_login_protocol_scheme') {
    $configAnchor = "        missingDimensionStrategy 'products', 'template'"
    $config = @'


        String eosClientId = System.getenv('EOS_CLIENT_ID') ?: 'unconfigured'
        resValue('string', 'eos_login_protocol_scheme', 'eos.' + eosClientId.toLowerCase())
'@
    $gradle = $gradle.Replace($configAnchor, $configAnchor + $config)
}
if ($gradle -notmatch "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs") {
    $aarAnchor = "    implementation files('../../addons/epic-online-services-godot/bin/android/eossdk-StaticSTDC-release.aar')"
    $gradle = $gradle.Replace($aarAnchor, $aarAnchor + "`r`n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.5'")
}
Set-Content -LiteralPath $gradlePath -Value $gradle -Encoding utf8NoBOM

if ($gradle -notmatch 'coreLibraryDesugaringEnabled true') {
    $compileAnchor = '    compileOptions {'
    $gradle = $gradle.Replace($compileAnchor, $compileAnchor + "`r`n        coreLibraryDesugaringEnabled true")
    Set-Content -LiteralPath $gradlePath -Value $gradle -Encoding utf8NoBOM
}

$activity = Get-Content -LiteralPath $activityPath -Raw
if ($activity -notmatch 'com\.epicgames\.mobile\.eossdk\.EOSSDK') {
    $activity = $activity.Replace('package com.godot.game;', "package com.godot.game;`r`n`r`nimport com.epicgames.mobile.eossdk.EOSSDK;")
}
if ($activity -notmatch 'System\.loadLibrary\("EOSSDK"\)') {
    $activity = $activity.Replace("public class GodotApp extends GodotActivity {`r`n`tstatic {", "public class GodotApp extends GodotActivity {`r`n`tstatic {`r`n`t`tSystem.loadLibrary(`"EOSSDK`");")
}
if ($activity -notmatch 'EOSSDK\.init\(this\)') {
    $activity = $activity.Replace("`t`tEdgeToEdge.enable(this);", "`t`tEdgeToEdge.enable(this);`r`n`t`tEOSSDK.init(this);")
}
Set-Content -LiteralPath $activityPath -Value $activity -Encoding utf8NoBOM

if (-not [string]::IsNullOrWhiteSpace($ClientId)) {
    Write-Host 'EOS Android configurado; EOS_CLIENT_ID será lido durante o build.'
} else {
    Write-Host 'EOS Android configurado. Defina EOS_CLIENT_ID antes de builds que usem Account Portal.'
}
