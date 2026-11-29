/// <reference path="../pb_data/types.d.ts" />
// Consultas de solo lectura que calcula el servidor, para que la web y la app muestren
// exactamente lo mismo (saldos, existencias y vencimientos no se guardan: se calculan aquí).
// Se llaman con el SDK oficial:  pb.send("/api/agro/inventario", { method: "GET" })

routerAdd("GET", "/api/agro/factores", (e) => {
  const lib = require(`${__hooks}/lib.js`)
  return e.json(200, { factores: lib.FACTORES, dias_por_vencer: lib.DIAS_POR_VENCER })
})

// Cuenta de un productor: acreditado, pagado y saldo, con el detalle por lote aceptado.
routerAdd("GET", "/api/agro/productores/{id}/cuenta", (e) => {
  const lib = require(`${__hooks}/lib.js`)
  const id = e.request.pathValue("id")
  try {
    e.app.findRecordById("productores", id)
  } catch (_) {
    throw new NotFoundError("Productor no encontrado.")
  }
  return e.json(200, lib.cuenta(e.app, id))
})

// Inventario por producto, con el lote que vence primero arriba.
routerAdd("GET", "/api/agro/inventario", (e) => {
  const lib = require(`${__hooks}/lib.js`)
  return e.json(200, lib.inventario(e.app))
})

// Visión de conjunto.
routerAdd("GET", "/api/agro/resumen", (e) => {
  const lib = require(`${__hooks}/lib.js`)

  const porEstado = { anunciado: 0, recibido: 0, en_control: 0, aceptado: 0, rechazado: 0, cancelado: 0 }
  const lotes = e.app.findAllRecords("lotes")
  for (let i = 0; i < lotes.length; i++) porEstado[lotes[i].getString("estado")]++

  const inv = lib.inventario(e.app)
  const kilosPorProducto = []
  let porVencer = 0
  let vencidos = 0
  for (let i = 0; i < inv.length; i++) {
    kilosPorProducto.push({ producto: inv[i].producto.nombre, kilos: inv[i].kilos })
    for (let j = 0; j < inv[i].lotes.length; j++) {
      if (inv[i].lotes[j].por_vencer) porVencer++
      if (inv[i].lotes[j].vencido) vencidos++
    }
  }

  let deuda = 0
  const productores = e.app.findAllRecords("productores")
  for (let i = 0; i < productores.length; i++) deuda += lib.cuenta(e.app, productores[i].id).saldo_centavos

  return e.json(200, {
    lotes_por_estado: porEstado,
    kilos_por_producto: kilosPorProducto,
    lotes_por_vencer: porVencer,
    lotes_vencidos: vencidos,
    deuda_total: lib.dinero(deuda),
  })
})
