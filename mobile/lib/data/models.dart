import 'dart:typed_data';

import 'package:pocketbase/pocketbase.dart';

double _d(dynamic v) => v is num ? v.toDouble() : (double.tryParse('${v ?? ''}') ?? 0.0);
String _s(dynamic v) => v == null ? '' : v.toString();

class Producto {
  const Producto({
    required this.id,
    required this.nombre,
    required this.precioKg,
    required this.vidaUtilDias,
  });

  final String id;
  final String nombre;
  final double precioKg;
  final int vidaUtilDias;

  factory Producto.fromRecord(RecordModel r) => Producto(
        id: r.id,
        nombre: _s(r.data['nombre']),
        precioKg: _d(r.data['precio_kg']),
        vidaUtilDias: _d(r.data['vida_util_dias']).round(),
      );

  factory Producto.fromJson(Map<String, dynamic> j) => Producto(
        id: _s(j['id']),
        nombre: _s(j['nombre']),
        precioKg: _d(j['precioKg']),
        vidaUtilDias: _d(j['vidaUtilDias']).round(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'precioKg': precioKg,
        'vidaUtilDias': vidaUtilDias,
      };
}

class Lote {
  const Lote({
    required this.id,
    required this.coleccion,
    required this.codigo,
    required this.productoId,
    required this.cantidadEstimada,
    required this.fechaPrevista,
    required this.estado,
    required this.pesoBruto,
    required this.pesoRecipiente,
    required this.fechaRecepcion,
    required this.calidad,
    required this.precioKg,
    required this.motivoRechazo,
    required this.creado,
    required this.fotos,
  });

  final String id;
  final String coleccion;
  final String codigo;
  final String productoId;
  final double cantidadEstimada;
  final String fechaPrevista;
  final String estado;
  final double pesoBruto;
  final double pesoRecipiente;
  final String fechaRecepcion;
  final String calidad;
  final double precioKg;
  final String motivoRechazo;
  final String creado;
  final List<String> fotos;

  /// peso neto = peso bruto - peso del recipiente (no se guarda: se calcula)
  double get neto {
    final n = pesoBruto - pesoRecipiente;
    return n > 0 ? n : 0;
  }

  bool get pesado => fechaRecepcion.isNotEmpty;

  /// valor = peso neto x precio por kilo x factor de calidad (solo lotes aceptados)
  double? valor(Map<String, double> factores) {
    if (estado != 'aceptado') return null;
    final f = factores[calidad] ?? 0;
    return (neto * precioKg * f * 100).round() / 100;
  }

  factory Lote.fromRecord(RecordModel r) {
    final fotos = r.data['fotos'];
    return Lote(
      id: r.id,
      coleccion: r.collectionId,
      codigo: _s(r.data['codigo']),
      productoId: _s(r.data['producto']),
      cantidadEstimada: _d(r.data['cantidad_estimada']),
      fechaPrevista: _s(r.data['fecha_prevista']),
      estado: _s(r.data['estado']),
      pesoBruto: _d(r.data['peso_bruto']),
      pesoRecipiente: _d(r.data['peso_recipiente']),
      fechaRecepcion: _s(r.data['fecha_recepcion']),
      calidad: _s(r.data['calidad']),
      precioKg: _d(r.data['precio_kg']),
      motivoRechazo: _s(r.data['motivo_rechazo']),
      creado: _s(r.data['created']),
      fotos: fotos is List ? fotos.map((e) => e.toString()).toList() : <String>[],
    );
  }

  factory Lote.fromJson(Map<String, dynamic> j) => Lote(
        id: _s(j['id']),
        coleccion: _s(j['coleccion']),
        codigo: _s(j['codigo']),
        productoId: _s(j['productoId']),
        cantidadEstimada: _d(j['cantidadEstimada']),
        fechaPrevista: _s(j['fechaPrevista']),
        estado: _s(j['estado']),
        pesoBruto: _d(j['pesoBruto']),
        pesoRecipiente: _d(j['pesoRecipiente']),
        fechaRecepcion: _s(j['fechaRecepcion']),
        calidad: _s(j['calidad']),
        precioKg: _d(j['precioKg']),
        motivoRechazo: _s(j['motivoRechazo']),
        creado: _s(j['creado']),
        fotos: (j['fotos'] as List? ?? const []).map((e) => e.toString()).toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'coleccion': coleccion,
        'codigo': codigo,
        'productoId': productoId,
        'cantidadEstimada': cantidadEstimada,
        'fechaPrevista': fechaPrevista,
        'estado': estado,
        'pesoBruto': pesoBruto,
        'pesoRecipiente': pesoRecipiente,
        'fechaRecepcion': fechaRecepcion,
        'calidad': calidad,
        'precioKg': precioKg,
        'motivoRechazo': motivoRechazo,
        'creado': creado,
        'fotos': fotos,
      };
}

/// Un cambio de etapa. Lo escribe el servidor; la app solo lo muestra.
class Evento {
  const Evento({
    required this.id,
    required this.loteId,
    required this.anterior,
    required this.nuevo,
    required this.nota,
    required this.fecha,
  });

  final String id;
  final String loteId;
  final String anterior;
  final String nuevo;
  final String nota;
  final String fecha;

  factory Evento.fromRecord(RecordModel r) => Evento(
        id: r.id,
        loteId: _s(r.data['lote']),
        anterior: _s(r.data['estado_anterior']),
        nuevo: _s(r.data['estado_nuevo']),
        nota: _s(r.data['nota']),
        fecha: _s(r.data['created']),
      );

  factory Evento.fromJson(Map<String, dynamic> j) => Evento(
        id: _s(j['id']),
        loteId: _s(j['loteId']),
        anterior: _s(j['anterior']),
        nuevo: _s(j['nuevo']),
        nota: _s(j['nota']),
        fecha: _s(j['fecha']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'loteId': loteId,
        'anterior': anterior,
        'nuevo': nuevo,
        'nota': nota,
        'fecha': fecha,
      };
}

class Pago {
  const Pago({required this.id, required this.monto, required this.fecha});

  final String id;
  final double monto;
  final String fecha;

  factory Pago.fromRecord(RecordModel r) => Pago(
        id: r.id,
        monto: _d(r.data['monto']),
        fecha: _s(r.data['created']),
      );

  factory Pago.fromJson(Map<String, dynamic> j) =>
      Pago(id: _s(j['id']), monto: _d(j['monto']), fecha: _s(j['fecha']));

  Map<String, dynamic> toJson() => {'id': id, 'monto': monto, 'fecha': fecha};
}

/// Cuenta del productor, calculada por el servidor.
class Cuenta {
  const Cuenta({required this.acreditado, required this.pagado, required this.saldo});

  final double acreditado;
  final double pagado;
  final double saldo;

  factory Cuenta.fromJson(Map<String, dynamic> j) => Cuenta(
        acreditado: _d(j['acreditado']),
        pagado: _d(j['pagado']),
        saldo: _d(j['saldo']),
      );

  Map<String, dynamic> toJson() => {'acreditado': acreditado, 'pagado': pagado, 'saldo': saldo};
}

/// Todo lo que la app muestra. Se guarda entero en el teléfono para poder abrirla sin conexión.
class Datos {
  const Datos({
    required this.productos,
    required this.lotes,
    required this.eventos,
    required this.pagos,
    required this.cuenta,
    required this.factores,
    required this.actualizado,
    required this.desdeCache,
  });

  final List<Producto> productos;
  final List<Lote> lotes;
  final List<Evento> eventos;
  final List<Pago> pagos;
  final Cuenta cuenta;
  final Map<String, double> factores;

  /// Cuándo se descargaron estos datos del servidor.
  final DateTime actualizado;

  /// true si vienen del teléfono (último dato conocido) y no del servidor.
  final bool desdeCache;

  factory Datos.fromJson(Map<String, dynamic> j, {required bool desdeCache}) {
    List<T> lista<T>(String clave, T Function(Map<String, dynamic>) f) =>
        (j[clave] as List? ?? const []).map((e) => f(e as Map<String, dynamic>)).toList();

    final factores = <String, double>{};
    (j['factores'] as Map? ?? const {}).forEach((k, v) => factores[k.toString()] = _d(v));

    return Datos(
      productos: lista('productos', Producto.fromJson),
      lotes: lista('lotes', Lote.fromJson),
      eventos: lista('eventos', Evento.fromJson),
      pagos: lista('pagos', Pago.fromJson),
      cuenta: Cuenta.fromJson((j['cuenta'] as Map? ?? const {}).cast<String, dynamic>()),
      factores: factores,
      actualizado: DateTime.tryParse(_s(j['actualizado'])) ?? DateTime.now(),
      desdeCache: desdeCache,
    );
  }

  Map<String, dynamic> toJson() => {
        'productos': productos.map((e) => e.toJson()).toList(),
        'lotes': lotes.map((e) => e.toJson()).toList(),
        'eventos': eventos.map((e) => e.toJson()).toList(),
        'pagos': pagos.map((e) => e.toJson()).toList(),
        'cuenta': cuenta.toJson(),
        'factores': factores,
        'actualizado': actualizado.toIso8601String(),
      };
}

/// Una foto elegida para el anuncio de un lote.
class FotoElegida {
  const FotoElegida(this.nombre, this.bytes);

  final String nombre;
  final Uint8List bytes;
}
