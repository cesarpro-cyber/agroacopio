import { useState } from "react"
import { Link, useNavigate, useSearchParams } from "react-router"
import { pb } from "../pb.js"
import { useDatos } from "../hooks/useDatos.js"
import { useFactores } from "../context/Factores.jsx"
import { Cargando, ErrorCaja, Vacio, Estado, Encabezado } from "../components/Ui.jsx"
import NuevoLoteModal from "../components/NuevoLoteModal.jsx"
import { ESTADOS, ETIQUETA } from "../lib/estados.js"
import { dinero, fechaCorta, fechaDia, kilos } from "../lib/format.js"
import { neto, valorLote } from "../lib/calculos.js"

export default function Lotes() {
  const factores = useFactores()
  const navigate = useNavigate()
  const [params, setParams] = useSearchParams()
  const [nuevo, setNuevo] = useState(false)

  const { datos, cargando, error } = useDatos(async () => {
    const [lotes, productores, productos] = await Promise.all([
      pb.collection("lotes").getFullList({ sort: "-created", expand: "productor,producto" }),
      pb.collection("productores").getFullList({ sort: "nombre" }),
      pb.collection("productos").getFullList({ sort: "nombre" }),
    ])
    return { lotes, productores, productos }
  }, ["lotes", "productores", "productos"])

  // Los filtros viven en la URL: se pueden compartir y sobreviven a recargar la página.
  const filtro = {
    estado: params.get("estado") || "",
    producto: params.get("producto") || "",
    productor: params.get("productor") || "",
    q: params.get("q") || "",
  }
  const cambiar = (clave, valor) => {
    const p = new URLSearchParams(params)
    if (valor) p.set(clave, valor)
    else p.delete(clave)
    setParams(p, { replace: true })
  }

  if (cargando) return <Cargando />
  if (!datos) return <ErrorCaja mensaje={error} />
  const { lotes, productores, productos } = datos

  const q = filtro.q.trim().toLowerCase()
  const visibles = lotes.filter((l) => {
    if (filtro.estado && l.estado !== filtro.estado) return false
    if (filtro.producto && l.producto !== filtro.producto) return false
    if (filtro.productor && l.productor !== filtro.productor) return false
    if (!q) return true
    const texto = [l.codigo, l.expand?.productor?.nombre, l.expand?.productor?.codigo, l.expand?.producto?.nombre].join(" ").toLowerCase()
    return texto.includes(q)
  })

  return (
    <>
      <Encabezado titulo="Lotes">
        <button onClick={() => setNuevo(true)}>Registrar lote que llega</button>
      </Encabezado>

      <div className="filtros">
        <input type="search" placeholder="Buscar por código o nombre…" value={filtro.q} onChange={(e) => cambiar("q", e.target.value)} />
        <select value={filtro.estado} onChange={(e) => cambiar("estado", e.target.value)}>
          <option value="">Todas las etapas</option>
          {ESTADOS.map((e) => <option key={e} value={e}>{ETIQUETA[e]}</option>)}
        </select>
        <select value={filtro.producto} onChange={(e) => cambiar("producto", e.target.value)}>
          <option value="">Todos los productos</option>
          {productos.map((p) => <option key={p.id} value={p.id}>{p.nombre}</option>)}
        </select>
        <select value={filtro.productor} onChange={(e) => cambiar("productor", e.target.value)}>
          <option value="">Todos los productores</option>
          {productores.map((p) => <option key={p.id} value={p.id}>{p.nombre}</option>)}
        </select>
        {params.size > 0 && <button className="secundario" onClick={() => setParams({}, { replace: true })}>Quitar filtros</button>}
      </div>

      {visibles.length === 0 ? (
        <Vacio>No hay lotes con esos filtros.</Vacio>
      ) : (
        <div className="tabla-caja">
          <table>
            <thead>
              <tr>
                <th>Código</th><th>Productor</th><th>Producto</th><th>Etapa</th>
                <th className="num">Estimado</th><th className="num">Neto</th><th>Calidad</th><th className="num">Valor</th><th>Fecha</th>
              </tr>
            </thead>
            <tbody>
              {visibles.map((l) => (
                <tr key={l.id} className="fila-click" onClick={() => navigate("/lotes/" + l.id)}>
                  <td><Link to={"/lotes/" + l.id} onClick={(e) => e.stopPropagation()}>{l.codigo}</Link></td>
                  <td>{l.expand?.productor?.nombre}</td>
                  <td>{l.expand?.producto?.nombre}</td>
                  <td><Estado estado={l.estado} /></td>
                  <td className="num">{kilos(l.cantidad_estimada)}</td>
                  <td className="num">{l.fecha_recepcion ? kilos(neto(l)) : "—"}</td>
                  <td>{l.calidad || "—"}</td>
                  <td className="num">{l.estado === "aceptado" ? dinero(valorLote(l, factores)) : "—"}</td>
                  <td>{l.fecha_recepcion ? "Recibido " + fechaCorta(l.fecha_recepcion) : "Prevista " + fechaDia(l.fecha_prevista)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
      <p className="nota">{visibles.length} de {lotes.length} lotes</p>

      {nuevo && <NuevoLoteModal productores={productores} productos={productos} onCerrar={() => setNuevo(false)} />}
    </>
  )
}
