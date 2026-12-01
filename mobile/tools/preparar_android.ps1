# Ajusta el AndroidManifest que genera "flutter create":
#   - permiso de internet (en el modo release no viene incluido),
#   - tráfico HTTP (el servidor del centro corre en la red local, sin HTTPS),
#   - nombre de la app en el teléfono.
# Ejecutar una sola vez, desde cualquier carpeta:  .\tools\preparar_android.ps1
$ruta = Join-Path $PSScriptRoot "..\android\app\src\main\AndroidManifest.xml"
if (-not (Test-Path $ruta)) {
  Write-Host "No encuentro $ruta. Ejecuta primero flutter create (ver README)." -ForegroundColor Red
  exit 1
}
$m = [System.IO.File]::ReadAllText($ruta)
if ($m -notmatch 'android.permission.INTERNET') {
  $m = $m -replace '<application', "<uses-permission android:name=`"android.permission.INTERNET`" />`r`n    <application"
}
if ($m -notmatch 'usesCleartextTraffic') {
  $m = $m -replace '<application', '<application android:usesCleartextTraffic="true"'
}
$m = $m -replace 'android:label="[^"]*"', 'android:label="AgroAcopio"'
[System.IO.File]::WriteAllText($ruta, $m, (New-Object System.Text.UTF8Encoding $false))
Write-Host "AndroidManifest.xml listo." -ForegroundColor Green
