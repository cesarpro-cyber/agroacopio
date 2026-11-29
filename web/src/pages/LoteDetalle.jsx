import { useState } from "react"
import { Link, useParams } from "react-router"
import { pb } from "../pb.js"
import { useDatos } from "../hooks/useDatos.js"
import { useEnvio } from "../hooks/useEnvio.js"
import { useFactores } from "../context/Factores.jsx"
import { useToast } from "../context/Toast.jsx"
import Modal from "../components/Modal.jsx"
import DespacharModal from "../components/DespacharModal.jsx"
import { Cargando, ErrorCaja, Estado, Campo, PieModal, Encabezado } from "../components/Ui.jsx"
import { CALIDADES, ETIQUETA } from "../lib/estados.js"
import { dinero, fechaCorta, fechaDia, fechaHora, kilos, mensajeError } from "../lib/format.js"
import { diasRestantes, estaVencido, neto, valorLote, vencimiento } from "../lib/calculos.js"

export default function LoteDetalle() {
  const { id } = useParams()
  const factores = useFactores()
  const avisar = useToast()
  const [modal, setModal] = useState(null)

  const { datos, cargando, error } = useDatos(async () => {
    const filtro = pb.filter("lote = {:id}", { id })
    const [lote, eventos, despachos, puntos] = await Promise.all([
      pb.collection("lotes").getOne(id, { expand: "productor,producto" }),
      pb.collection("eventos").getFullList({ filter: filtro, sort: "created" }),
      pb.collection("despachos").getFullList({ filter: filtro, sort: "created", expand: "punto_venta" }),
      pb.collection("puntos_venta").getFullList({ sort: "nombre" }),
    ])
    return { lote, eventos, despachos, puntos }
  }, ["lotes", "eventos", "despachos", "productos"], [id])

  if (cargando) return <Cargando />
  if (!datos) return <ErrorCaja mensaje={error} />

  const { lote, eventos, despachos, puntos } = datos
  const productor = lote.expand?.productor
  const producto = lote.expand?.producto
  const pesoNeto = neto(lote)
  const despachado = despachos.reduce((s, d) => s + d.cantidad, 0)
  const existencia = Math.max(0, pesoNeto - despachado)
  const venc = vencimiento(lote, producto)
  const vencido = estaVencido(venc)
  const dias = diasRestantes(venc)

  const intentar = async (accion, ok) => {
    try {
      await accion()
      avisar(ok)
    } catch (e) {
      avisar(mensajeError(e), "error")
    }
  }
  const mover = (cambios, ok) => intentar(() => pb.collection("lotes").update(lote.id, cambios), ok)

  return (
    <>
      <p className="migas"><Link to="/lotes">Lotes</Link> / {lote.codigo}</p>
      <Encabezado titulo={lote.codigo}>
        <Estado estado={lote.estado} />
        {lote.estado === "anunciado" && (
          <>
            <button onClick={() => setModal("recibir")}>Recibir y pesar</button>
            <button className="peligro" onClick={() => window.confirm("¿Cancelar el anuncio de este lote?") && mover({ estado: "cancelado" }, "Anuncio cancelado")}>
              Cancelar anuncio
            </button>
          </>
        )}
        {lote.estado === "recibido" && <button onClick={() => mover({ estado: "en_control" }, "El lote pasó a control")}>Pasar a control</button>}
        {lote.estado === "en_control" && (
          <>
            <button onClick={() => setModal("aceptar")}>Aceptar</button>
            <button className="peligro" onClick={() => setModal("rechazar")}>Rechazar</button>
          </>
        )}
        {lote.estado === "aceptado" && existencia > 0 && !vencido && (
          <button onClick={() => setModal("despachar")}>Despachar</button>
        )}
      </Encabezado>

      <section className="panel rejilla">
        <div><span className="etq">Productor</span><Link to={"/productores/" + productor?.id}>{productor?.codigo} · {productor?.nombre}</Link></div>
        <div><span className="etq">Producto</span>{producto?.nombre}</div>
        <div><span className="etq">Cantidad estimada</span>{kilos(lote.cantidad_estimada)}</div>
        <div><span className="etq">Fecha prevista</span>{fechaDia(lote.fecha_prevista)}</div>
        {lote.fecha_recepcion && (
          <>
            <div><span className="etq">Fecha de recepción</span>{fechaCorta(lote.fecha_recepcion)}</div>
            <div><span className="etq">Peso bruto</span>{kilos(lote.peso_bruto)}</div>
            <div><span className="etq">Peso del recipiente</span>{kilos(lote.peso_recipiente)}</div>
            <div><span className="etq">Peso neto</span><strong>{kilos(pesoNeto)}</strong></div>
          </>
        )}
        {lote.estado === "aceptado" && (
          <>
            <div><span className="etq">Calidad</span>{lote.calidad} ({Math.round((factores[lote.calidad] || 0) * 100)} %)</div>
            <div><span className="etq">Precio por kilo</span>{dinero(lote.precio_kg)}</div>
            <div><span className="etq">Valor del lote</span><strong>{dinero(valorLote(lote, factores))}</strong></div>
            <div><span className="etq">Vencimiento</span>
              {fechaDia(venc)} {vencido ? <span className="etiqueta peligro">Vencido</span> : dias <= 3 ? <span className="etiqueta aviso">Vence en {dias} día(s)</span> : null}
            </div>
            <div><span className="etq">Existencia</span><strong>{kilos(existencia)}</strong> de {kilos(pesoNeto)}</div>
          </>
        )}
        {lote.estado === "rechazado" && <div className="ancho"><span className="etq">Motivo del rechazo</span>{lote.motivo_rechazo}</div>}
        {lote.fotos?.length > 0 && (
          <div className="ancho">
            <span className="etq">Fotos</span>
            <div className="fotos">
              {lote.fotos.map((f) => <img key={f} src={pb.files.getURL(lote, f, { thumb: "200x200" })} alt={"Foto del lote " + lote.codigo} />)}
            </div>
          </div>
        )}
      </section>

      <section className="panel">
        <h2>Historial de etapas</h2>
        <ol className="linea-tiempo">
          {eventos.map((ev) => (
            <li key={ev.id}>
              <strong>{ETIQUETA[ev.estado_nuevo]}</strong>
              <span>{ev.estado_anterior ? "desde " + ETIQUETA[ev.estado_anterior] : "registro del lote"} · {fechaHora(ev.created)}</span>
              {ev.nota && <em>{ev.nota}</em>}
            </li>
          ))}
        </ol>
      </section>

      {lote.estado === "aceptado" && (
        <section className="panel">
          <h2>Despachos</h2>
          {despachos.length === 0 ? (
            <p className="vacio">Este lote todavía no se ha despachado.</p>
          ) : (
            <div className="tabla-caja">
              <table>
                <thead><tr><th>Fecha</th><th>Punto de venta</th><th className="num">Cantidad</th></tr></thead>
                <tbody>
                  {despachos.map((d) => (
                    <tr key={d.id}>
                      <td>{fechaHora(d.created)}</td>
                      <td><Link to={"/puntos-venta/" + d.punto_venta}>{d.expand?.punto_venta?.nombre}</Link></td>
                      <td className="num">{kilos(d.cantidad)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </section>
      )}

      {modal === "recibir" && <RecibirModal lote={lote} onCerrar={() => setModal(null)} />}
      {modal === "aceptar" && <AceptarModal lote={lote} producto={producto} factores={factores} onCerrar={() => setModal(null)} />}
      {modal === "rechazar" && <RechazarModal lote={lote} onCerrar={() => setModal(null)} />}
      {modal === "despachar" && (
        <DespacharModal lote={{ id: lote.id, codigo: lote.codigo, existencia }} puntos={puntos} onCerrar={() => setModal(null)} />
      )}
    </>
  )
}

function RecibirModal({ lote, onCerrar }) {
  const avisar = useToast()
  const { enviando, error, enviar } = useEnvio()
  const [bruto, setBruto] = useState("")
  const [recipiente, setRecipiente] = useState("0")
  const pesoNeto = neto({ peso_bruto: Number(bruto) || 0, peso_recipiente: Number(recipiente) || 0 })

  const guardar = async (e) => {
    e.preventDefault()
    const ok = await enviar(() =>
      pb.collection("lotes").update(lote.id, {
        estado: "recibido",
        peso_bruto: Number(bruto),
        peso_recipiente: Number(recipiente || 0),
      })
    )
    if (ok) {
      avisar("Lote recibido")
      onCerrar()
    }
  }

  return (
    <Modal titulo="Recibir y pesar el lote" onCerrar={onCerrar}>
      <form onSubmit={guardar}>
        <div className="fila">
          <Campo etiqueta="Peso bruto (kg)">
            <input type="number" step="0.01" min="0" value={bruto} onChange={(e) => setBruto(e.target.value)} required />
          </Campo>
          <Campo etiqueta="Peso del recipiente (kg)" ayuda="Jabas, cajas o sacos">
            <input type="number" step="0.01" min="0" value={recipiente} onChange={(e) => setRecipiente(e.target.value)} />
          </Campo>
        </div>
        <p className="nota">Peso neto: <strong>{kilos(pesoNeto)}</strong>. Una vez recibido, los pesos ya no se pueden cambiar.</p>
        <PieModal error={error} enviando={enviando} onCerrar={onCerrar} texto="Recibir" />
      </form>
    </Modal>
  )
}

function AceptarModal({ lote, producto, factores, onCerrar }) {
  const avisar = useToast()
  const { enviando, error, enviar } = useEnvio()
  const [calidad, setCalidad] = useState("A")
  const precio = producto?.precio_kg || 0
  const estimado = (c) => Math.round(neto(lote) * precio * (factores[c] || 0) * 100) / 100

  const guardar = async (e) => {
    e.preventDefault()
    const ok = await enviar(() => pb.collection("lotes").update(lote.id, { estado: "aceptado", calidad }))
    if (ok) {
      avisar("Lote aceptado con calidad " + calidad)
      onCerrar()
    }
  }

  return (
    <Modal titulo="Aceptar el lote" onCerrar={onCerrar}>
      <form onSubmit={guardar}>
        <p className="nota">El precio por kilo se fija ahora: <strong>{dinero(precio)}</strong> ({producto?.nombre}). Después no cambia.</p>
        <div className="opciones">
          {CALIDADES.map((c) => (
            <label key={c} className={"opcion " + (calidad === c ? "marcada" : "")}>
              <input type="radio" name="calidad" value={c} checked={calidad === c} onChange={() => setCalidad(c)} />
              <strong>Calidad {c}</strong>
              <span>paga el {Math.round((factores[c] || 0) * 100)} %</span>
              <span>{dinero(estimado(c))}</span>
            </label>
          ))}
        </div>
        <PieModal error={error} enviando={enviando} onCerrar={onCerrar} texto="Aceptar lote" />
      </form>
    </Modal>
  )
}

function RechazarModal({ lote, onCerrar }) {
  const avisar = useToast()
  const { enviando, error, enviar } = useEnvio()
  const [motivo, setMotivo] = useState("")

  const guardar = async (e) => {
    e.preventDefault()
    const ok = await enviar(() => pb.collection("lotes").update(lote.id, { estado: "rechazado", motivo_rechazo: motivo }))
    if (ok) {
      avisar("Lote rechazado")
      onCerrar()
    }
  }

  return (
    <Modal titulo="Rechazar el lote" onCerrar={onCerrar}>
      <form onSubmit={guardar}>
        <Campo etiqueta="Motivo del rechazo" ayuda="Un lote rechazado no se paga.">
          <textarea rows="3" value={motivo} onChange={(e) => setMotivo(e.target.value)} required />
        </Campo>
        <PieModal error={error} enviando={enviando} onCerrar={onCerrar} texto="Rechazar lote" />
      </form>
    </Modal>
  )
}
