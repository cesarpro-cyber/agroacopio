import { createContext, useCallback, useContext, useState } from "react"

const Contexto = createContext(() => {})
export const useToast = () => useContext(Contexto)

export function ToastProvider({ children }) {
  const [items, setItems] = useState([])

  const avisar = useCallback((texto, tipo = "ok") => {
    const id = Date.now() + Math.random()
    setItems((a) => [...a, { id, texto, tipo }])
    setTimeout(() => setItems((a) => a.filter((x) => x.id !== id)), 5000)
  }, [])

  return (
    <Contexto.Provider value={avisar}>
      {children}
      <div className="toasts" aria-live="polite">
        {items.map((t) => (
          <div key={t.id} className={"toast " + t.tipo}>{t.texto}</div>
        ))}
      </div>
    </Contexto.Provider>
  )
}
