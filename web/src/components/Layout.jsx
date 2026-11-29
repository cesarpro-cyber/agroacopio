import { NavLink, Outlet } from "react-router"

const ENLACES = [
  ["/", "Resumen"],
  ["/lotes", "Lotes"],
  ["/inventario", "Inventario"],
  ["/productores", "Productores"],
  ["/productos", "Productos"],
  ["/puntos-venta", "Puntos de venta"],
]

export default function Layout() {
  return (
    <div className="app">
      <aside className="lateral">
        <div className="marca">
          AgroAcopio
          <small>Panel del centro de acopio</small>
        </div>
        <nav>
          {ENLACES.map(([ruta, texto]) => (
            <NavLink key={ruta} to={ruta} end={ruta === "/"} className={({ isActive }) => (isActive ? "activo" : "")}>
              {texto}
            </NavLink>
          ))}
        </nav>
        <p className="pie">Se actualiza en tiempo real</p>
      </aside>
      <main className="contenido">
        <Outlet />
      </main>
    </div>
  )
}
