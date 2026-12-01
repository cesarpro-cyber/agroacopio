import 'package:http/http.dart' as http;
import 'package:pocketbase/pocketbase.dart';

import 'models.dart';

/// Único lugar que habla con el servidor. Las pantallas y los providers no conocen PocketBase.
class AgroRepository {
  AgroRepository(this._pb);

  final PocketBase _pb;

  /// Descarga todo lo del productor en una sola pasada.
  Future<Datos> descargar(String productorId) async {
    final suyo = 'productor = "$productorId"';
    final r = await Future.wait<dynamic>([
      _pb.collection('productos').getFullList(sort: 'nombre'),
      _pb.collection('lotes').getFullList(filter: suyo, sort: '-created'),
      _pb.collection('eventos').getFullList(filter: 'lote.productor = "$productorId"', sort: 'created'),
      _pb.collection('pagos').getFullList(filter: suyo, sort: '-created'),
      _pb.send('/api/agro/productores/$productorId/cuenta'),
      _pb.send('/api/agro/factores'),
    ]);

    final factoresCrudos = (r[5] as Map<String, dynamic>)['factores'] as Map? ?? const {};
    final factores = <String, double>{};
    factoresCrudos.forEach((k, v) => factores[k.toString()] = (v as num).toDouble());

    return Datos(
      productos: (r[0] as List<RecordModel>).map(Producto.fromRecord).toList(),
      lotes: (r[1] as List<RecordModel>).map(Lote.fromRecord).toList(),
      eventos: (r[2] as List<RecordModel>).map(Evento.fromRecord).toList(),
      pagos: (r[3] as List<RecordModel>).map(Pago.fromRecord).toList(),
      cuenta: Cuenta.fromJson(r[4] as Map<String, dynamic>),
      factores: factores,
      actualizado: DateTime.now(),
      desdeCache: false,
    );
  }

  /// Anuncia una entrega. El servidor genera el código del lote y lo devuelve.
  Future<Lote> anunciar({
    required String productorId,
    required String productoId,
    required double kilos,
    required String fecha,
    required List<FotoElegida> fotos,
  }) async {
    final r = await _pb.collection('lotes').create(
      body: {
        'productor': productorId,
        'producto': productoId,
        'cantidad_estimada': kilos,
        'fecha_prevista': fecha,
      },
      files: [
        for (final f in fotos) http.MultipartFile.fromBytes('fotos', f.bytes, filename: f.nombre),
      ],
    );
    return Lote.fromRecord(r);
  }

  /// Cancela un anuncio. El servidor solo lo permite mientras el lote siga anunciado.
  Future<void> cancelar(String loteId) async {
    await _pb.collection('lotes').update(loteId, body: {'estado': 'cancelado'});
  }
}
