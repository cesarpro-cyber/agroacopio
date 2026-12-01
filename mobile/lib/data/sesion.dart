/// El productor que entró a la app y el servidor al que se conecta.
class Sesion {
  const Sesion({
    required this.url,
    required this.productorId,
    required this.codigo,
    required this.nombre,
  });

  final String url;
  final String productorId;
  final String codigo;
  final String nombre;

  Sesion conUrl(String nueva) =>
      Sesion(url: nueva, productorId: productorId, codigo: codigo, nombre: nombre);

  factory Sesion.fromJson(Map<String, dynamic> j) => Sesion(
        url: j['url'] as String,
        productorId: j['productorId'] as String,
        codigo: j['codigo'] as String,
        nombre: j['nombre'] as String,
      );

  Map<String, dynamic> toJson() => {
        'url': url,
        'productorId': productorId,
        'codigo': codigo,
        'nombre': nombre,
      };
}

/// "192.168.1.10:8090" -> "http://192.168.1.10:8090"
String normalizarUrl(String texto) {
  var u = texto.trim();
  if (u.isEmpty) throw const FormatException('Escribe la dirección del servidor.');
  if (!u.startsWith('http://') && !u.startsWith('https://')) u = 'http://$u';
  while (u.endsWith('/')) {
    u = u.substring(0, u.length - 1);
  }
  return u;
}
