import { Routes, Route, Navigate } from "react-router"
import { ToastProvider } from "./context/Toast.jsx"
import { FactoresProvider } from "./context/Factores.jsx"
import Layout from "./components/Layout.jsx"
import Resumen from "./pages/Resumen.jsx"
import Lotes from "./pages/Lotes.jsx"
import LoteDetalle from "./pages/LoteDetalle.jsx"
import Inventario from "./pages/Inventario.jsx"
import Productores from "./pages/Productores.jsx"
import ProductorDetalle from "./pages/ProductorDetalle.jsx"
import Productos from "./pages/Productos.jsx"
import PuntosVenta from "./pages/PuntosVenta.jsx"
import PuntoVentaDetalle from "./pages/PuntoVentaDetalle.jsx"

export default function App() {
  return (
    <ToastProvider>
      <FactoresProvider>
        <Routes>
          <Route element={<Layout />}>
            <Route index element={<Resumen />} />
            <Route path="lotes" element={<Lotes />} />
            <Route path="lotes/:id" element={<LoteDetalle />} />
            <Route path="inventario" element={<Inventario />} />
            <Route path="productores" element={<Productores />} />
            <Route path="productores/:id" element={<ProductorDetalle />} />
            <Route path="productos" element={<Productos />} />
            <Route path="puntos-venta" element={<PuntosVenta />} />
            <Route path="puntos-venta/:id" element={<PuntoVentaDetalle />} />
            <Route path="*" element={<Navigate to="/" replace />} />
          </Route>
        </Routes>
      </FactoresProvider>
    </ToastProvider>
  )
}
