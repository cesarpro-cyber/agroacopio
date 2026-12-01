# AgroAcopio · app de los productores (Flutter)

App Android para los productores. Habla únicamente con el servidor PocketBase, a través del SDK oficial de Dart.
Estado con **Riverpod**, arquitectura **MVVM** y tema oscuro.

**Versiones:** Flutter 3.50.0 · `flutter_riverpod` 2.6 · `pocketbase` (SDK Dart) 0.23 · PocketBase 0.40.6.
**Application id:** `com.agroacopio.agroacopio`

## Cómo ejecutarla

El repositorio ya incluye la carpeta `android/` (con el permiso de internet y el tráfico HTTP configurados).

1. El servidor del centro debe aceptar conexiones de la red local. Desde `backend/`:

   ```
   .\pocketbase.exe serve --http=0.0.0.0:8090
   ```

   Windows pedirá permiso en el firewall: acepta para redes privadas. La IP de la computadora se ve con `ipconfig`
   (dirección IPv4, por ejemplo `192.168.1.10`).
2. Dentro de `mobile/`, con un teléfono o emulador conectado:

   ```
   flutter pub get
   flutter run
   ```
3. En la pantalla de entrada escribe el código de productor (por ejemplo `PRD-0001`). Toca «Cambiar la dirección del
   servidor» y escribe `http://IP-DE-LA-COMPUTADORA:8090` (en el emulador de Android es `http://10.0.2.2:8090`). El
   teléfono debe estar en la misma red wifi. La app guarda el código y la dirección: no los vuelve a pedir.

### Cómo se creó el proyecto Android (solo la primera vez)

```
flutter create --org com.agroacopio --project-name agroacopio --platforms=android mobile
```

Después se copió el código de este repositorio sobre esa carpeta y se ejecutó `.\tools\preparar_android.ps1`, que añade
el permiso de internet y el tráfico HTTP al `AndroidManifest.xml` (el servidor local no usa HTTPS) y pone el nombre
«AgroAcopio».

## APK de producción

```
flutter build apk --release
```

Queda en `build/app/outputs/flutter-apk/app-release.apk`.

## Estructura (MVVM)

```
lib/
├── main.dart, app.dart        arranque y raíz (entrada o app, según haya sesión guardada)
├── core/                      tema oscuro, formato de dinero y fechas, etapas, errores
├── data/                      Model: modelos, repositorio (único que habla con PocketBase) y caché en el teléfono
├── providers/app_providers.dart   ViewModel (Riverpod): sesión, conexión, datos en tiempo real y acciones
├── screens/                   View: entrada, inicio, mis lotes, mi cuenta, precios, detalle y anunciar
└── widgets/                   piezas visuales compartidas
```

## Cómo funciona sin conexión y en tiempo real

- Cada descarga se guarda en el teléfono (`shared_preferences`). Al abrir la app se muestra enseguida lo último
  que se guardó y se actualiza desde el servidor.
- Sin conexión aparece un aviso con la fecha de los datos que se están viendo («pueden estar desactualizados»),
  y se deshabilitan las acciones que necesitan el servidor (anunciar y cancelar).
- La app se suscribe a `lotes`, `eventos`, `pagos` y `productos`. Si el centro cambia la etapa de un lote, la
  pantalla se actualiza sola. Al recuperar la conexión vuelve a abrir el tiempo real.
