import { useState } from "react"
import { Link } from "react-router"
import { pb } from "../pb.js"
import { useDatos } from "../hooks/useDatos.js"
import DespacharModal from "../components/DespacharModal.jsx"
import { Cargando, ErrorCaja, Vacio, Encabezado } from "../components/Ui.jsx"
import { dinero, fechaDia, kilos } from "../lib/format.js"

// Existencias por producto, con el lote que vence primero arriba (primero vence, primero sale).
// Las existencias y los vencimientos los calcula el servidor (/api/agro/inventario).
export default function Inventario() {
  const [despachar, setDespachar] = useState(null)
  const { datos, cargando, error } = useDatos(async () => {
    const [inventario, productores, puntos] = await Promise.all([
      pb.send("/api/agro/inventario", { method: "GET" }),
      pb.collection("productores").getFullList(),
      pb.collection("puntos_venta").getFullList({ sort: "nombre" }),
    ])
    return { inventario, productores, puntos }
  }, ["lotes", "despachos", "productos", "productores"])

  if (cargando) return <Cargando />
  if (!datos) return <ErrorCaja mensaje={error} />
  const { inventario, productores, puntos } = datos
  const nombre = Object.fromEntries(productores.map((p) => [p.id, p.nombre]))

  const porVencer = inventario.flatMap((g) => g.lotes.filter((l) => l.por_vencer).map((l) => ({ ...l, producto: g.producto.nombre })))

  return (
    <>
      <Encabezado titulo="Inventario" />

      {porVencer.length > 0 && (
        <div className="caja aviso">
          <strong>Lotes por vencer: </strong>
          {porVencer.map((l, i) => (
            <span key={l.id}>{i > 0 && ", "}<Link to={"/lotes/" + l.id}>{l.codigo}</Link> ({l.producto}, {l.dias_restantes === 0 ? "vence hoy" : "en " + l.dias_restantes + " día(s)"})</span>
          ))}
        </div>
      )}

      {inventario.map((g) => (
        <section key={g.producto.id} className="panel">
          <div className="cabecera-panel">
            <h2>{g.producto.nombre}</h2>
            <span>
              <strong>{kilos(g.kilos)}</strong> en almacén
              {g.kilos_vencidos > 0 && <span className="etiqueta peligro">{kilos(g.kilos_vencidos)} vencidos</span>}
            </span>
          </div>
          <p className="nota">Vida útil {g.producto.vida_util_dias} días · precio vigente {dinero(g.producto.precio_kg)} por kilo</p>
          {g.lotes.length === 0 ? (
            <Vacio>Sin existencias.</Vacio>
          ) : (
            <div className="tabla-caja">
              <table>
                <thead>
                  <tr><th>Orden</th><th>Lote</th><th>Productor</th><th className="num">Existencia</th><th>Vence</th><th></th></tr>
                </thead>
                <tbody>
                  {g.lotes.map((l, i) => (
                    <tr key={l.id}>
                      <td>{i + 1}</td>
                      <td><Link to={"/lotes/" + l.id}>{l.codigo}</Link></td>
                      <td>{nombre[l.productor]}</td>
                      <td className="num">{kilos(l.existencia)}</td>
                      <td>
                        {fechaDia(l.vence)}{" "}
                        {l.vencido && <span className="etiqueta peligro">Vencido</span>}
                        {l.por_vencer && <span className="etiqueta aviso">Por vencer</span>}
                      </td>
                      <td className="num">
                        {!l.vencido && <button className="chico" onClick={() => setDespachar({ id: l.id, codigo: l.codigo, existencia: l.existencia })}>Despachar</button>}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </section>
      ))}

      {despachar && <DespacharModal lote={despachar} puntos={puntos} onCerrar={() => setDespachar(null)} />}
    </>
  )
}
