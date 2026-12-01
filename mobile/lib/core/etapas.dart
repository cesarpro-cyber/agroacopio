import 'package:flutter/material.dart';

/// Cómo se ve y qué significa cada etapa de un lote, explicado para el productor.
class EtapaInfo {
  const EtapaInfo(this.clave, this.etiqueta, this.ayuda, this.icono, this.color, this.fondo, this.paso);

  final String clave;
  final String etiqueta;
  final String ayuda;
  final IconData icono;
  final Color color;
  final Color fondo;

  /// Posición en el camino normal (0 a 3). Rechazado y cancelado son salidas: -1.
  final int paso;
}

const List<String> etapasOrden = [
  'anunciado',
  'recibido',
  'en_control',
  'aceptado',
  'rechazado',
  'cancelado',
];

const Map<String, EtapaInfo> _etapas = {
  'anunciado': EtapaInfo('anunciado', 'Anunciado', 'Esperando que lleves tu cosecha al centro',
      Icons.campaign_rounded, Color(0xFF7FB2FF), Color(0x337FB2FF), 0),
  'recibido': EtapaInfo('recibido', 'Recibido', 'El centro ya recibió y pesó tu cosecha',
      Icons.inventory_2_rounded, Color(0xFF5CD6E0), Color(0x335CD6E0), 1),
  'en_control': EtapaInfo('en_control', 'En control', 'Están revisando la calidad',
      Icons.fact_check_rounded, Color(0xFFF2B84B), Color(0x33F2B84B), 2),
  'aceptado': EtapaInfo('aceptado', 'Aceptado', 'Aceptado: se paga según su calidad',
      Icons.check_circle_rounded, Color(0xFF5FD38D), Color(0x335FD38D), 3),
  'rechazado': EtapaInfo('rechazado', 'Rechazado', 'No pasó el control, por eso no se paga',
      Icons.cancel_rounded, Color(0xFFFF7B7B), Color(0x33FF7B7B), -1),
  'cancelado': EtapaInfo('cancelado', 'Cancelado', 'Cancelaste este anuncio',
      Icons.block_rounded, Color(0xFF9AA5A0), Color(0x339AA5A0), -1),
};

EtapaInfo etapa(String clave) => _etapas[clave] ?? _etapas['anunciado']!;

/// Una carita para reconocer el producto de un vistazo.
String emojiProducto(String nombre) {
  final n = nombre.toLowerCase();
  if (n.contains('tomate')) return '🍅';
  if (n.contains('mango')) return '🥭';
  if (n.contains('plátano') || n.contains('platano') || n.contains('banano')) return '🍌';
  if (n.contains('calabaza')) return '🎃';
  if (n.contains('yuca') || n.contains('papa') || n.contains('boniato')) return '🥔';
  if (n.contains('maíz') || n.contains('maiz')) return '🌽';
  if (n.contains('piña') || n.contains('pina')) return '🍍';
  if (n.contains('guayaba') || n.contains('aguacate')) return '🥑';
  if (n.contains('cebolla')) return '🧅';
  if (n.contains('ajo')) return '🧄';
  if (n.contains('pimiento') || n.contains('ají') || n.contains('aji')) return '🫑';
  return '🌱';
}

const List<Color> coloresAvatar = [
  Color(0xFF2A3B31),
  Color(0xFF33323F),
  Color(0xFF3A3328),
  Color(0xFF2B3A3E),
];

Color colorAvatar(String nombre) {
  var suma = 0;
  for (final c in nombre.codeUnits) {
    suma += c;
  }
  return coloresAvatar[suma % coloresAvatar.length];
}
