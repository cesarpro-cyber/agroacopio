import { useState } from "react"
import { Link, useNavigate } from "react-router"
import { pb } from "../pb.js"
import { useDatos } from "../hooks/useDatos.js"
import { useFactores } from "../context/Factores.jsx"
import ProductorModal from "../components/ProductorModal.jsx"
import { Cargando, ErrorCaja, Vacio, Encabezado } from "../components/Ui.jsx"
import { dinero } from "../lib/format.js"
import { valorLote } from "../lib/calculos.js"

export default function Productores() {
  const factores = useFactores()
  const navigate = useNavigate()
  const [nuevo, setNuevo] = useState(false)
  const [q, setQ] = useState("")

  const { datos, cargando, error } = useDatos(async () => {
    const [productores, lotes, pagos] = await Promise.all([
      pb.collection("productores").getFullList({ sort: "codigo" }),
      pb.collection("lotes").getFullList({
        filter: 'estado = "aceptado"',
        fields: "id,productor,estado,peso_bruto,peso_recipiente,precio_kg,calidad",
      }),
      pb.collection("pagos").getFullList({ fields: "id,productor,monto" }),
    ])
    return { productores, lotes, pagos }
  }, ["productores", "lotes", "pagos"])

  if (cargando) return <Cargando />
  if (!datos) return <ErrorCaja mensaje={error} />
  const { productores, lotes, pagos } = datos

  // acreditado = suma del valor de sus lotes aceptados; saldo = acreditado - pagado
  const cuenta = (id) => {
    const acreditado = lotes.filter((l) => l.productor === id).reduce((s, l) => s + valorLote(l, factores), 0)
    const pagado = pagos.filter((p) => p.productor === id).reduce((s, p) => s + p.monto, 0)
    return { acreditado, pagado, saldo: Math.round((acreditado - pagado) * 100) / 100 }
  }

  const texto = q.trim().toLowerCase()
  const visibles = productores.filter((p) => !texto || [p.codigo, p.nombre, p.telefono].join(" ").toLowerCase().includes(texto))

  return (
    <>
      <Encabezado titulo="Productores">
        <button onClick={() => setNuevo(true)}>Registrar productor</button>
      </Encabezado>
      <div className="filtros">
        <input type="search" placeholder="Buscar por código, nombre o teléfono…" value={q} onChange={(e) => setQ(e.target.value)} />
      </div>
      {visibles.length === 0 ? (
        <Vacio>No hay productores.</Vacio>
      ) : (
        <div className="tabla-caja">
          <table>
            <thead>
              <tr><th>Código</th><th>Nombre</th><th>Teléfono</th><th className="num">Acreditado</th><th className="num">Pagado</th><th className="num">Saldo</th></tr>
            </thead>
            <tbody>
              {visibles.map((p) => {
                const c = cuenta(p.id)
                return (
                  <tr key={p.id} className="fila-click" onClick={() => navigate("/productores/" + p.id)}>
                    <td><Link to={"/productores/" + p.id} onClick={(e) => e.stopPropagation()}>{p.codigo}</Link></td>
                    <td>{p.nombre}</td>
                    <td>{p.telefono}</td>
                    <td className="num">{dinero(c.acreditado)}</td>
                    <td className="num">{dinero(c.pagado)}</td>
                    <td className={"num " + (c.saldo > 0 ? "debe" : "")}>{dinero(c.saldo)}</td>
                  </tr>
                )
              })}
            </tbody>
          </table>
        </div>
      )}
      {nuevo && <ProductorModal onCerrar={() => setNuevo(false)} />}
    </>
  )
}
