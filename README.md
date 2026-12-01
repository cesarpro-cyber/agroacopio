# AgroAcopio

Plataforma de gestión de un centro de acopio agropecuario, en tres piezas que comparten los mismos datos:

| Carpeta | Pieza | Tecnología |
|---------|-------|-----------|
| `backend/` | Servidor central: guarda los datos y hace cumplir las reglas del centro | PocketBase 0.40.6 (hooks y migraciones en JavaScript) |
| `web/` | Panel de administración para el personal del centro | React 19 + react-router 7 + Vite 6 + SDK JS de PocketBase |
| `mobile/` | App Android para los productores | Flutter 3.50.0 + Riverpod + SDK Dart de PocketBase |

Las dos aplicaciones no se comunican entre sí: todo pasa por el servidor.

**Versiones usadas:** PocketBase 0.40.6 · Flutter 3.50.0 · Node 26 · React 19 · SDK JS `pocketbase` 0.26 · SDK Dart `pocketbase` 0.23.
**Application id de la app:** `com.agroacopio.agroacopio`

## Levantar el proyecto desde cero

El orden importa: primero el servidor, después el panel web y por último la app.

### 1. Servidor (`backend/`)

1. Descarga PocketBase **0.40.6** para tu sistema y deja el ejecutable dentro de `backend/` (no se sube al repositorio).
2. Desde `backend/`:

   ```
   .\pocketbase.exe serve
   ```

   Queda en `http://127.0.0.1:8090`. La carpeta `pb_data/` del repositorio ya trae los datos de prueba cargados.
   Si se borra `pb_data/`, al arrancar el servidor aplica las migraciones (crea las colecciones y carga los datos de prueba).
3. Pruebas de las garantías del servidor (sobre una copia de los datos): ver `backend/README.md` y `backend/tests/probar.ps1`.

### 2. Panel web (`web/`)

```
cd web
npm install
npm run dev
```

Se abre en `http://localhost:5173`. Si el servidor está en otra dirección, copia `.env.example` a `.env` y cambia `VITE_PB_URL`.

### 3. App móvil (`mobile/`)

Ver `mobile/README.md`. Resumen: arrancar el servidor con `--http=0.0.0.0:8090`, y dentro de `mobile/` ejecutar
`flutter pub get` y `flutter run`. En la pantalla de entrada se escribe el código de productor y la dirección del servidor
(`http://IP-DE-LA-COMPUTADORA:8090`). El proyecto Android ya está incluido en el repositorio.

**APK release:** `flutter build apk --release` (queda en `mobile/build/app/outputs/flutter-apk/app-release.apk`).

## Datos de prueba

4 productos (vida útil de 3, 5, 10 y 30 días), 6 productores (`PRD-0001` a `PRD-0006`; `PRD-0006` no tiene lotes),
3 puntos de venta y 12 lotes que cubren las seis etapas y las tres calidades, con un lote aceptado ya vencido, dos lotes
aceptados del mismo producto con vencimientos distintos (para probar primero-vence-primero-sale), despachos parciales a más de
un punto de venta y pagos que dejan a un productor en saldo cero y a otros con saldo pendiente. Las fechas se calculan a partir
del día en que se cargan; para refrescarlas, detener el servidor, borrar `backend/pb_data/` y volver a arrancarlo.

## Estructura de carpetas

```
agroacopio/
├── backend/      pb_migrations/ (colecciones y semilla), pb_hooks/ (reglas y consultas), pb_data/ (datos), tests/
├── web/          src/ (pages, components, hooks, lib, context)
└── mobile/       lib/ (core, data, providers, screens, widgets)
```

## Garantías del servidor

Se aplican en el servidor, así que valen también para quien se salte las dos interfaces y hable directamente con la API:
orden de etapas del lote, historial escrito solo por el servidor, existencias y pagos que no se pueden pasar (ni con peticiones
simultáneas), primero vence primero sale, valores congelados, códigos generados por el servidor y registros que no se borran.
El detalle está en `backend/README.md`.

## Limitación de seguridad

No hay autenticación: no existen usuarios, contraseñas ni roles. Por eso el servidor no puede distinguir si una petición
viene del panel o de la app. Quien conozca la dirección del servidor y el código de otro productor puede ver sus datos, y una
petición hecha a mano puede avanzar un lote como si fuera el personal. El código de productor es una comodidad y una barrera
mínima, no una medida de seguridad fuerte. Para cerrarla haría falta autenticación (usuarios del personal y de los productores),
roles con reglas de acceso por colección y HTTPS; con eso, las operaciones del personal (recibir, aceptar, despachar, pagar)
quedarían reservadas al rol del centro y cada productor solo podría leer y modificar lo suyo.
