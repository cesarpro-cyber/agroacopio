import 'package:flutter/material.dart';

/// Paleta del tema oscuro: verdes muy oscuros de fondo y un verde menta como color de acción.
class Paleta {
  static const fondo = Color(0xFF0E1511);
  static const superficie = Color(0xFF131C17);
  static const tarjeta = Color(0xFF1A2620);
  static const tarjetaAlta = Color(0xFF243229);
  static const borde = Color(0xFF2B3B31);
  static const texto = Color(0xFFE8F1EB);
  static const textoSuave = Color(0xFF9DB0A5);
  static const primario = Color(0xFF5FD38D);
  static const primarioSuave = Color(0x335FD38D);
  static const sobrePrimario = Color(0xFF06210F);
  static const aviso = Color(0xFFF2B84B);
  static const avisoSuave = Color(0x33F2B84B);
  static const peligro = Color(0xFFFF7B7B);
  static const peligroSuave = Color(0x33FF7B7B);
}

ThemeData construirTema() {
  final esquema = ColorScheme.dark(
    primary: Paleta.primario,
    onPrimary: Paleta.sobrePrimario,
    secondary: Paleta.aviso,
    onSecondary: Paleta.sobrePrimario,
    error: Paleta.peligro,
    onError: Paleta.sobrePrimario,
    surface: Paleta.superficie,
    onSurface: Paleta.texto,
    outline: Paleta.borde,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: Paleta.fondo,
  );
}
