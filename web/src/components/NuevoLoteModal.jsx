import { useState } from "react"
import { useNavigate } from "react-router"
import { pb } from "../pb.js"
import Modal from "./Modal.jsx"
import { Campo, PieModal } from "./Ui.jsx"
import { useEnvio } from "../hooks/useEnvio.js"
import { useToast } from "../context/Toast.jsx"
import { hoy, neto } from "../lib/calculos.js"
import { mensajeError } from "../lib/format.js"

// Lote que llega al centro sin aviso previo: se registra como "anunciado" (todo lote nace así)
// y enseguida se recibe con su pesaje.
export default function NuevoLoteModal({ productores, productos, onCerrar }) {
  const navigate = useNavigate()
  const avisar = useToast()
  const { enviando, error, enviar } = useEnvio()
  const [f, setF] = useState({ productor: "", producto: "", bruto: "", recipiente: "0" })
  const cambiar = (campo) => (e) => setF({ ...f, [campo]: e.target.value })
  const pesoNeto = neto({ peso_bruto: Number(f.bruto) || 0, peso_recipiente: Number(f.recipiente) || 0 })

  const guardar = async (e) => {
    e.preventDefault()
    let creado = null
    const ok = await enviar(async () => {
      const bruto = Number(f.bruto)
      const recipiente = Number(f.recipiente || 0)
      if (!f.productor || !f.producto) throw new Error("Elige el productor y el producto.")
      if (!(bruto > 0)) throw new Error("El peso bruto debe ser mayor que cero.")
      if (recipiente < 0 || recipiente >= bruto) {
        throw new Error("El peso del recipiente debe ser menor que el peso bruto.")
      }
      const lote = await pb.collection("lotes").create({
        productor: f.productor,
        producto: f.producto,
        cantidad_estimada: bruto,
        fecha_prevista: hoy(),
      })
      try {
        creado = await pb.collection("lotes").update(lote.id, {
          estado: "recibido",
          peso_bruto: bruto,
          peso_recipiente: recipiente,
        })
      } catch (err) {
        throw new Error("El lote " + lote.codigo + " se creó como anunciado, pero no se pudo recibir: " + mensajeError(err))
      }
    })
    if (ok && creado) {
      avisar("Lote " + creado.codigo + " recibido")
      onCerrar()
      navigate("/lotes/" + creado.id)
    }
  }

  return (
    <Modal titulo="Registrar lote que llega" onCerrar={onCerrar}>
      <form onSubmit={guardar}>
        <Campo etiqueta="Productor">
          <select value={f.productor} onChange={cambiar("productor")} required>
            <option value="">Elige…</option>
            {productores.map((p) => <option key={p.id} value={p.id}>{p.codigo} · {p.nombre}</option>)}
          </select>
        </Campo>
        <Campo etiqueta="Producto">
          <select value={f.producto} onChange={cambiar("producto")} required>
            <option value="">Elige…</option>
            {productos.map((p) => <option key={p.id} value={p.id}>{p.nombre}</option>)}
          </select>
        </Campo>
        <div className="fila">
          <Campo etiqueta="Peso bruto (kg)">
            <input type="number" step="0.01" min="0" value={f.bruto} onChange={cambiar("bruto")} required />
          </Campo>
          <Campo etiqueta="Peso del recipiente (kg)">
            <input type="number" step="0.01" min="0" value={f.recipiente} onChange={cambiar("recipiente")} />
          </Campo>
        </div>
        <p className="nota">Peso neto: <strong>{pesoNeto.toLocaleString("es", { maximumFractionDigits: 2 })} kg</strong></p>
        <PieModal error={error} enviando={enviando} onCerrar={onCerrar} texto="Registrar y recibir" />
      </form>
    </Modal>
  )
}
