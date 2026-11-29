# AgroAcopio · backend (PocketBase 0.40.6)

Servidor central. Guarda los datos y hace cumplir las reglas del centro: **las garantías viven aquí**,
no en la web ni en la app, así que valen también para quien hable directamente con la API.

## Estructura

```
backend/
├── pb_migrations/
│   ├── 1760000000_agroacopio.js   colecciones, campos, índices y reglas de acceso
│   └── 1760000001_semilla.js      datos de prueba (fechas relativas a hoy); se aplica una sola vez
├── pb_hooks/
│   ├── lib.js              fórmulas y utilidades compartidas (neto, valor, vencimiento, saldo...)
│   ├── reglas.pb.js        las garantías del servidor (hooks de PocketBase)
│   └── rutas.pb.js         consultas calculadas: cuenta, inventario, resumen, factores
├── pb_data/                base de datos con los datos de prueba (se incluye en el repositorio)
└── tests/probar.ps1        pruebas de las garantías contra la API
```

## Levantar el servidor

1. Descarga PocketBase **0.40.6** para tu sistema y deja el ejecutable dentro de `backend/`
   (`pocketbase.exe` en Windows). No se sube al repositorio.
2. Desde `backend/`:

   ```
   .\pocketbase.exe serve
   ```

   Queda en `http://127.0.0.1:8090`. Si `pb_data/` ya trae datos (como en este repositorio), arranca con ellos.
   Si `pb_data/` no existe, el servidor aplica las migraciones: crea las colecciones y carga los datos de prueba
   (verás `[semilla] Datos de prueba cargados.` en la consola).
3. Panel de administración de PocketBase (solo para inspeccionar datos): `http://127.0.0.1:8090/_/`.
   Las apps no lo necesitan. Para crear un superusuario: `.\pocketbase.exe superuser create correo clave`.
4. Para volver a empezar con datos nuevos (y fechas relativas a hoy): detén el servidor, borra `pb_data/` y vuelve a
   ejecutar `serve`. Los datos de prueba se calculan a partir de la fecha en que se cargan.

> Antes de hacer commit de `pb_data/`, **detén el servidor con Ctrl+C**, para que SQLite vuelque
> todo al archivo principal.

## Reglas del servidor (garantías)

| # | Garantía | Dónde |
|---|----------|-------|
| 1 | El lote solo avanza como indica la tabla; los estados finales no cambian | `reglas.pb.js` (lotes, `TRANSICIONES` en `lib.js`) |
| 2 | Cada cambio de etapa genera un evento escrito por el servidor; la API no permite crear, editar ni borrar eventos | hook de lotes + reglas `null` de la colección `eventos` |
| 3 | Un despacho nunca supera la existencia del lote, ni con peticiones simultáneas | hook de despachos (corre dentro de la transacción de guardado) |
| 4 | Primero vence, primero sale; no se despacha un lote vencido | hook de despachos |
| 5 | Un pago nunca supera el saldo; no se editan ni se borran | hook de pagos |
| 6 | Peso bruto y recipiente se fijan al recibir; calidad y precio al aceptar | hook de lotes |
| 7 | Los códigos del productor y del lote los genera el servidor y no se pueden fijar ni cambiar | hooks de productores y lotes |
| 8 | Lo que ven las apps coincide con lo guardado | los cálculos se hacen en el servidor (`/api/agro/...`) |

Decisiones tomadas donde el enunciado deja un punto abierto:

- **Vencimiento por día**: un lote vence el día `recepción + vida útil` y se considera vencido a partir del día siguiente.
- **Lotes vencidos y primero-vence-primero-sale**: un lote vencido no se puede despachar, así que no bloquea el despacho de los demás lotes del producto (si lo bloqueara, el producto quedaría paralizado).
- **Un lote recibido sin aviso previo** se registra primero como anunciado y se recibe enseguida (un lote siempre nace anunciado).
- **Dinero**: todo se calcula en centavos y se redondea por lote; un pago admite como máximo dos decimales.

## Consultas calculadas (solo lectura)

| Ruta | Devuelve |
|------|----------|
| `GET /api/agro/productores/{id}/cuenta` | acreditado, pagado, saldo y detalle por lote aceptado |
| `GET /api/agro/inventario` | por producto: kilos y lotes con existencias, el que vence primero arriba |
| `GET /api/agro/resumen` | lotes por etapa, kilos por producto, lotes por vencer y deuda total |
| `GET /api/agro/factores` | factor de cada calidad (A 100 %, B 70 %, C 40 %) y días de "por vencer" |

El resto de los datos se lee con las colecciones normales (`/api/collections/...` o `pb.collection(...)`).
