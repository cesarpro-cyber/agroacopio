import { ETIQUETA } from "../lib/estados.js"

export const Cargando = () => <p className="cargando">Cargando…</p>

export const ErrorCaja = ({ mensaje }) => <div className="caja error">{mensaje}</div>

export const Vacio = ({ children }) => <p className="vacio">{children}</p>

export const Estado = ({ estado }) => (
  <span className={"estado estado-" + estado}>{ETIQUETA[estado] || estado}</span>
)

export const Tarjeta = ({ titulo, valor, nota, tono }) => (
  <div className={"tarjeta " + (tono || "")}>
    <span>{titulo}</span>
    <strong>{valor}</strong>
    {nota && <small>{nota}</small>}
  </div>
)

export function Campo({ etiqueta, ayuda, children }) {
  return (
    <label className="campo">
      <span>{etiqueta}</span>
      {children}
      {ayuda && <small>{ayuda}</small>}
    </label>
  )
}

export function Encabezado({ titulo, children }) {
  return (
    <div className="encabezado">
      <h1>{titulo}</h1>
      <div className="acciones">{children}</div>
    </div>
  )
}

// Error del servidor y botones de un formulario dentro de un modal.
export function PieModal({ error, enviando, onCerrar, texto = "Guardar", deshabilitado = false }) {
  return (
    <>
      {error && <div className="caja error">{error}</div>}
      <div className="pie-modal">
        <button type="button" className="secundario" onClick={onCerrar}>Cancelar</button>
        <button type="submit" disabled={enviando || deshabilitado}>{enviando ? "Guardando…" : texto}</button>
      </div>
    </>
  )
}
