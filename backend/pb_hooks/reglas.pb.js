/// <reference path="../pb_data/types.d.ts" />
// Garantías del servidor. Se ejecutan en el guardado de cada registro, así que valen
// para el panel, para la app y para cualquier petición hecha a mano contra la API.
// Los hooks de modelo corren dentro de la transacción de guardado: la lectura de existencias
// o de saldos y la escritura ocurren sin que otra petición se cuele en medio.

// ------------------------------------------------------------ PRODUCTORES
// 7. El código lo genera el servidor, es único y no se puede fijar ni cambiar.
onRecordCreate((e) => {
  const lib = require(`${__hooks}/lib.js`)
  e.record.set("codigo", lib.siguienteCodigo(e.app, "productores", "PRD", 4))
  e.next()
}, "productores")

onRecordUpdate((e) => {
  if (e.record.getString("codigo") !== e.record.original().getString("codigo")) {
    throw new BadRequestError("El código del productor no se puede modificar.")
  }
  e.next()
}, "productores")

// ------------------------------------------------------------------ LOTES
// Un lote nace anunciado, con código generado y sin datos de pesaje ni de calidad.
onRecordCreate((e) => {
  const lib = require(`${__hooks}/lib.js`)
  const rec = e.record

  const estado = rec.getString("estado")
  if (estado && estado !== "anunciado") throw lib.error("Un lote siempre nace en estado anunciado.")

  if (!(rec.getFloat("cantidad_estimada") > 0)) throw lib.error("La cantidad estimada debe ser mayor que cero.")

  const prevista = rec.getString("fecha_prevista").slice(0, 10)
  if (!prevista) throw lib.error("La fecha prevista es obligatoria.")
  if (prevista < lib.hoy()) throw lib.error("La fecha prevista no puede ser anterior a hoy.")

  rec.set("estado", "anunciado")
  rec.set("codigo", lib.siguienteCodigo(e.app, "lotes", "LOT", 4))
  rec.set("peso_bruto", 0)
  rec.set("peso_recipiente", 0)
  rec.set("fecha_recepcion", "")
  rec.set("calidad", "")
  rec.set("precio_kg", 0)
  rec.set("motivo_rechazo", "")

  e.next()

  // 2. El historial lo escribe el servidor.
  lib.registrarEvento(e.app, rec, "", "anunciado", "")
}, "lotes")

onRecordUpdate((e) => {
  const lib = require(`${__hooks}/lib.js`)
  const rec = e.record
  const old = rec.original()

  const antes = old.getString("estado")
  const ahora = rec.getString("estado")
  const cambia = antes !== ahora

  // Datos que no cambian nunca después de crear el lote.
  const fijos = ["codigo", "productor", "producto", "fecha_prevista"]
  for (let i = 0; i < fijos.length; i++) {
    if (rec.getString(fijos[i]) !== old.getString(fijos[i])) throw lib.error("El campo " + fijos[i] + " no se puede modificar.")
  }
  if (rec.getFloat("cantidad_estimada") !== old.getFloat("cantidad_estimada")) {
    throw lib.error("La cantidad estimada no se puede modificar.")
  }

  // 1. Orden del proceso: solo los cambios de la tabla.
  if (cambia) {
    const permitidos = lib.TRANSICIONES[antes] || []
    if (permitidos.indexOf(ahora) < 0) {
      throw lib.error("Cambio de etapa no permitido: de " + antes + " a " + ahora + ".")
    }
  }

  const aRecibido = cambia && ahora === "recibido"
  const aAceptado = cambia && ahora === "aceptado"
  const aRechazado = cambia && ahora === "rechazado"

  // 6. Valores congelados: solo se pueden fijar en su transición.
  if (!aRecibido) {
    if (rec.getFloat("peso_bruto") !== old.getFloat("peso_bruto") ||
        rec.getFloat("peso_recipiente") !== old.getFloat("peso_recipiente") ||
        rec.getString("fecha_recepcion") !== old.getString("fecha_recepcion")) {
      throw lib.error("El peso bruto y el peso del recipiente solo se fijan al pasar a recibido.")
    }
  }
  if (!aAceptado) {
    if (rec.getString("calidad") !== old.getString("calidad") ||
        rec.getFloat("precio_kg") !== old.getFloat("precio_kg")) {
      throw lib.error("La calidad y el precio por kilo solo se fijan al pasar a aceptado.")
    }
  }
  if (!aRechazado && rec.getString("motivo_rechazo") !== old.getString("motivo_rechazo")) {
    throw lib.error("El motivo solo se registra al rechazar el lote.")
  }

  if (aRecibido) {
    const bruto = rec.getFloat("peso_bruto")
    const recipiente = rec.getFloat("peso_recipiente")
    if (!(bruto > 0)) throw lib.error("El peso bruto debe ser mayor que cero.")
    if (recipiente < 0) throw lib.error("El peso del recipiente no puede ser negativo.")
    if (!(bruto - recipiente > 0)) {
      throw lib.error("El peso del recipiente debe ser menor que el peso bruto: el peso neto debe ser mayor que cero.")
    }
    rec.set("fecha_recepcion", lib.ahoraSql())
  }

  if (aAceptado) {
    if (!lib.FACTORES[rec.getString("calidad")]) throw lib.error("Para aceptar el lote hay que asignar la calidad (A, B o C).")
    // El precio se copia al lote; si el producto cambia de precio después, el lote no cambia.
    const producto = e.app.findRecordById("productos", rec.getString("producto"))
    rec.set("precio_kg", producto.getFloat("precio_kg"))
  }

  if (aRechazado) {
    const motivo = rec.getString("motivo_rechazo").trim()
    if (!motivo) throw lib.error("Un lote rechazado necesita un motivo.")
    rec.set("motivo_rechazo", motivo)
  }

  e.next()

  if (cambia) {
    lib.registrarEvento(e.app, rec, antes, ahora, aRechazado ? rec.getString("motivo_rechazo") : "")
  }
}, "lotes")

// -------------------------------------------------------------- DESPACHOS
// 3. Nunca más de lo que tiene el lote.  4. Primero vence, primero sale.
onRecordCreate((e) => {
  const lib = require(`${__hooks}/lib.js`)
  const rec = e.record

  const cantidad = rec.getFloat("cantidad")
  if (!(cantidad > 0)) throw lib.error("La cantidad a despachar debe ser mayor que cero.")

  let lote
  try {
    lote = e.app.findRecordById("lotes", rec.getString("lote"))
  } catch (_) {
    throw lib.error("El lote indicado no existe.")
  }
  const codigo = lote.getString("codigo")

  if (lote.getString("estado") !== "aceptado") throw lib.error("Solo se pueden despachar lotes aceptados.")

  const info = lib.infoLote(e.app, lote)
  if (info.vencido) throw lib.error("El lote " + codigo + " está vencido y no se puede despachar.")

  if (cantidad > info.existencia + lib.EPS) {
    throw lib.error("El lote " + codigo + " solo tiene " + lib.formato(info.existencia) + " kg disponibles.")
  }

  // Primero vence, primero sale: otro lote aceptado del mismo producto, con existencias,
  // todavía vigente y con vencimiento anterior, debe despacharse antes.
  // (Los lotes ya vencidos no bloquean: no se pueden despachar.)
  const mismos = e.app.findAllRecords("lotes", $dbx.hashExp({ producto: lote.getString("producto"), estado: "aceptado" }))
  for (let i = 0; i < mismos.length; i++) {
    const otro = mismos[i]
    if (otro.id === lote.id) continue
    const oi = lib.infoLote(e.app, otro)
    if (oi.existencia > lib.EPS && !oi.vencido && oi.vence < info.vence) {
      throw lib.error("Primero debe despacharse el lote " + otro.getString("codigo") + ", que vence antes (" + oi.vence + ").")
    }
  }

  e.next()
}, "despachos")

// ------------------------------------------------------------------ PAGOS
// 5. Un pago nunca supera el saldo pendiente.
onRecordCreate((e) => {
  const lib = require(`${__hooks}/lib.js`)
  const rec = e.record

  const monto = rec.getFloat("monto")
  if (!(monto > 0)) throw lib.error("El monto del pago debe ser mayor que cero.")
  const centavos = lib.aCentavos(monto)
  if (Math.abs(monto * 100 - centavos) > 1e-6) throw lib.error("El monto admite como máximo dos decimales.")

  let productor
  try {
    productor = e.app.findRecordById("productores", rec.getString("productor"))
  } catch (_) {
    throw lib.error("El productor indicado no existe.")
  }

  const c = lib.cuenta(e.app, productor.id)
  if (centavos > c.saldo_centavos) {
    throw lib.error("El pago (" + lib.formato(monto) + ") supera el saldo pendiente del productor (" + lib.formato(c.saldo) + ").")
  }

  e.next()
}, "pagos")

// ---------------------------------------------------------------- BORRADO
// Lotes, despachos, pagos y eventos no se borran nunca. Un productor, un producto o un
// punto de venta con registros asociados tampoco: las relaciones obligatorias lo impiden.
onRecordDelete((e) => {
  throw new BadRequestError("Los lotes, despachos, pagos y eventos no se pueden borrar.")
}, "lotes", "despachos", "pagos", "eventos")
