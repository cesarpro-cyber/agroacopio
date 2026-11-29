import { useState } from "react"
import { pb } from "../pb.js"
import Modal from "./Modal.jsx"
import { Campo, PieModal } from "./Ui.jsx"
import { useEnvio } from "../hooks/useEnvio.js"
import { useToast } from "../context/Toast.jsx"
import { kilos } from "../lib/format.js"

// Registra un despacho. Las reglas (existencias, primero vence primero sale, lote vencido)
// las valida el servidor: si rechaza el despacho, aquí se muestra su mensaje.
export default function DespacharModal({ lote, puntos, onCerrar }) {
  const avisar = useToast()
  const { enviando, error, enviar } = useEnvio()
  const [punto, setPunto] = useState("")
  const [cantidad, setCantidad] = useState(String(Math.round(lote.existencia * 100) / 100))

  const guardar = async (e) => {
    e.preventDefault()
    const ok = await enviar(() =>
      pb.collection("despachos").create({ lote: lote.id, punto_venta: punto, cantidad: Number(cantidad) })
    )
    if (ok) {
      avisar("Despacho registrado: " + kilos(Number(cantidad)) + " del lote " + lote.codigo)
      onCerrar()
    }
  }

  return (
    <Modal titulo={"Despachar lote " + lote.codigo} onCerrar={onCerrar}>
      <form onSubmit={guardar}>
        <p className="nota">Existencia disponible: <strong>{kilos(lote.existencia)}</strong></p>
        <Campo etiqueta="Punto de venta">
          <select value={punto} onChange={(e) => setPunto(e.target.value)} required>
            <option value="">Elige…</option>
            {puntos.map((p) => <option key={p.id} value={p.id}>{p.nombre}</option>)}
          </select>
        </Campo>
        <Campo etiqueta="Cantidad (kg)">
          <input type="number" step="0.01" min="0" value={cantidad} onChange={(e) => setCantidad(e.target.value)} required />
        </Campo>
        <PieModal error={error} enviando={enviando} onCerrar={onCerrar} texto="Despachar" />
      </form>
    </Modal>
  )
}
