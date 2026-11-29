import { useState } from "react"
import { pb } from "../pb.js"
import { useDatos } from "../hooks/useDatos.js"
import { useEnvio } from "../hooks/useEnvio.js"
import { useToast } from "../context/Toast.jsx"
import Modal from "../components/Modal.jsx"
import { Cargando, ErrorCaja, Vacio, Campo, PieModal, Encabezado } from "../components/Ui.jsx"
import { dinero, mensajeError } from "../lib/format.js"

// Catálogo: precio vigente por kilo y vida útil en días.
export default function Productos() {
  const avisar = useToast()
  const [modal, setModal] = useState(null) // null | "nuevo" | producto
  const { datos, cargando, error } = useDatos(() => pb.collection("productos").getFullList({ sort: "nombre" }), ["productos"])

  if (cargando) return <Cargando />
  if (!datos) return <ErrorCaja mensaje={error} />

  const borrar = async (p) => {
    if (!window.confirm("¿Borrar el producto " + p.nombre + "?")) return
    try {
      await pb.collection("productos").delete(p.id)
      avisar("Producto borrado")
    } catch (e) {
      avisar("No se puede borrar: el producto tiene lotes asociados. " + mensajeError(e), "error")
    }
  }

  return (
    <>
      <Encabezado titulo="Productos">
        <button onClick={() => setModal("nuevo")}>Nuevo producto</button>
      </Encabezado>
      <p className="nota">Si cambias un precio, los lotes ya aceptados conservan el precio con el que se aceptaron.</p>
      {datos.length === 0 ? (
        <Vacio>No hay productos.</Vacio>
      ) : (
        <div className="tabla-caja">
          <table>
            <thead><tr><th>Producto</th><th className="num">Precio por kilo</th><th className="num">Vida útil</th><th></th></tr></thead>
            <tbody>
              {datos.map((p) => (
                <tr key={p.id}>
                  <td>{p.nombre}</td>
                  <td className="num">{dinero(p.precio_kg)}</td>
                  <td className="num">{p.vida_util_dias} días</td>
                  <td className="num">
                    <button className="chico secundario" onClick={() => setModal(p)}>Editar</button>{" "}
                    <button className="chico peligro" onClick={() => borrar(p)}>Borrar</button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
      {modal && <ProductoModal producto={modal === "nuevo" ? null : modal} onCerrar={() => setModal(null)} />}
    </>
  )
}

function ProductoModal({ producto, onCerrar }) {
  const avisar = useToast()
  const { enviando, error, enviar } = useEnvio()
  const [nombre, setNombre] = useState(producto?.nombre || "")
  const [precio, setPrecio] = useState(producto ? String(producto.precio_kg) : "")
  const [vida, setVida] = useState(producto ? String(producto.vida_util_dias) : "")

  const guardar = async (e) => {
    e.preventDefault()
    const datos = { nombre: nombre.trim(), precio_kg: Number(precio), vida_util_dias: Number(vida) }
    const ok = await enviar(async () => {
      if (producto) await pb.collection("productos").update(producto.id, datos)
      else await pb.collection("productos").create(datos)
      avisar(producto ? "Producto actualizado" : "Producto creado")
    })
    if (ok) onCerrar()
  }

  return (
    <Modal titulo={producto ? "Editar producto" : "Nuevo producto"} onCerrar={onCerrar}>
      <form onSubmit={guardar}>
        <Campo etiqueta="Nombre"><input value={nombre} onChange={(e) => setNombre(e.target.value)} required /></Campo>
        <div className="fila">
          <Campo etiqueta="Precio vigente por kilo"><input type="number" step="0.01" min="0" value={precio} onChange={(e) => setPrecio(e.target.value)} required /></Campo>
          <Campo etiqueta="Vida útil (días)"><input type="number" step="1" min="1" value={vida} onChange={(e) => setVida(e.target.value)} required /></Campo>
        </div>
        <PieModal error={error} enviando={enviando} onCerrar={onCerrar} />
      </form>
    </Modal>
  )
}
