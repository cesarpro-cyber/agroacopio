// Cálculos derivados. El servidor no los guarda: se calculan siempre con las mismas fórmulas
// que usa el servidor (pb_hooks/lib.js), así lo que se ve coincide con lo que se valida.
import { aFecha } from "./format.js"

export const FACTORES_DEFECTO = { A: 1, B: 0.7, C: 0.4 }

const pad = (n) => String(n).padStart(2, "0")
export const diaTexto = (d) => d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate())
export const hoy = () => diaTexto(new Date())

// peso neto = peso bruto - peso del recipiente
export const neto = (l) => Math.max(0, (l.peso_bruto || 0) - (l.peso_recipiente || 0))

// valor = peso neto * precio por kilo * factor de calidad (solo lotes aceptados)
export function valorLote(l, factores) {
  if (l.estado !== "aceptado") return null
  const f = (factores || FACTORES_DEFECTO)[l.calidad] || 0
  return Math.round(neto(l) * (l.precio_kg || 0) * f * 100) / 100
}

// vencimiento = fecha de recepción + vida útil del producto (en días), como AAAA-MM-DD
export function vencimiento(l, producto) {
  const r = aFecha(l.fecha_recepcion)
  if (!r || !producto) return null
  r.setDate(r.getDate() + producto.vida_util_dias)
  return diaTexto(r)
}

export const estaVencido = (venc) => !!venc && hoy() > venc

export function diasRestantes(venc) {
  if (!venc) return null
  return Math.round((new Date(venc + "T00:00:00") - new Date(hoy() + "T00:00:00")) / 86400000)
}
