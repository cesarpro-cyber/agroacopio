# AgroAcopio · panel web (React)

Panel de administración para el personal del centro de acopio. Habla únicamente con el servidor
PocketBase, a través del SDK oficial de JavaScript. No hay inicio de sesión: quien abre el panel
es personal del centro por definición.

**Versiones:** React 19 · react-router 7 · Vite 6 · `pocketbase` (SDK JS) 0.26 · PocketBase 0.40.6 · Node 26.

## Cómo ejecutarlo

1. Arranca el servidor (`backend/`, ver su README). Debe estar en `http://127.0.0.1:8090`.
2. En esta carpeta:

   ```
   npm install
   npm run dev
   ```

   Se abre en `http://localhost:5173`.
3. Si el servidor está en otra dirección, copia `.env.example` a `.env` y cambia `VITE_PB_URL`.
4. Versión de producción: `npm run build` (genera `dist/`).

## Estructura

```
src/
├── pb.js                 cliente único del SDK de PocketBase
├── App.jsx               rutas
├── lib/                  formato, etapas y cálculos (neto, valor, vencimiento)
├── hooks/
│   ├── useDatos.js       carga datos y los recarga solos con las suscripciones en tiempo real
│   └── useEnvio.js       envío de formularios y errores del servidor
├── context/              avisos (toasts) y factores de calidad
├── components/           diseño, modales y formularios reutilizables
└── pages/                una pantalla por ruta
```

## Pantallas

| Ruta | Qué hace |
|------|----------|
| `/` | Resumen: lotes por etapa, kilos por producto, lotes por vencer y deuda total |
| `/lotes` | Todos los lotes; filtro por etapa, producto y productor; búsqueda por código o nombre; registrar un lote que llega sin aviso |
| `/lotes/:id` | Pesaje, paso a control, aceptar (con calidad) o rechazar (con motivo), despachos e historial de etapas |
| `/inventario` | Kilos por producto con el lote que vence primero arriba; lotes por vencer; despachos a puntos de venta |
| `/productores` y `/productores/:id` | Alta de productores (el servidor asigna el código), cuenta (acreditado, pagado, saldo), pagos e historial |
| `/productos` | Catálogo: precio vigente por kilo y vida útil |
| `/puntos-venta` y `/puntos-venta/:id` | Puntos de venta e historial de lo despachado a cada uno |

## Cómo se mantiene al día

Cada pantalla usa `useDatos`, que se suscribe (`pb.collection(...).subscribe("*", ...)`) a las colecciones
que muestra. Cuando otra persona cambia algo (otro navegador o la app de un productor), el servidor avisa
y la pantalla vuelve a pedir sus datos. No hace falta recargar la página.

## Dónde están las reglas

Ninguna regla del negocio vive aquí. El panel muestra los mensajes de error que devuelve el servidor
(por ejemplo "Primero debe despacharse el lote LOT-0002...") y los cálculos (saldo, inventario) los hace el
servidor (`/api/agro/...`). Las fórmulas que sí se repiten en el cliente (peso neto, valor y vencimiento de un
lote) están en `src/lib/calculos.js` y son las mismas que usa el servidor en `backend/pb_hooks/lib.js`.
