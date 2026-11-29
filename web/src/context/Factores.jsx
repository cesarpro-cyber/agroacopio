import { createContext, useContext, useEffect, useState } from "react"
import { pb } from "../pb.js"
import { FACTORES_DEFECTO } from "../lib/calculos.js"

const Contexto = createContext(FACTORES_DEFECTO)
export const useFactores = () => useContext(Contexto)

// Factor de cada calidad (A 100 %, B 70 %, C 40 %): lo define el servidor.
export function FactoresProvider({ children }) {
  const [factores, setFactores] = useState(FACTORES_DEFECTO)

  useEffect(() => {
    pb.send("/api/agro/factores", { method: "GET" })
      .then((r) => setFactores(r.factores))
      .catch(() => {})
  }, [])

  return <Contexto.Provider value={factores}>{children}</Contexto.Provider>
}
