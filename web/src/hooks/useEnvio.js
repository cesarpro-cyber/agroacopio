import { useState } from "react"
import { mensajeError } from "../lib/format.js"

// Envío de un formulario: controla "enviando" y muestra el error que devuelva el servidor.
export function useEnvio() {
  const [enviando, setEnviando] = useState(false)
  const [error, setError] = useState("")

  const enviar = async (fn) => {
    setEnviando(true)
    setError("")
    try {
      await fn()
      return true
    } catch (e) {
      setError(mensajeError(e))
      return false
    } finally {
      setEnviando(false)
    }
  }
  return { enviando, error, enviar }
}
