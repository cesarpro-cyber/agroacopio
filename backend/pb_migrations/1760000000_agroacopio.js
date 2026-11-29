/// <reference path="../pb_data/types.d.ts" />
// Crea las colecciones de AgroAcopio. No hay autenticación: las reglas de acceso
// están abiertas ("") salvo donde se prohíbe la escritura (null = nadie por la API).
// Las garantías del negocio NO viven aquí sino en pb_hooks/ (se aplican siempre).

migrate((app) => {
  const abierta = ""   // cualquiera
  const cerrada = null // solo superusuario (nadie desde las apps)

  const fechaCreado = { name: "created", type: "autodate", onCreate: true, onUpdate: false }
  const fechaActualizado = { name: "updated", type: "autodate", onCreate: true, onUpdate: true }

  // ------------------------------------------------------------ productores
  app.save(new Collection({
    type: "base",
    name: "productores",
    listRule: abierta, viewRule: abierta, createRule: abierta, updateRule: abierta, deleteRule: abierta,
    fields: [
      { name: "codigo", type: "text", required: true },          // lo genera el servidor
      { name: "nombre", type: "text", required: true, max: 120 },
      { name: "telefono", type: "text", required: true, pattern: "^[0-9]{8}$" },
      fechaCreado, fechaActualizado,
    ],
    indexes: [
      "CREATE UNIQUE INDEX idx_productores_codigo ON productores (codigo)",
      "CREATE UNIQUE INDEX idx_productores_telefono ON productores (telefono)",
    ],
  }))

  // --------------------------------------------------------------- productos
  app.save(new Collection({
    type: "base",
    name: "productos",
    listRule: abierta, viewRule: abierta, createRule: abierta, updateRule: abierta, deleteRule: abierta,
    fields: [
      { name: "nombre", type: "text", required: true, max: 80 },
      { name: "precio_kg", type: "number", min: 0 },               // precio vigente por kilo
      { name: "vida_util_dias", type: "number", required: true, min: 1, onlyInt: true },
      fechaCreado, fechaActualizado,
    ],
    indexes: ["CREATE UNIQUE INDEX idx_productos_nombre ON productos (nombre)"],
  }))

  // ---------------------------------------------------------- puntos de venta
  app.save(new Collection({
    type: "base",
    name: "puntos_venta",
    listRule: abierta, viewRule: abierta, createRule: abierta, updateRule: abierta, deleteRule: abierta,
    fields: [
      { name: "nombre", type: "text", required: true, max: 120 },
      { name: "direccion", type: "text", max: 200 },
      fechaCreado, fechaActualizado,
    ],
    indexes: ["CREATE UNIQUE INDEX idx_puntos_venta_nombre ON puntos_venta (nombre)"],
  }))

  const idProductores = app.findCollectionByNameOrId("productores").id
  const idProductos = app.findCollectionByNameOrId("productos").id
  const idPuntos = app.findCollectionByNameOrId("puntos_venta").id

  const estados = ["anunciado", "recibido", "en_control", "aceptado", "rechazado", "cancelado"]

  // ------------------------------------------------------------------ lotes
  // Los lotes no se borran (deleteRule cerrada y además un hook lo impide).
  app.save(new Collection({
    type: "base",
    name: "lotes",
    listRule: abierta, viewRule: abierta, createRule: abierta, updateRule: abierta, deleteRule: cerrada,
    fields: [
      { name: "codigo", type: "text", required: true },
      { name: "productor", type: "relation", required: true, collectionId: idProductores, maxSelect: 1, cascadeDelete: false },
      { name: "producto", type: "relation", required: true, collectionId: idProductos, maxSelect: 1, cascadeDelete: false },
      { name: "cantidad_estimada", type: "number", min: 0 },
      { name: "fecha_prevista", type: "date", required: true },
      { name: "fotos", type: "file", maxSelect: 3, maxSize: 5242880, mimeTypes: ["image/jpeg", "image/png", "image/webp"] },
      { name: "estado", type: "select", required: true, maxSelect: 1, values: estados },
      { name: "peso_bruto", type: "number", min: 0 },
      { name: "peso_recipiente", type: "number", min: 0 },
      { name: "fecha_recepcion", type: "date" },
      { name: "calidad", type: "select", maxSelect: 1, values: ["A", "B", "C"] },
      { name: "precio_kg", type: "number", min: 0 },              // copia del precio al aceptar
      { name: "motivo_rechazo", type: "text", max: 500 },
      fechaCreado, fechaActualizado,
    ],
    indexes: [
      "CREATE UNIQUE INDEX idx_lotes_codigo ON lotes (codigo)",
      "CREATE INDEX idx_lotes_estado ON lotes (estado)",
      "CREATE INDEX idx_lotes_productor ON lotes (productor)",
      "CREATE INDEX idx_lotes_producto ON lotes (producto)",
    ],
  }))
  const idLotes = app.findCollectionByNameOrId("lotes").id

  // ---------------------------------------------------------------- eventos
  // Historial de etapas. Solo lo escribe el servidor (create/update/delete cerrados).
  app.save(new Collection({
    type: "base",
    name: "eventos",
    listRule: abierta, viewRule: abierta, createRule: cerrada, updateRule: cerrada, deleteRule: cerrada,
    fields: [
      { name: "lote", type: "relation", required: true, collectionId: idLotes, maxSelect: 1, cascadeDelete: false },
      { name: "estado_anterior", type: "select", maxSelect: 1, values: estados },
      { name: "estado_nuevo", type: "select", required: true, maxSelect: 1, values: estados },
      { name: "nota", type: "text", max: 500 },
      fechaCreado,                                                // fecha del cambio
    ],
    indexes: ["CREATE INDEX idx_eventos_lote ON eventos (lote)"],
  }))

  // -------------------------------------------------------------- despachos
  app.save(new Collection({
    type: "base",
    name: "despachos",
    listRule: abierta, viewRule: abierta, createRule: abierta, updateRule: cerrada, deleteRule: cerrada,
    fields: [
      { name: "lote", type: "relation", required: true, collectionId: idLotes, maxSelect: 1, cascadeDelete: false },
      { name: "punto_venta", type: "relation", required: true, collectionId: idPuntos, maxSelect: 1, cascadeDelete: false },
      { name: "cantidad", type: "number", min: 0 },                // kilos
      fechaCreado,
    ],
    indexes: [
      "CREATE INDEX idx_despachos_lote ON despachos (lote)",
      "CREATE INDEX idx_despachos_punto ON despachos (punto_venta)",
    ],
  }))

  // ------------------------------------------------------------------ pagos
  app.save(new Collection({
    type: "base",
    name: "pagos",
    listRule: abierta, viewRule: abierta, createRule: abierta, updateRule: cerrada, deleteRule: cerrada,
    fields: [
      { name: "productor", type: "relation", required: true, collectionId: idProductores, maxSelect: 1, cascadeDelete: false },
      { name: "monto", type: "number", min: 0 },
      fechaCreado,
    ],
    indexes: ["CREATE INDEX idx_pagos_productor ON pagos (productor)"],
  }))
}, (app) => {
  for (const nombre of ["pagos", "despachos", "eventos", "lotes", "puntos_venta", "productos", "productores"]) {
    try { app.delete(app.findCollectionByNameOrId(nombre)) } catch (_) {}
  }
})
