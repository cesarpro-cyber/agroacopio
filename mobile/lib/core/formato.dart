String _p2(int n) => n.toString().padLeft(2, '0');

String _agrupar(String entero) =>
    entero.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

/// 1234.5 -> $1,234.50
String dinero(num v) {
  final negativo = v < 0;
  final partes = v.abs().toStringAsFixed(2).split('.');
  return '${negativo ? '-' : ''}\$${_agrupar(partes[0])}.${partes[1]}';
}

/// 250 -> 250 kg   |   12.5 -> 12.50 kg
String kilos(num v) {
  final redondo = v.toDouble() == v.roundToDouble();
  final texto = redondo ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  final partes = texto.split('.');
  final decimales = partes.length > 1 ? '.${partes[1]}' : '';
  return '${_agrupar(partes[0])}$decimales kg';
}

/// "2026-11-28 15:20:10.123Z" (formato de PocketBase) -> fecha local
DateTime? aFecha(String s) {
  if (s.isEmpty) return null;
  final d = DateTime.tryParse(s.replaceFirst(' ', 'T'));
  return d?.toLocal();
}

String fechaHoraDe(DateTime d) =>
    '${_p2(d.day)}/${_p2(d.month)}/${d.year} ${_p2(d.hour)}:${_p2(d.minute)}';

String fechaHora(String s) {
  final d = aFecha(s);
  return d == null ? '—' : fechaHoraDe(d);
}

String fechaCorta(String s) {
  final d = aFecha(s);
  return d == null ? '—' : '${_p2(d.day)}/${_p2(d.month)}/${d.year}';
}

/// Fecha de calendario (fecha prevista): se lee tal cual, sin convertir zonas horarias.
String fechaDia(String s) {
  if (s.length < 10) return '—';
  final p = s.substring(0, 10).split('-');
  if (p.length != 3) return '—';
  return '${p[2]}/${p[1]}/${p[0]}';
}

String fechaApi(DateTime d) => '${d.year}-${_p2(d.month)}-${_p2(d.day)}';

const _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
const _meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

String diaSemana(DateTime d) => _dias[d.weekday - 1];
String mesCorto(DateTime d) => _meses[d.month - 1];
