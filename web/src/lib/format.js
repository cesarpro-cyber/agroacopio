export const dinero = (n) =>
  "$" + Number(n || 0).toLocaleString("es", { minimumFractionDigits: 2, maximumFractionDigits: 2 })

export const kilos = (n) => Number(n || 0).toLocaleString("es", { maximumFractionDigits: 2 }) + " kg"

// "2026-11-28 15:20:10.123Z" (formato de PocketBase) -> Date
export function aFecha(texto) {
  if (!texto) return null
  const d = new Date(String(texto).replace(" ", "T"))
  return isNaN(d.getTime()) ? null : d
}

// Fecha y hora local de un instante (eventos, pagos, despachos)
export function fechaHora(texto) {
  const d = aFecha(texto)
  return d ? d.toLocaleString("es", { dateStyle: "medium", timeStyle: "short" }) : "—"
}

// Día local de un instante
export function fechaCorta(texto) {
  const d = aFecha(texto)
  return d ? d.toLocaleDateString("es", { day: "2-digit", month: "2-digit", year: "numeric" }) : "—"
}

// Fecha "de calendario" (fecha prevista, vencimiento): se lee tal cual, sin convertir zonas horarias.
export function fechaDia(texto) {
  if (!texto) return "—"
  const [a, m, d] = String(texto).slice(0, 10).split("-")
  return d + "/" + m + "/" + a
}

// Mensaje legible de un error del SDK de PocketBase.
// Los errores de las reglas del servidor llegan en response.message ya en español.
export function mensajeError(e) {
  const r = e && e.response
  if (r && r.data && Object.keys(r.data).length) {
    return Object.entries(r.data)
      .map(([campo, v]) => campo + ": " + (v && v.message ? v.message : v))
      .join(" · ")
  }
  return (r && r.message) || (e && e.message) || "Error desconocido"
}
