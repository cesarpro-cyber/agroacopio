import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Guarda en el teléfono el último dato conocido, para abrir la app sin conexión.
class CacheStore {
  CacheStore(this._prefs);

  final SharedPreferences _prefs;

  String _clave(String productorId) => 'cache_$productorId';

  Future<void> guardar(String productorId, Datos datos) async {
    await _prefs.setString(_clave(productorId), jsonEncode(datos.toJson()));
  }

  Datos? leer(String productorId) {
    final crudo = _prefs.getString(_clave(productorId));
    if (crudo == null) return null;
    try {
      return Datos.fromJson(jsonDecode(crudo) as Map<String, dynamic>, desdeCache: true);
    } catch (_) {
      return null;
    }
  }

  Future<void> borrar(String productorId) async {
    await _prefs.remove(_clave(productorId));
  }
}
