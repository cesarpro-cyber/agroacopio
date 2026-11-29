import { useState } from "react"
import { Link, useNavigate, useParams } from "react-router"
import { pb } from "../pb.js"
import { useDatos } from "../hooks/useDatos.js"
import { useEnvio } from "../hooks/useEnvio.js"
import { useFactores } from "../context/Factores.jsx"
import { useToast } from "../context/Toast.jsx"
import ProductorModal from "../components/ProductorModal.jsx"
import { Cargando, ErrorCaja, Vacio, Estado, Tarjeta, Encabezado } from "../components/Ui.jsx"
import { dinero, fechaCorta, fechaDia, fechaHora, kilos, mensajeError } from "../lib/format.js"
import { neto, valorLote } from "../lib/calculos.js"

export default function ProductorDetalle() {
  const { id } = useParams()
  const navigate = useNavigate()
  const factores = useFactores()
  const avisar = useToast()
  const [editando, setEditando] = useState(false)
  const [monto, setMonto] = useState("")
  const { enviando, error: errorPago, enviar } = useEnvio()

  const { datos, cargando, error } = useDatos(async () => {
    const filtro = pb.filter("productor = {:id}", { id })
    const [productor, cuenta, lotes, pagos] = await Promise.all([
      pb.collection("productores").getOne(id),
      pb.send("/api/agro/productores/" + id + "/cuenta", { method: "GET" }),
      pb.collection("lotes").getFullList({ filter: filtro, sort: "-created", expand: "producto" }),
      pb.collection("pagos").getFullList({ filter: filtro, sort: "-created" }),
    ])
    return { productor, cuenta, lotes, pagos }
  }, ["productores", "lotes", "pagos", "productos"], [id])

  if (cargando) return <Cargando />
  if (!datos) return <ErrorCaja mensaje={error} />
  const { productor, cuenta, lotes, pagos } = datos

  // El servidor es quien impide que un pago supere el saldo, aunque aquí se avise antes.
  const pagar = async (e) => {
    e.preventDefault()
    const ok = await enviar(() => pb.collection("pagos").create({ productor: id, monto: Number(monto) }))
    if (ok) {
      avisar("Pago de " + dinero(Number(monto)) + " registrado")
      setMonto("")
    }
  }

  const borrar = async () => {
    if (!window.confirm("¿Borrar a " + productor.nombre + "?")) return
    try {
      await pb.collection("productores").delete(id)
      avisar("Productor borrado")
      navigate("/productores")
    } catch (e) {
      avisar("No se puede borrar: el productor tiene registros asociados. " + mensajeError(e), "error")
    }
  }

  return (
    <>
      <p className="migas"><Link to="/productores">Productores</Link> / {productor.codigo}</p>
      <Encabezado titulo={productor.nombre}>
        <button className="secundario" onClick={() => setEditando(true)}>Editar</button>
        <button className="peligro" onClick={borrar}>Borrar</button>
      </Encabezado>
      <p className="nota">Código <strong>{productor.codigo}</strong> · Teléfono {productor.telefono}</p>

      <div className="tarjetas">
        <Tarjeta titulo="Total acreditado" valor={dinero(cuenta.acreditado)} nota="lotes aceptados" />
        <Tarjeta titulo="Total pagado" valor={dinero(cuenta.pagado)} />
        <Tarjeta titulo="Saldo pendiente" valor={dinero(cuenta.saldo)} tono={cuenta.saldo > 0 ? "aviso" : ""} />
      </div>

      <section className="panel">
        <h2>Registrar un pago</h2>
        {cuenta.saldo <= 0 ? (
          <p className="vacio">No tiene saldo pendiente.</p>
        ) : (
          <form className="en-linea" onSubmit={pagar}>
            <input type="number" step="0.01" min="0" placeholder="Monto" value={monto} onChange={(e) => setMonto(e.target.value)} required />
            <button type="button" className="secundario" onClick={() => setMonto(String(cuenta.saldo))}>Pagar todo el saldo</button>
            <button type="submit" disabled={enviando}>{enviando ? "Registrando…" : "Registrar pago"}</button>
          </form>
        )}
        {errorPago && <div className="caja error">{errorPago}</div>}
      </section>

      <section className="panel">
        <h2>Lotes</h2>
        {lotes.length === 0 ? (
          <Vacio>Este productor todavía no tiene lotes.</Vacio>
        ) : (
          <div className="tabla-caja">
            <table>
              <thead><tr><th>Código</th><th>Producto</th><th>Etapa</th><th className="num">Neto</th><th>Calidad</th><th className="num">Valor</th><th>Fecha</th></tr></thead>
              <tbody>
                {lotes.map((l) => (
                  <tr key={l.id}>
                    <td><Link to={"/lotes/" + l.id}>{l.codigo}</Link></td>
                    <td>{l.expand?.producto?.nombre}</td>
                    <td><Estado estado={l.estado} /></td>
                    <td className="num">{l.fecha_recepcion ? kilos(neto(l)) : "—"}</td>
                    <td>{l.calidad || "—"}</td>
                    <td className="num">{l.estado === "aceptado" ? dinero(valorLote(l, factores)) : "—"}</td>
                    <td>{l.fecha_recepcion ? fechaCorta(l.fecha_recepcion) : "Prevista " + fechaDia(l.fecha_prevista)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>

      <section className="panel">
        <h2>Historial de pagos</h2>
        {pagos.length === 0 ? (
          <Vacio>No se le ha pagado todavía.</Vacio>
        ) : (
          <div className="tabla-caja">
            <table>
              <thead><tr><th>Fecha</th><th className="num">Monto</th></tr></thead>
              <tbody>{pagos.map((p) => <tr key={p.id}><td>{fechaHora(p.created)}</td><td className="num">{dinero(p.monto)}</td></tr>)}</tbody>
            </table>
          </div>
        )}
      </section>

      {editando && <ProductorModal productor={productor} onCerrar={() => setEditando(false)} />}
    </>
  )
}
