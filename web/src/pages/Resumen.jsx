import { Link } from "react-router"
import { pb } from "../pb.js"
import { useDatos } from "../hooks/useDatos.js"
import { Cargando, ErrorCaja, Encabezado, Tarjeta } from "../components/Ui.jsx"
import { ESTADOS, ETIQUETA } from "../lib/estados.js"
import { dinero, kilos } from "../lib/format.js"

// Visión de conjunto. Los números los calcula el servidor (/api/agro/resumen).
export default function Resumen() {
  const { datos: r, cargando, error } = useDatos(
    () => pb.send("/api/agro/resumen", { method: "GET" }),
    ["lotes", "despachos", "pagos", "productos"]
  )

  if (cargando) return <Cargando />
  if (!r) return <ErrorCaja mensaje={error} />

  const totalLotes = ESTADOS.reduce((s, e) => s + (r.lotes_por_estado[e] || 0), 0)
  const maxKg = Math.max(1, ...r.kilos_por_producto.map((p) => p.kilos))

  return (
    <>
      <Encabezado titulo="Resumen" />
      <div className="tarjetas">
        <Tarjeta titulo="Deuda con productores" valor={dinero(r.deuda_total)} tono="destacada" />
        <Tarjeta titulo="Lotes en total" valor={totalLotes} />
        <Tarjeta titulo="Lotes por vencer" valor={r.lotes_por_vencer} tono={r.lotes_por_vencer ? "aviso" : ""} nota="con existencias" />
        <Tarjeta titulo="Lotes vencidos" valor={r.lotes_vencidos} tono={r.lotes_vencidos ? "peligro" : ""} nota="con existencias" />
      </div>

      <section className="panel">
        <h2>Lotes por etapa</h2>
        <div className="etapas">
          {ESTADOS.map((e) => (
            <Link key={e} to={"/lotes?estado=" + e} className={"etapa estado-" + e}>
              <strong>{r.lotes_por_estado[e] || 0}</strong>
              <span>{ETIQUETA[e]}</span>
            </Link>
          ))}
        </div>
      </section>

      <section className="panel">
        <h2>Kilos en el almacén por producto</h2>
        {r.kilos_por_producto.map((p) => (
          <div key={p.producto} className="barra-fila">
            <span>{p.producto}</span>
            <div className="barra"><div style={{ width: (p.kilos / maxKg) * 100 + "%" }} /></div>
            <strong>{kilos(p.kilos)}</strong>
          </div>
        ))}
        <p className="nota"><Link to="/inventario">Ver inventario detallado</Link></p>
      </section>
    </>
  )
}
