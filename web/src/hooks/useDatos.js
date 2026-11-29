import { useCallback, useEffect, useRef, useState } from "react"
import { pb } from "../pb.js"
import { mensajeError } from "../lib/format.js"

// Carga datos y los vuelve a cargar solos cuando alguien cambia algo en el servidor
// (otro navegador, la app de un productor...), gracias a las suscripciones en tiempo real
// del SDK. No hace falta recargar la página.
//
//   cargar:       función async que devuelve los datos
//   colecciones:  colecciones que, al cambiar, obligan a recargar
//   deps:         valores (por ejemplo el id de la ruta) que obligan a recargar al cambiar
export function useDatos(cargar, colecciones = [], deps = []) {
  const [estado, setEstado] = useState({ datos: null, cargando: true, error: "" })
  const cargarRef = useRef(cargar)
  cargarRef.current = cargar

  const recargar = useCallback(async () => {
    try {
      const datos = await cargarRef.current()
      setEstado({ datos, cargando: false, error: "" })
    } catch (e) {
      setEstado((prev) => ({ ...prev, cargando: false, error: mensajeError(e) }))
    }
  }, [])

  useEffect(() => {
    recargar()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [recargar, ...deps])

  const clave = colecciones.join(",")
  useEffect(() => {
    let cancelado = false
    let temporizador
    const bajas = []
    const alCambiar = () => {
      clearTimeout(temporizador)
      temporizador = setTimeout(recargar, 150)
    }
    colecciones.forEach(async (c) => {
      try {
        const baja = await pb.collection(c).subscribe("*", alCambiar)
        if (cancelado) baja()
        else bajas.push(baja)
      } catch {
        /* sin conexión: la pantalla sigue mostrando lo último que cargó */
      }
    })
    return () => {
      cancelado = true
      clearTimeout(temporizador)
      bajas.forEach((b) => b())
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [clave, recargar])

  return { ...estado, recargar }
}
