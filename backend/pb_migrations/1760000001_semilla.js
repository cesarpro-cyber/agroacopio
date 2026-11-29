/// <reference path="../pb_data/types.d.ts" />
// Datos de prueba de AgroAcopio. Se aplican una sola vez, justo después de crear las colecciones,
// y pasan por los mismos hooks de pb_hooks/reglas.pb.js: los lotes recorren las etapas permitidas
// y es el servidor quien escribe sus eventos, códigos y precios.
//
// Todas las fechas salen de la fecha actual (hoy - N días). Para cargarlos de nuevo con fechas
// frescas: detener el servidor, borrar pb_data/ y volver a ejecutar "pocketbase serve".
//
// Esta migración es autocontenida (no usa require) para no depender del entorno de los hooks.

migrate((app) => {
  // ----- fechas (copia de las utilidades de pb_hooks/lib.js)
  function pad(n, ancho) {
    let t = String(n)
    while (t.length < ancho) t = "0" + t
    return t
  }
  function diaTexto(d) {
    return d.getFullYear() + "-" + pad(d.getMonth() + 1, 2) + "-" + pad(d.getDate(), 2)
  }
  function sumarDias(d, n) {
    const r = new Date(d.getTime())
    r.setDate(r.getDate() + n)
    return r
  }
  function fechaSql(d) {
    return d.toISOString().replace("T", " ")
  }

  if (app.findAllRecords("productos").length > 0 || app.findAllRecords("productores").length > 0) return

  // ----- utilidades
  function en(dias, hora) {
    const d = new Date()
    d.setDate(d.getDate() + dias)
    d.setHours(hora, 0, 0, 0)
    return d
  }
  function diaSql(dias) {
    return diaTexto(sumarDias(new Date(), dias)) + " 00:00:00.000Z"
  }
  function crear(coleccion, datos) {
    const r = new Record(app.findCollectionByNameOrId(coleccion))
    for (const k in datos) r.set(k, datos[k])
    app.save(r)
    return r
  }
  function mover(id, cambios) {
    const r = app.findRecordById("lotes", id)
    for (const k in cambios) r.set(k, cambios[k])
    app.save(r)
  }
  function sql(consulta, params) {
    app.db().newQuery(consulta).bind(params).execute()
  }

  // Los hooks fijan "ahora" como fecha de recepción y de cada evento. Para tener un
  // historial realista se retrasan directamente en la base (así no se tocan las reglas).
  function retrodatar(id, dias) {
    sql("UPDATE lotes SET fecha_recepcion = {:f}, created = {:c} WHERE id = {:id}",
      { f: fechaSql(en(-dias, 9)), c: fechaSql(en(-dias - 1, 8)), id: id })
    const marcas = {
      anunciado: en(-dias - 1, 8), recibido: en(-dias, 9), en_control: en(-dias, 10),
      aceptado: en(-dias, 12), rechazado: en(-dias, 12),
    }
    for (const estado in marcas) {
      sql("UPDATE eventos SET created = {:f} WHERE lote = {:id} AND estado_nuevo = {:e}",
        { f: fechaSql(marcas[estado]), id: id, e: estado })
    }
  }

  function nuevoLote(producto, productor, estimada, diasPrevista) {
    return crear("lotes", {
      productor: productor.id, producto: producto.id,
      cantidad_estimada: estimada, fecha_prevista: diaSql(diasPrevista),
    }).id
  }
  function recibir(id, bruto, recipiente) {
    mover(id, { estado: "recibido", peso_bruto: bruto, peso_recipiente: recipiente })
  }
  function aceptado(producto, productor, estimada, bruto, recipiente, calidad, dias) {
    const id = nuevoLote(producto, productor, estimada, 1)
    recibir(id, bruto, recipiente)
    mover(id, { estado: "en_control" })
    mover(id, { estado: "aceptado", calidad: calidad })
    retrodatar(id, dias)
    return id
  }
  function despachar(loteId, punto, kilos, dias) {
    const d = crear("despachos", { lote: loteId, punto_venta: punto.id, cantidad: kilos })
    sql("UPDATE despachos SET created = {:f} WHERE id = {:id}", { f: fechaSql(en(-dias, 15)), id: d.id })
  }
  function pagar(productor, monto) {
    const p = crear("pagos", { productor: productor.id, monto: monto })
    sql("UPDATE pagos SET created = {:f} WHERE id = {:id}", { f: fechaSql(en(-1, 11)), id: p.id })
  }

  // ----- 4 productos con vidas útiles distintas
  const tomate = crear("productos", { nombre: "Tomate", precio_kg: 1.5, vida_util_dias: 3 })
  const mango = crear("productos", { nombre: "Mango", precio_kg: 2.0, vida_util_dias: 5 })
  const platano = crear("productos", { nombre: "Plátano", precio_kg: 0.9, vida_util_dias: 10 })
  const calabaza = crear("productos", { nombre: "Calabaza", precio_kg: 0.6, vida_util_dias: 30 })

  // ----- 6 productores (la última no tiene lotes)
  const pedro = crear("productores", { nombre: "Pedro Gómez", telefono: "52345678" })
  const maria = crear("productores", { nombre: "María Pérez", telefono: "53456789" })
  const luis = crear("productores", { nombre: "Luis Rodríguez", telefono: "54567890" })
  const ana = crear("productores", { nombre: "Ana Fernández", telefono: "55678901" })
  const carlos = crear("productores", { nombre: "Carlos Díaz", telefono: "56789012" })
  crear("productores", { nombre: "Rosa Hernández", telefono: "57890123" })

  // ----- 3 puntos de venta
  const pv1 = crear("puntos_venta", { nombre: "Mercado Central", direccion: "Calle Martí #120" })
  const pv2 = crear("puntos_venta", { nombre: "Agromercado Norte", direccion: "Carretera Central km 3" })
  const pv3 = crear("puntos_venta", { nombre: "Bodega Escolar", direccion: "Avenida 5ta #45" })

  // ----- 12 lotes: 6 aceptados (3 calidades), 1 recibido, 1 en control, 2 anunciados,
  //       1 rechazado y 1 cancelado
  const l1 = aceptado(tomate, pedro, 220, 220, 20, "A", 1)     // vence en 2 días
  const l2 = aceptado(tomate, maria, 150, 150, 10, "B", 2)     // vence mañana (antes que el l1)
  const l3 = aceptado(mango, luis, 100, 100, 5, "C", 3)
  const l4 = aceptado(platano, ana, 300, 300, 20, "A", 4)
  const l5 = aceptado(calabaza, carlos, 400, 400, 30, "B", 10)
  const l6 = aceptado(tomate, pedro, 120, 120, 8, "C", 6)      // ya vencido (vencía hace 3 días)

  const l7 = nuevoLote(calabaza, luis, 80, 1)                  // recibido
  recibir(l7, 80, 5)
  retrodatar(l7, 1)

  const l8 = nuevoLote(mango, ana, 90, 1)                      // en control
  recibir(l8, 90, 6)
  mover(l8, { estado: "en_control" })
  retrodatar(l8, 1)

  nuevoLote(tomate, carlos, 250, 1)                            // anunciado
  nuevoLote(platano, pedro, 180, 2)                            // anunciado

  const l11 = nuevoLote(mango, maria, 60, 1)                   // rechazado
  recibir(l11, 60, 4)
  mover(l11, { estado: "en_control" })
  mover(l11, { estado: "rechazado", motivo_rechazo: "Fruta con hongos y golpes" })
  retrodatar(l11, 2)

  const l12 = nuevoLote(calabaza, luis, 100, 1)                // cancelado
  mover(l12, { estado: "cancelado" })
  sql("UPDATE eventos SET created = {:f} WHERE lote = {:id} AND estado_nuevo = 'anunciado'", { f: fechaSql(en(-3, 8)), id: l12 })
  sql("UPDATE eventos SET created = {:f} WHERE lote = {:id} AND estado_nuevo = 'cancelado'", { f: fechaSql(en(-2, 8)), id: l12 })

  // ----- Despachos (respetando primero-vence-primero-sale), a más de un punto de venta.
  // l2 vence antes que l1: se despacha primero y queda con despachos parciales.
  despachar(l2, pv1, 40, 2)
  despachar(l2, pv2, 30, 1)
  despachar(l3, pv3, 25, 2)
  despachar(l4, pv1, 150, 3)
  despachar(l4, pv3, 130, 2)                                   // l4 queda sin existencias
  despachar(l5, pv2, 100, 5)

  // ----- Pagos: Ana queda en saldo cero; Pedro, María, Luis y Carlos deben saldo.
  pagar(ana, 150)
  pagar(ana, 102)
  pagar(pedro, 200)
  pagar(luis, 50)

  console.log("[semilla] Datos de prueba cargados.")
}, (app) => {
  // Los datos de prueba no se deshacen: para empezar de cero se borra pb_data/.
})
