import 'dart:async';
import 'dart:io';

import 'package:pocketbase/pocketbase.dart';

/// El error es de red: no hay conexión con el servidor.
bool esErrorDeRed(Object e) {
  if (e is ClientException) return e.statusCode == 0;
  return e is SocketException || e is TimeoutException;
}

/// Texto claro para mostrar al productor. Los mensajes de las reglas del servidor
/// ya vienen en español.
String mensajeError(Object e) {
  if (e is ClientException) {
    if (e.statusCode == 0) {
      return 'No se pudo conectar con el servidor. Revisa tu conexión y la dirección del servidor.';
    }
    final r = e.response;
    final data = r['data'];
    if (data is Map && data.isNotEmpty) {
      final partes = data.entries.map((en) {
        final v = en.value;
        return '${en.key}: ${v is Map ? v['message'] : v}';
      });
      return partes.join(' · ');
    }
    final msg = r['message'];
    if (msg is String && msg.isNotEmpty) return msg;
  }
  if (e is FormatException) return e.message;
  if (e is SocketException || e is TimeoutException) {
    return 'No se pudo conectar con el servidor.';
  }
  return 'Ocurrió un error inesperado.';
}
