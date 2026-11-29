# Pruebas de las garantías del servidor, hablando directamente con la API (como lo haría
# alguien que se salta la web y la app).
#
# IMPORTANTE: las pruebas modifican datos. Ejecútalas contra una COPIA, no contra pb_data/:
#   1) En backend/:  .\pocketbase.exe serve --dir=pb_data_pruebas --http=127.0.0.1:8091
#      (la primera vez crea esa carpeta y carga los datos de prueba)
#   2) En otra terminal:  .\tests\probar.ps1
param([string]$Base = "http://127.0.0.1:8091")

$script:ok = 0
$script:fallos = 0

function Llamar($metodo, $ruta, $cuerpo = $null) {
  $p = @{ Method = $metodo; Uri = "$Base$ruta"; ContentType = "application/json" }
  if ($null -ne $cuerpo) { $p.Body = ($cuerpo | ConvertTo-Json -Depth 5) }
  try {
    $d = Invoke-RestMethod @p
    return [pscustomobject]@{ Ok = $true; Datos = $d; Mensaje = "" }
  } catch {
    $m = $_.Exception.Message
    if ($_.ErrorDetails -and $_.ErrorDetails.Message) {
      try { $m = ($_.ErrorDetails.Message | ConvertFrom-Json).message } catch { $m = $_.ErrorDetails.Message }
    }
    return [pscustomobject]@{ Ok = $false; Datos = $null; Mensaje = $m }
  }
}

function Debe-Fallar($nombre, $r) {
  if (-not $r.Ok) { Write-Host "[OK]    $nombre  ->  $($r.Mensaje)" -ForegroundColor Green; $script:ok++ }
  else { Write-Host "[FALLO] $nombre  (la API lo aceptó y no debía)" -ForegroundColor Red; $script:fallos++ }
}
function Debe-Pasar($nombre, $r) {
  if ($r.Ok) { Write-Host "[OK]    $nombre" -ForegroundColor Green; $script:ok++ }
  else { Write-Host "[FALLO] $nombre  (la API lo rechazó: $($r.Mensaje))" -ForegroundColor Red; $script:fallos++ }
}
function Debe-Ser($nombre, $condicion, $detalle = "") {
  if ($condicion) { Write-Host "[OK]    $nombre" -ForegroundColor Green; $script:ok++ }
  else { Write-Host "[FALLO] $nombre  $detalle" -ForegroundColor Red; $script:fallos++ }
}

function Buscar($coleccion, $campo, $valor) {
  $f = [uri]::EscapeDataString("$campo='$valor'")
  return (Llamar GET "/api/collections/$coleccion/records?filter=$f&perPage=1").Datos.items[0]
}

# Lanza $n peticiones POST casi simultáneas y devuelve cuántas fueron aceptadas.
function En-Paralelo($ruta, $cuerpo, $n) {
  $json = $cuerpo | ConvertTo-Json -Depth 5
  $trabajos = 1..$n | ForEach-Object {
    Start-Job -ScriptBlock {
      param($u, $j)
      try { Invoke-RestMethod -Method Post -Uri $u -ContentType "application/json" -Body $j | Out-Null; "OK" } catch { "ERROR" }
    } -ArgumentList "$Base$ruta", $json
  }
  $res = $trabajos | Wait-Job | Receive-Job
  $trabajos | Remove-Job
  return @($res | Where-Object { $_ -eq "OK" }).Count
}

$hoy = (Get-Date).ToString("yyyy-MM-dd")
$manana = (Get-Date).AddDays(1).ToString("yyyy-MM-dd")
$ayer = (Get-Date).AddDays(-1).ToString("yyyy-MM-dd")

try { $null = Invoke-RestMethod "$Base/api/health" } catch { Write-Host "No hay servidor en $Base. Lee el encabezado de este archivo." -ForegroundColor Red; exit 2 }

$tomate = Buscar productos nombre Tomate
$rosa = Buscar productores codigo PRD-0006
$pedro = Buscar productores codigo PRD-0001
$maria = Buscar productores codigo PRD-0002
$ana = Buscar productores codigo PRD-0004

Write-Host "`n== Datos de prueba ==" -ForegroundColor Cyan
$lotes = (Llamar GET "/api/collections/lotes/records?perPage=100").Datos
Debe-Ser "12 lotes cargados" ($lotes.totalItems -eq 12) "(hay $($lotes.totalItems))"
Debe-Ser "6 productores" ((Llamar GET "/api/collections/productores/records?perPage=1").Datos.totalItems -eq 6)

Write-Host "`n== 1. Orden del proceso ==" -ForegroundColor Cyan
Debe-Fallar "un lote no puede nacer aceptado" (Llamar POST "/api/collections/lotes/records" @{ productor = $rosa.id; producto = $tomate.id; cantidad_estimada = 50; fecha_prevista = $manana; estado = "aceptado" })
Debe-Fallar "cantidad estimada 0" (Llamar POST "/api/collections/lotes/records" @{ productor = $rosa.id; producto = $tomate.id; cantidad_estimada = 0; fecha_prevista = $manana })
Debe-Fallar "fecha prevista anterior a hoy" (Llamar POST "/api/collections/lotes/records" @{ productor = $rosa.id; producto = $tomate.id; cantidad_estimada = 50; fecha_prevista = $ayer })
$r = Llamar POST "/api/collections/lotes/records" @{ productor = $rosa.id; producto = $tomate.id; cantidad_estimada = 100; fecha_prevista = $hoy; codigo = "HACK" }
Debe-Pasar "crear un lote válido" $r
$nuevo = $r.Datos
Debe-Ser "el código lo genera el servidor (ignora el enviado)" ($nuevo.codigo -like "LOT-*") "(código: $($nuevo.codigo))"
Debe-Ser "nace en anunciado" ($nuevo.estado -eq "anunciado")
$url = "/api/collections/lotes/records/$($nuevo.id)"
Debe-Fallar "saltar de anunciado a aceptado" (Llamar PATCH $url @{ estado = "aceptado"; calidad = "A" })
Debe-Fallar "fijar el peso sin pasar a recibido" (Llamar PATCH $url @{ peso_bruto = 50 })
Debe-Fallar "recibir con recipiente >= bruto" (Llamar PATCH $url @{ estado = "recibido"; peso_bruto = 10; peso_recipiente = 10 })
Debe-Pasar "recibir con pesos válidos" (Llamar PATCH $url @{ estado = "recibido"; peso_bruto = 100; peso_recipiente = 10 })
Debe-Fallar "cambiar el peso ya recibido (valores congelados)" (Llamar PATCH $url @{ peso_bruto = 200 })
Debe-Fallar "saltar de recibido a aceptado" (Llamar PATCH $url @{ estado = "aceptado"; calidad = "A" })
Debe-Pasar "pasar a control" (Llamar PATCH $url @{ estado = "en_control" })
Debe-Fallar "aceptar sin calidad" (Llamar PATCH $url @{ estado = "aceptado" })
Debe-Fallar "rechazar sin motivo" (Llamar PATCH $url @{ estado = "rechazado" })
Debe-Fallar "fijar la calidad sin aceptar" (Llamar PATCH $url @{ calidad = "A" })
Debe-Pasar "aceptar con calidad B (el precio enviado se ignora)" (Llamar PATCH $url @{ estado = "aceptado"; calidad = "B"; precio_kg = 999 })
$l = (Llamar GET $url).Datos
Debe-Ser "el precio por kilo se copió del producto" ($l.precio_kg -eq $tomate.precio_kg) "(precio del lote: $($l.precio_kg))"
Debe-Fallar "cambiar la calidad de un lote aceptado" (Llamar PATCH $url @{ calidad = "A" })
Debe-Fallar "un lote aceptado no cambia de etapa" (Llamar PATCH $url @{ estado = "rechazado"; motivo_rechazo = "x" })
$cancelable = Buscar lotes codigo LOT-0007
Debe-Fallar "cancelar un lote ya recibido" (Llamar PATCH "/api/collections/lotes/records/$($cancelable.id)" @{ estado = "cancelado" })
Debe-Fallar "cambiar el código de un lote" (Llamar PATCH $url @{ codigo = "LOT-9999" })
$anunciado = Buscar lotes codigo LOT-0009
Debe-Pasar "cancelar un lote anunciado" (Llamar PATCH "/api/collections/lotes/records/$($anunciado.id)" @{ estado = "cancelado" })

Write-Host "`n== 2. Historial escrito solo por el servidor ==" -ForegroundColor Cyan
$f = [uri]::EscapeDataString("lote='$($nuevo.id)'")
$evs = (Llamar GET "/api/collections/eventos/records?filter=$f&sort=created").Datos.items
Debe-Ser "el lote tiene 4 eventos (anunciado, recibido, en_control, aceptado)" (($evs | ForEach-Object { $_.estado_nuevo }) -join "," -eq "anunciado,recibido,en_control,aceptado") "($(($evs | ForEach-Object { $_.estado_nuevo }) -join ','))"
Debe-Fallar "crear un evento por la API" (Llamar POST "/api/collections/eventos/records" @{ lote = $nuevo.id; estado_nuevo = "aceptado" })
Debe-Fallar "editar un evento" (Llamar PATCH "/api/collections/eventos/records/$($evs[0].id)" @{ nota = "x" })
Debe-Fallar "borrar un evento" (Llamar DELETE "/api/collections/eventos/records/$($evs[0].id)")

Write-Host "`n== 3 y 4. Existencias y primero vence, primero sale ==" -ForegroundColor Cyan
$pv = (Llamar GET "/api/collections/puntos_venta/records?perPage=1").Datos.items[0]
function Despacho($codigo, $kg) { $lt = Buscar lotes codigo $codigo; return Llamar POST "/api/collections/despachos/records" @{ lote = $lt.id; punto_venta = $pv.id; cantidad = $kg } }
Debe-Fallar "despachar más de lo que tiene el lote" (Despacho LOT-0002 1000)
Debe-Fallar "despachar el lote que vence después (LOT-0001) mientras LOT-0002 tiene existencias" (Despacho LOT-0001 10)
Debe-Fallar "despachar un lote vencido (LOT-0006)" (Despacho LOT-0006 10)
Debe-Fallar "despachar un lote no aceptado (LOT-0007)" (Despacho LOT-0007 10)
Debe-Fallar "despachar cantidad 0" (Despacho LOT-0002 0)
Debe-Pasar "despachar 10 kg del lote que vence primero (LOT-0002)" (Despacho LOT-0002 10)
$lt2 = Buscar lotes codigo LOT-0002
$cuerpo = @{ lote = $lt2.id; punto_venta = $pv.id; cantidad = 40 }
$aceptados = En-Paralelo "/api/collections/despachos/records" $cuerpo 2
Debe-Ser "dos despachos simultáneos de 40 kg con 60 disponibles: solo uno se acepta" ($aceptados -eq 1) "(se aceptaron $aceptados)"
Debe-Fallar "los despachos no se editan" (Llamar PATCH "/api/collections/despachos/records/$((Llamar GET '/api/collections/despachos/records?perPage=1').Datos.items[0].id)" @{ cantidad = 1 })

Write-Host "`n== 5. Pagos ==" -ForegroundColor Cyan
Debe-Fallar "pago mayor que el saldo (María debe 147.00)" (Llamar POST "/api/collections/pagos/records" @{ productor = $maria.id; monto = 147.01 })
Debe-Fallar "pago de 0" (Llamar POST "/api/collections/pagos/records" @{ productor = $maria.id; monto = 0 })
Debe-Fallar "pago con tres decimales" (Llamar POST "/api/collections/pagos/records" @{ productor = $maria.id; monto = 1.005 })
Debe-Fallar "pagar a quien no debe nada (Ana)" (Llamar POST "/api/collections/pagos/records" @{ productor = $ana.id; monto = 1 })
$aceptados = En-Paralelo "/api/collections/pagos/records" @{ productor = $pedro.id; monto = 100 } 2
Debe-Ser "dos pagos simultáneos de 100 con saldo 167.20: solo uno se acepta" ($aceptados -eq 1) "(se aceptaron $aceptados)"
$pagoId = (Llamar GET "/api/collections/pagos/records?perPage=1").Datos.items[0].id
Debe-Fallar "los pagos no se editan" (Llamar PATCH "/api/collections/pagos/records/$pagoId" @{ monto = 1 })
Debe-Fallar "los pagos no se borran" (Llamar DELETE "/api/collections/pagos/records/$pagoId")

Write-Host "`n== 7. Códigos, teléfono y borrado ==" -ForegroundColor Cyan
Debe-Fallar "cambiar el código de un productor" (Llamar PATCH "/api/collections/productores/records/$($rosa.id)" @{ codigo = "PRD-9999" })
$r = Llamar POST "/api/collections/productores/records" @{ nombre = "Prueba"; telefono = "50000001"; codigo = "XXX" }
Debe-Pasar "crear un productor" $r
Debe-Ser "el código del productor lo asigna el servidor" ($r.Datos.codigo -like "PRD-*") "(código: $($r.Datos.codigo))"
Debe-Fallar "teléfono con 7 dígitos" (Llamar POST "/api/collections/productores/records" @{ nombre = "X"; telefono = "5000000" })
Debe-Fallar "teléfono repetido" (Llamar POST "/api/collections/productores/records" @{ nombre = "X"; telefono = "50000001" })
Debe-Pasar "borrar un productor sin registros asociados" (Llamar DELETE "/api/collections/productores/records/$($r.Datos.id)")
Debe-Fallar "borrar un productor con lotes" (Llamar DELETE "/api/collections/productores/records/$($pedro.id)")
Debe-Fallar "borrar un producto con lotes" (Llamar DELETE "/api/collections/productos/records/$($tomate.id)")
Debe-Fallar "borrar un lote" (Llamar DELETE $url)

Write-Host "`n== Consultas calculadas por el servidor ==" -ForegroundColor Cyan
$cuenta = (Llamar GET "/api/agro/productores/$($ana.id)/cuenta").Datos
Debe-Ser "cuenta de Ana: saldo 0" ($cuenta.saldo -eq 0) "(saldo: $($cuenta.saldo))"
$inv = (Llamar GET "/api/agro/inventario").Datos
Debe-Ser "inventario con 4 productos" ($inv.Count -eq 4)
$res = (Llamar GET "/api/agro/resumen").Datos
Debe-Ser "resumen con deuda total" ($res.deuda_total -gt 0) "(deuda: $($res.deuda_total))"

Write-Host "`nResultado: $script:ok correctas, $script:fallos con fallo." -ForegroundColor $(if ($script:fallos -eq 0) { "Green" } else { "Red" })
if ($script:fallos -gt 0) { exit 1 }
