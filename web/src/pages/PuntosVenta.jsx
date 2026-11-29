import { useState } from "react"
import { Link } from "react-router"
import { pb } from "../pb.js"
import { useDatos } from "../hooks/useDatos.js"
import { useEnvio } from "../hooks/useEnvio.js"
import { useToast } from "../context/Toast.jsx"
import Modal from "../components/Modal.jsx"
import { Cargando, ErrorCaja, Vacio, Campo, PieModal, Encabezado } from "../components/Ui.jsx"
import { mensajeError } from "../lib/format.js"

export default function PuntosVenta() {
  const avisar = useToast()
  const [modal, setModal] = useState(null) // null | "nuevo" | punto
  const { datos, cargando, error } = useDatos(() => pb.collection("puntos_venta").getFullList({ sort: "nombre" }), ["puntos_venta"])

  if (cargando) return <Cargando />
  if (!datos) return <ErrorCaja mensaje={error} />

  const borrar = async (p) => {
    if (!window.confirm("¿Borrar el punto de venta " + p.nombre + "?")) return
    try {
      await pb.collection("puntos_venta").delete(p.id)
      avisar("Punto de venta borrado")
    } catch (e) {
      avisar("No se puede borrar: el punto de venta tiene despachos asociados. " + mensajeError(e), "error")
    }
  }

  return (
    <>
      <Encabezado titulo="Puntos de venta">
        <button onClick={() => setModal("nuevo")}>Nuevo punto de venta</button>
      </Encabezado>
      {datos.length === 0 ? (
        <Vacio>No hay puntos de venta.</Vacio>
      ) : (
        <div className="tabla-caja">
          <table>
            <thead><tr><th>Nombre</th><th>Dirección</th><th></th></tr></thead>
            <tbody>
              {datos.map((p) => (
                <tr key={p.id}>
                  <td><Link to={"/puntos-venta/" + p.id}>{p.nombre}</Link></td>
                  <td>{p.direccion || "—"}</td>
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
      {modal && <PuntoModal punto={modal === "nuevo" ? null : modal} onCerrar={() => setModal(null)} />}
    </>
  )
}

function PuntoModal({ punto, onCerrar }) {
  const avisar = useToast()
  const { enviando, error, enviar } = useEnvio()
  const [nombre, setNombre] = useState(punto?.nombre || "")
  const [direccion, setDireccion] = useState(punto?.direccion || "")

  const guardar = async (e) => {
    e.preventDefault()
    const datos = { nombre: nombre.trim(), direccion: direccion.trim() }
    const ok = await enviar(async () => {
      if (punto) await pb.collection("puntos_venta").update(punto.id, datos)
      else await pb.collection("puntos_venta").create(datos)
      avisar(punto ? "Punto de venta actualizado" : "Punto de venta creado")
    })
    if (ok) onCerrar()
  }

  return (
    <Modal titulo={punto ? "Editar punto de venta" : "Nuevo punto de venta"} onCerrar={onCerrar}>
      <form onSubmit={guardar}>
        <Campo etiqueta="Nombre"><input value={nombre} onChange={(e) => setNombre(e.target.value)} required /></Campo>
        <Campo etiqueta="Dirección"><input value={direccion} onChange={(e) => setDireccion(e.target.value)} /></Campo>
        <PieModal error={error} enviando={enviando} onCerrar={onCerrar} />
      </form>
    </Modal>
  )
}
