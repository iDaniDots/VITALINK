$ErrorActionPreference = 'Stop'
$manifestPath = Join-Path $PSScriptRoot 'android/app/src/main/AndroidManifest.xml'
if (-not (Test-Path $manifestPath)) { throw 'Copia este script a la raiz de tu proyecto Flutter actual (junto a pubspec.yaml).' }
$text = [System.IO.File]::ReadAllText($manifestPath)
$entries = @(
  @('android.hardware.bluetooth_le', '<uses-feature android:name="android.hardware.bluetooth_le" android:required="false" />'),
  @('android.permission.BLUETOOTH_SCAN', '<uses-permission android:name="android.permission.BLUETOOTH_SCAN" android:usesPermissionFlags="neverForLocation" />'),
  @('android.permission.BLUETOOTH_CONNECT', '<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />'),
  @('android.permission.BLUETOOTH', '<uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />'),
  @('android.permission.BLUETOOTH_ADMIN', '<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />'),
  @('android.permission.ACCESS_FINE_LOCATION', '<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" android:maxSdkVersion="30" />'),
  @('android.permission.ACCESS_COARSE_LOCATION', '<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" android:maxSdkVersion="28" />')
)
$added = @()
foreach ($entry in $entries) {
  $pattern = 'android:name\s*=\s*["'']' + [regex]::Escape($entry[0]) + '["'']'
  if ($text -notmatch $pattern) { $added += '    ' + $entry[1] }
}
if ($added.Count -gt 0) {
  if ($text -notmatch '<application\b') { throw 'No se encontro application en el manifiesto. No se modifico el archivo.' }
  $matcher = [regex]::new('<application\b')
  $updated = $matcher.Replace($text, (($added -join "`r`n") + "`r`n    <application"), 1)
  [xml]$validated = $updated
  $backup = $manifestPath + '.antes_bluetooth.bak'
  if (-not (Test-Path $backup)) { Copy-Item $manifestPath $backup }
  [System.IO.File]::WriteAllText($manifestPath, $updated, (New-Object System.Text.UTF8Encoding($false)))
  Write-Host 'Permisos Bluetooth agregados. Se conservaron la configuracion Android y Firebase.'
} else { Write-Host 'Los permisos Bluetooth ya estaban presentes.' }
