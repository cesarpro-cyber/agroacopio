import { useState } from "react"
import { pb } from "../pb.js"
import Modal from "./Modal.jsx"
import { Campo, PieModal } from "./Ui.jsx"
import { useEnvio } from "../hooks/useEnvio.js"
import { useToast } from "../context/Toast.jsx"

// Alta y edición de un productor. El código (PRD-0001...) lo asigna el servidor.
export default function ProductorModal({ productor, onCerrar }) {
  const avisar = useToast()
  const { enviando, error, enviar } = useEnvio()
  const [nombre, setNombre] = useState(productor?.nombre || "")
  const [telefono, setTelefono] = useState(productor?.telefono || "")

  const guardar = async (e) => {
    e.preventDefault()
    const ok = await enviar(async () => {
      if (!/^[0-9]{8}$/.test(telefono)) throw new Error("El teléfono debe tener exactamente 8 dígitos.")
      if (productor) {
        await pb.collection("productores").update(productor.id, { nombre: nombre.trim(), telefono })
        avisar("Productor actualizado")
      } else {
        const nuevo = await pb.collection("productores").create({ nombre: nombre.trim(), telefono })
        avisar("Productor registrado con el código " + nuevo.codigo)
      }
    })
    if (ok) onCerrar()
  }

  return (
    <Modal titulo={productor ? "Editar productor" : "Registrar productor"} onCerrar={onCerrar}>
      <form onSubmit={guardar}>
        {productor && <p className="nota">Código: <strong>{productor.codigo}</strong> (no se puede cambiar)</p>}
        <Campo etiqueta="Nombre">
          <input value={nombre} onChange={(e) => setNombre(e.target.value)} required />
        </Campo>
        <Campo etiqueta="Teléfono" ayuda="8 dígitos, único por productor">
          <input value={telefono} onChange={(e) => setTelefono(e.target.value.replace(/\D/g, "").slice(0, 8))} inputMode="numeric" required />
        </Campo>
        {!productor && <p className="nota">Al guardar, el sistema le asigna su código de productor.</p>}
        <PieModal error={error} enviando={enviando} onCerrar={onCerrar} />
      </form>
    </Modal>
  )
}
