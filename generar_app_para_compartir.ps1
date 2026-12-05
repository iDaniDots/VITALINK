$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (-not (Test-Path 'lib/firebase_options.dart')) { throw 'Falta tu configuracion Firebase. Copia la actualizacion dentro del proyecto que ya funcionaba; no uses esta carpeta como proyecto independiente.' }
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'habilitar_bluetooth.ps1')
if ($LASTEXITCODE -ne 0) { throw 'No se pudieron preparar los permisos.' }
& flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'No se pudieron descargar las dependencias.' }
& flutter analyze
if ($LASTEXITCODE -ne 0) { throw 'El analisis encontro problemas. Comparte la salida para corregirlos.' }
& flutter test
if ($LASTEXITCODE -ne 0) { throw 'Hay pruebas pendientes de corregir. Comparte la salida antes de continuar.' }
& flutter build apk --debug
if ($LASTEXITCODE -ne 0) { throw 'No se pudo generar la app. Comparte el error.' }
$destination = Join-Path $PSScriptRoot 'para_compartir'
New-Item -ItemType Directory -Path $destination -Force | Out-Null
Copy-Item 'build/app/outputs/flutter-apk/app-debug.apk' (Join-Path $destination 'VITALINK.apk') -Force
Write-Host ''
Write-Host 'App generada: para_compartir\VITALINK.apk'
Write-Host 'Envia ese archivo como documento al equipo. Ella debe instalarlo en su telefono Android.'
