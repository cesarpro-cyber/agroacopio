// Utilidades compartidas por los hooks y las rutas.
// Los handlers de PocketBase corren aislados: no ven variables del archivo, así que
// cada handler hace  const lib = require(`${__hooks}/lib.js`)  (este archivo no termina
// en .pb.js, por eso PocketBase no lo ejecuta como hook por su cuenta).

// Etapas permitidas. Un lote aceptado, rechazado o cancelado ya no cambia de etapa.
const TRANSICIONES = {
  anunciado: ["recibido", "cancelado"],
  recibido: ["en_control"],
  en_control: ["aceptado", "rechazado"],
  aceptado: [],
  rechazado: [],
  cancelado: [],
}

// La calidad paga un porcentaje del precio del producto.
const FACTORES = { A: 1.0, B: 0.7, C: 0.4 }

// Un lote "por vencer" vence dentro de este número de días (o menos).
const DIAS_POR_VENCER = 3

const EPS = 1e-9

function error(mensaje) {
  return new BadRequestError(mensaje)
}

// ------------------------------------------------------------------ fechas
function pad(n, ancho) {
  let s = String(n)
  while (s.length < ancho) s = "0" + s
  return s
}

// "2026-11-28 15:20:10.123Z" (formato de PocketBase) -> Date
function parseFecha(texto) {
  if (!texto) return null
  const d = new Date(String(texto).replace(" ", "T"))
  return isNaN(d.getTime()) ? null : d
}

// Día local en formato AAAA-MM-DD
function diaTexto(d) {
  return d.getFullYear() + "-" + pad(d.getMonth() + 1, 2) + "-" + pad(d.getDate(), 2)
}

function hoy() {
  return diaTexto(new Date())
}

function sumarDias(d, n) {
  const r = new Date(d.getTime())
  r.setDate(r.getDate() + n)
  return r
}

// Date -> texto que PocketBase guarda en los campos date
function fechaSql(d) {
  return d.toISOString().replace("T", " ")
}

function ahoraSql() {
  return fechaSql(new Date())
}

// ------------------------------------------------------------------ dinero
function aCentavos(x) {
  return Math.round(x * 100)
}

function dinero(centavos) {
  return centavos / 100
}

function formato(n) {
  return (Math.round(n * 100) / 100).toFixed(2)
}

// ------------------------------------------------------------------ códigos
// Código siguiente: PRD-0001, LOT-0001... Se calcula dentro de la transacción de
// guardado, por lo que dos altas simultáneas no pueden obtener el mismo número.
function siguienteCodigo(app, coleccion, prefijo, ancho) {
  const todos = app.findAllRecords(coleccion)
  let max = 0
  for (let i = 0; i < todos.length; i++) {
    const m = String(todos[i].getString("codigo")).match(/(\d+)$/)
    if (m) max = Math.max(max, parseInt(m[1], 10))
  }
  return prefijo + "-" + pad(max + 1, ancho)
}

// ------------------------------------------------------------------ eventos
function registrarEvento(app, lote, anterior, nuevo, nota) {
  const ev = new Record(app.findCollectionByNameOrId("eventos"))
  ev.set("lote", lote.id)
  ev.set("estado_anterior", anterior)
  ev.set("estado_nuevo", nuevo)
  ev.set("nota", nota || "")
  app.save(ev)
}

// ------------------------------------------------------------------ cálculos
// Todo lo siguiente se calcula, nunca se guarda.

function pesoNeto(lote) {
  return lote.getFloat("peso_bruto") - lote.getFloat("peso_recipiente")
}

// Valor de un lote aceptado, en centavos: neto * precio por kilo * factor de calidad
function valorCentavos(lote) {
  const factor = FACTORES[lote.getString("calidad")] || 0
  return aCentavos(pesoNeto(lote) * lote.getFloat("precio_kg") * factor)
}

function totalDespachado(app, loteId) {
  const ds = app.findAllRecords("despachos", $dbx.hashExp({ lote: loteId }))
  let t = 0
  for (let i = 0; i < ds.length; i++) t += ds[i].getFloat("cantidad")
  return t
}

// Vencimiento = fecha de recepción + vida útil del producto (en días).
// Se compara por día: un lote vence "el día X" y está vencido a partir del día siguiente.
function infoLote(app, lote, producto) {
  if (!producto) producto = app.findRecordById("productos", lote.getString("producto"))
  const neto = pesoNeto(lote)
  const despachado = totalDespachado(app, lote.id)
  const recepcion = parseFecha(lote.getString("fecha_recepcion"))
  const vence = recepcion ? diaTexto(sumarDias(recepcion, producto.getInt("vida_util_dias"))) : ""
  const hoyTexto = hoy()
  const diasRestantes = vence ? Math.round((new Date(vence + "T00:00:00").getTime() - new Date(hoyTexto + "T00:00:00").getTime()) / 86400000) : null
  return {
    neto: neto,
    despachado: despachado,
    existencia: Math.max(0, neto - despachado),
    vence: vence,
    vencido: vence !== "" && hoyTexto > vence,
    dias_restantes: diasRestantes,
    por_vencer: vence !== "" && hoyTexto <= vence && diasRestantes <= DIAS_POR_VENCER,
  }
}

// Cuenta de un productor: acredita sus lotes aceptados, descuenta sus pagos.
function cuenta(app, productorId) {
  const lotes = app.findAllRecords("lotes", $dbx.hashExp({ productor: productorId, estado: "aceptado" }))
  let acreditado = 0
  const detalle = []
  for (let i = 0; i < lotes.length; i++) {
    const l = lotes[i]
    const v = valorCentavos(l)
    acreditado += v
    detalle.push({
      id: l.id,
      codigo: l.getString("codigo"),
      producto: l.getString("producto"),
      peso_neto: pesoNeto(l),
      calidad: l.getString("calidad"),
      precio_kg: l.getFloat("precio_kg"),
      valor: dinero(v),
    })
  }
  const pagos = app.findAllRecords("pagos", $dbx.hashExp({ productor: productorId }))
  let pagado = 0
  for (let i = 0; i < pagos.length; i++) pagado += aCentavos(pagos[i].getFloat("monto"))
  return {
    acreditado: dinero(acreditado),
    pagado: dinero(pagado),
    saldo: dinero(acreditado - pagado),
    saldo_centavos: acreditado - pagado,
    lotes: detalle,
  }
}

// Inventario: por producto, los lotes aceptados con existencias, el que vence primero arriba.
function inventario(app) {
  const productos = app.findAllRecords("productos")
  const salida = []
  for (let i = 0; i < productos.length; i++) {
    const p = productos[i]
    const lotes = app.findAllRecords("lotes", $dbx.hashExp({ producto: p.id, estado: "aceptado" }))
    const filas = []
    let kilos = 0
    let kilosVencidos = 0
    for (let j = 0; j < lotes.length; j++) {
      const l = lotes[j]
      const info = infoLote(app, l, p)
      if (info.existencia <= EPS) continue
      kilos += info.existencia
      if (info.vencido) kilosVencidos += info.existencia
      filas.push({
        id: l.id,
        codigo: l.getString("codigo"),
        productor: l.getString("productor"),
        existencia: Math.round(info.existencia * 1000) / 1000,
        vence: info.vence,
        dias_restantes: info.dias_restantes,
        vencido: info.vencido,
        por_vencer: info.por_vencer,
      })
    }
    filas.sort(function (a, b) { return a.vence < b.vence ? -1 : a.vence > b.vence ? 1 : 0 })
    salida.push({
      producto: { id: p.id, nombre: p.getString("nombre"), vida_util_dias: p.getInt("vida_util_dias"), precio_kg: p.getFloat("precio_kg") },
      kilos: Math.round(kilos * 1000) / 1000,
      kilos_vencidos: Math.round(kilosVencidos * 1000) / 1000,
      lotes: filas,
    })
  }
  return salida
}

module.exports = {
  TRANSICIONES, FACTORES, DIAS_POR_VENCER, EPS,
  error, pad, parseFecha, diaTexto, hoy, sumarDias, fechaSql, ahoraSql,
  aCentavos, dinero, formato, siguienteCodigo, registrarEvento,
  pesoNeto, valorCentavos, totalDespachado, infoLote, cuenta, inventario,
}
