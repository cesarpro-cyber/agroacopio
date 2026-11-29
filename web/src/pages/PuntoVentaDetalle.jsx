import { Link, useParams } from "react-router"
import { pb } from "../pb.js"
import { useDatos } from "../hooks/useDatos.js"
import { Cargando, ErrorCaja, Vacio, Tarjeta, Encabezado } from "../components/Ui.jsx"
import { fechaHora, kilos } from "../lib/format.js"

// Historial de un punto de venta: todo lo que se le ha despachado.
export default function PuntoVentaDetalle() {
  const { id } = useParams()
  const { datos, cargando, error } = useDatos(async () => {
    const [punto, despachos] = await Promise.all([
      pb.collection("puntos_venta").getOne(id),
      pb.collection("despachos").getFullList({
        filter: pb.filter("punto_venta = {:id}", { id }),
        sort: "-created",
        expand: "lote,lote.producto",
      }),
    ])
    return { punto, despachos }
  }, ["puntos_venta", "despachos"], [id])

  if (cargando) return <Cargando />
  if (!datos) return <ErrorCaja mensaje={error} />
  const { punto, despachos } = datos
  const total = despachos.reduce((s, d) => s + d.cantidad, 0)

  return (
    <>
      <p className="migas"><Link to="/puntos-venta">Puntos de venta</Link> / {punto.nombre}</p>
      <Encabezado titulo={punto.nombre} />
      {punto.direccion && <p className="nota">{punto.direccion}</p>}
      <div className="tarjetas">
        <Tarjeta titulo="Total despachado" valor={kilos(total)} />
        <Tarjeta titulo="Despachos" valor={despachos.length} />
      </div>
      <section className="panel">
        <h2>Historial de despachos</h2>
        {despachos.length === 0 ? (
          <Vacio>Todavía no se ha despachado nada a este punto de venta.</Vacio>
        ) : (
          <div className="tabla-caja">
            <table>
              <thead><tr><th>Fecha</th><th>Lote</th><th>Producto</th><th className="num">Cantidad</th></tr></thead>
              <tbody>
                {despachos.map((d) => (
                  <tr key={d.id}>
                    <td>{fechaHora(d.created)}</td>
                    <td><Link to={"/lotes/" + d.lote}>{d.expand?.lote?.codigo}</Link></td>
                    <td>{d.expand?.lote?.expand?.producto?.nombre}</td>
                    <td className="num">{kilos(d.cantidad)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </>
  )
}
