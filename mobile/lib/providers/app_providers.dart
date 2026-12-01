import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/errores.dart';
import '../data/agro_repository.dart';
import '../data/cache_store.dart';
import '../data/models.dart';
import '../data/sesion.dart';

// ============================================================ infraestructura

/// Se crea en main() y se entrega aquí con un override.
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

final cacheProvider = Provider<CacheStore>((ref) => CacheStore(ref.watch(prefsProvider)));

const urlEmulador = 'http://10.0.2.2:8090';

/// Última dirección de servidor usada (para rellenar la pantalla de entrada).
final urlGuardadaProvider = Provider<String>(
  (ref) => ref.watch(prefsProvider).getString('url') ?? urlEmulador,
);

// ================================================================== sesión

/// Quién entró (su código de productor) y a qué servidor se conecta. Se guarda en el teléfono.
class SesionNotifier extends Notifier<Sesion?> {
  @override
  Sesion? build() {
    final crudo = ref.read(prefsProvider).getString('sesion');
    if (crudo == null) return null;
    try {
      return Sesion.fromJson(jsonDecode(crudo) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Comprueba el código contra el servidor y, si existe, guarda la sesión.
  Future<void> entrar(String codigoCrudo, String urlCruda) async {
    final codigo = codigoCrudo.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9-]{3,20}$').hasMatch(codigo)) {
      throw const FormatException('Escribe tu código de productor, por ejemplo PRD-0001.');
    }
    final url = normalizarUrl(urlCruda);
    final pb = PocketBase(url);

    final RecordModel r;
    try {
      r = await pb.collection('productores').getFirstListItem('codigo = "$codigo"');
    } on ClientException catch (e) {
      if (e.statusCode == 404) {
        throw const FormatException('No existe ningún productor con ese código. Pídelo en el centro de acopio.');
      }
      rethrow;
    }

    final sesion = Sesion(
      url: url,
      productorId: r.id,
      codigo: (r.data['codigo'] ?? codigo).toString(),
      nombre: (r.data['nombre'] ?? '').toString(),
    );
    final prefs = ref.read(prefsProvider);
    await prefs.setString('sesion', jsonEncode(sesion.toJson()));
    await prefs.setString('url', url);
    state = sesion;
  }

  Future<void> cambiarServidor(String urlCruda) async {
    final actual = state;
    if (actual == null) return;
    final nueva = actual.conUrl(normalizarUrl(urlCruda));
    final prefs = ref.read(prefsProvider);
    await prefs.setString('sesion', jsonEncode(nueva.toJson()));
    await prefs.setString('url', nueva.url);
    state = nueva;
  }

  Future<void> salir() async {
    final actual = state;
    if (actual != null) await ref.read(cacheProvider).borrar(actual.productorId);
    await ref.read(prefsProvider).remove('sesion');
    state = null;
  }
}

final sesionProvider = NotifierProvider<SesionNotifier, Sesion?>(SesionNotifier.new);

// ================================================================ servidor

/// Cliente del SDK oficial de PocketBase. Se vuelve a crear si cambia el servidor.
final pbProvider = Provider<PocketBase>((ref) {
  final sesion = ref.watch(sesionProvider);
  final pb = PocketBase(sesion?.url ?? urlEmulador);
  ref.onDispose(() {
    pb.realtime.unsubscribe().catchError((_) {});
  });
  return pb;
});

final repoProvider = Provider<AgroRepository>((ref) => AgroRepository(ref.watch(pbProvider)));

// ============================================================== conexión

/// true = hay conexión con el servidor. Se comprueba cada pocos segundos y cuando falla una petición.
class ConexionNotifier extends Notifier<bool> {
  Timer? _timer;
  bool _comprobando = false;

  @override
  bool build() {
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => comprobar());
    ref.onDispose(() => _timer?.cancel());
    return true;
  }

  void marcar(bool enLinea) {
    if (state == enLinea) return;
    state = enLinea;
    // Al recuperar la conexión se vuelve a abrir el tiempo real y a pedir los datos.
    if (enLinea && ref.read(sesionProvider) != null) ref.invalidate(datosProvider);
  }

  Future<void> comprobar() async {
    if (_comprobando) return;
    _comprobando = true;
    try {
      await ref.read(pbProvider).health.check().timeout(const Duration(seconds: 4));
      marcar(true);
    } catch (_) {
      marcar(false);
    } finally {
      _comprobando = false;
    }
  }
}

final conexionProvider = NotifierProvider<ConexionNotifier, bool>(ConexionNotifier.new);

// ================================================================== datos

/// ViewModel principal: los datos del productor. Muestra primero lo último que guardó el teléfono,
/// se actualiza desde el servidor y se mantiene al día con el tiempo real.
class DatosNotifier extends AsyncNotifier<Datos> {
  Timer? _pausa;
  bool _vivo = true;

  @override
  Future<Datos> build() async {
    _vivo = true;
    ref.onDispose(() {
      _vivo = false;
      _pausa?.cancel();
    });

    final sesion = ref.watch(sesionProvider);
    if (sesion == null) throw StateError('Sin sesión');
    final pb = ref.watch(pbProvider);
    _suscribir(pb);

    final guardado = ref.read(cacheProvider).leer(sesion.productorId);
    if (guardado != null) {
      Future.microtask(refrescar);
      return guardado;
    }
    return _descargar(sesion);
  }

  Future<Datos> _descargar(Sesion sesion) async {
    final datos = await ref.read(repoProvider).descargar(sesion.productorId);
    await ref.read(cacheProvider).guardar(sesion.productorId, datos);
    return datos;
  }

  /// Vuelve a pedir los datos al servidor. Si no hay conexión, se queda con los últimos que tiene.
  Future<void> refrescar() async {
    final sesion = ref.read(sesionProvider);
    if (sesion == null) return;
    try {
      final datos = await _descargar(sesion);
      if (!_vivo) return;
      state = AsyncData(datos);
      ref.read(conexionProvider.notifier).marcar(true);
    } catch (e, st) {
      if (!_vivo) return;
      if (esErrorDeRed(e)) ref.read(conexionProvider.notifier).marcar(false);
      if (!state.hasValue) state = AsyncError(e, st);
    }
  }

  // Tiempo real: cuando el centro cambia algo (por ejemplo la etapa de un lote), el servidor avisa
  // y la pantalla se actualiza sin que el productor haga nada.
  void _suscribir(PocketBase pb) {
    final bajas = <Future<UnsubscribeFunc>>[];
    for (final coleccion in const ['lotes', 'eventos', 'pagos', 'productos']) {
      bajas.add(
        pb.collection(coleccion).subscribe('*', (_) => _programar()).catchError((Object _) => () async {}),
      );
    }
    ref.onDispose(() {
      for (final baja in bajas) {
        baja.then((cancelar) => cancelar()).catchError((_) {});
      }
    });
  }

  void _programar() {
    _pausa?.cancel();
    _pausa = Timer(const Duration(milliseconds: 400), refrescar);
  }
}

final datosProvider = AsyncNotifierProvider<DatosNotifier, Datos>(DatosNotifier.new);

// ======================================================= datos derivados

final datosActualesProvider = Provider<Datos?>((ref) => ref.watch(datosProvider).valueOrNull);

final productosPorIdProvider = Provider<Map<String, Producto>>((ref) {
  final datos = ref.watch(datosActualesProvider);
  if (datos == null) return const {};
  return {for (final p in datos.productos) p.id: p};
});

/// Etapa elegida en el filtro de "Mis lotes" (null = todas).
class FiltroEtapa extends Notifier<String?> {
  @override
  String? build() => null;

  void elegir(String? etapa) => state = etapa;
}

final filtroEtapaProvider = NotifierProvider<FiltroEtapa, String?>(FiltroEtapa.new);

final lotesFiltradosProvider = Provider<List<Lote>>((ref) {
  final datos = ref.watch(datosActualesProvider);
  final filtro = ref.watch(filtroEtapaProvider);
  if (datos == null) return const [];
  return datos.lotes.where((l) => filtro == null || l.estado == filtro).toList();
});

final loteProvider = Provider.family<Lote?, String>((ref, id) {
  final datos = ref.watch(datosActualesProvider);
  if (datos == null) return null;
  for (final l in datos.lotes) {
    if (l.id == id) return l;
  }
  return null;
});

/// Línea de tiempo de un lote, de la más antigua a la más reciente.
final eventosDeLoteProvider = Provider.family<List<Evento>, String>((ref, id) {
  final datos = ref.watch(datosActualesProvider);
  if (datos == null) return const [];
  final lista = datos.eventos.where((e) => e.loteId == id).toList();
  lista.sort((a, b) => a.fecha.compareTo(b.fecha));
  return lista;
});

// ================================================= pestaña y acciones

class TabActual extends Notifier<int> {
  @override
  int build() => 0;

  void ir(int indice) => state = indice;
}

final tabActualProvider = NotifierProvider<TabActual, int>(TabActual.new);

/// Lo que el productor puede hacer en el servidor. Las reglas las valida el servidor.
class Acciones {
  Acciones(this._ref);

  final Ref _ref;

  /// Devuelve el código del lote que generó el servidor.
  Future<String> anunciar({
    required String productoId,
    required double kilos,
    required String fecha,
    required List<FotoElegida> fotos,
  }) async {
    final sesion = _ref.read(sesionProvider);
    if (sesion == null) throw StateError('Sin sesión');
    final lote = await _ref.read(repoProvider).anunciar(
          productorId: sesion.productorId,
          productoId: productoId,
          kilos: kilos,
          fecha: fecha,
          fotos: fotos,
        );
    await _ref.read(datosProvider.notifier).refrescar();
    return lote.codigo;
  }

  Future<void> cancelar(String loteId) async {
    await _ref.read(repoProvider).cancelar(loteId);
    await _ref.read(datosProvider.notifier).refrescar();
  }
}

final accionesProvider = Provider<Acciones>((ref) => Acciones(ref));
