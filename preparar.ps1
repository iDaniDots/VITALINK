$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
function Run-Flutter {
    param([string[]]$FlutterArgs)
    & flutter @FlutterArgs
    if ($LASTEXITCODE -ne 0) { throw "Flutter falló. Revisa el mensaje anterior." }
}
# Genera plataformas sin sobrescribir los archivos Dart existentes.
Run-Flutter -FlutterArgs @('create', '--project-name', 'auxilio_pmv', '--platforms', 'android,web', '.')
# El test de contador generado por Flutter no pertenece a esta aplicación.
if (Test-Path 'test/widget_test.dart') {
    $generated = Get-Content 'test/widget_test.dart' -Raw
    if ($generated -match 'Counter increments smoke test') {
        Remove-Item 'test/widget_test.dart'
    }
}
$manifestPath = 'android/app/src/main/AndroidManifest.xml'
$manifest = Get-Content $manifestPath -Raw
if ($manifest -notmatch 'android.intent.action.TTS_SERVICE') {
    $ttsQuery = @'
    <queries>
        <intent>
            <action android:name="android.intent.action.TTS_SERVICE" />
        </intent>
    </queries>
'@
    $manifest = $manifest.Replace('</manifest>', "$ttsQuery`n</manifest>")
    [System.IO.File]::WriteAllText((Join-Path $PSScriptRoot $manifestPath), $manifest, [System.Text.UTF8Encoding]::new($false))
}
# Firebase Auth necesita internet también en el APK de entrega.
$manifest = Get-Content $manifestPath -Raw
if ($manifest -notmatch 'android.permission.INTERNET') {
    $manifest = $manifest.Replace('<application', '<uses-permission android:name="android.permission.INTERNET" />' + "`n    <application")
    [System.IO.File]::WriteAllText((Join-Path $PSScriptRoot $manifestPath), $manifest, [System.Text.UTF8Encoding]::new($false))
}
# url_launcher 6.3.3 requiere Android SDK mínimo 24.
$gradlePath = 'android/app/build.gradle.kts'
if (Test-Path $gradlePath) {
    $gradle = Get-Content $gradlePath -Raw
    $gradle = $gradle.Replace('minSdk = flutter.minSdkVersion', 'minSdk = 24')
    [System.IO.File]::WriteAllText((Join-Path $PSScriptRoot $gradlePath), $gradle, [System.Text.UTF8Encoding]::new($false))
}
Run-Flutter -FlutterArgs @('pub', 'get')
Write-Host 'Preparación lista. Ahora ejecuta: flutter analyze'
Write-Host 'Luego: flutter test'
Write-Host 'Para cuentas reales sigue CONFIGURAR_CUENTAS.md (Firebase y Google).'
Write-Host 'Para abrir: flutter run -d edge'
