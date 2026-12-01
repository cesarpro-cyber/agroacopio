import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errores.dart';
import '../core/etapas.dart';
import '../core/formato.dart';
import '../core/tema.dart';
import '../data/models.dart';
import '../providers/app_providers.dart';
import '../widgets/comunes.dart';

void abrirLote(BuildContext context, String id) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LoteDetalleScreen(loteId: id)));
}

/// Detalle de un lote: en qué etapa va, su línea de tiempo y, una vez pesado y clasificado,
/// el peso neto, la calidad, el precio por kilo y el valor.
class LoteDetalleScreen extends ConsumerWidget {
  const LoteDetalleScreen({super.key, required this.loteId});

  final String loteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lote = ref.watch(loteProvider(loteId));
    final datos = ref.watch(datosActualesProvider);
    final productos = ref.watch(productosPorIdProvider);
    final eventos = ref.watch(eventosDeLoteProvider(loteId));
    final enLinea = ref.watch(conexionProvider);
    final sesion = ref.watch(sesionProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(lote?.codigo ?? 'Lote'),
        backgroundColor: Paleta.fondo,
        scrolledUnderElevation: 0,
      ),
      body: (lote == null || datos == null)
          ? const Center(child: EstadoVacio(icono: Icons.search_off_rounded, titulo: 'No se encontró el lote', mensaje: 'Puede que ya no esté disponible.'))
          : _contenido(context, ref, lote, datos, productos[lote.productoId], eventos, enLinea, sesion?.url ?? ''),
    );
  }

  Widget _contenido(
    BuildContext context,
    WidgetRef ref,
    Lote lote,
    Datos datos,
    Producto? producto,
    List<Evento> eventos,
    bool enLinea,
    String urlServidor,
  ) {
    final e = etapa(lote.estado);
    final nombre = producto?.nombre ?? 'Producto';
    final valor = lote.valor(datos.factores);
    final factor = datos.factores[lote.calidad] ?? 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
        const AvisoSinConexion(),
        Panel(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AvatarProducto(nombre, tamano: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nombre, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(lote.codigo, style: const TextStyle(color: Paleta.textoSuave, fontSize: 15)),
                      ],
                    ),
                  ),
                  PillEtapa(lote.estado),
                ],
              ),
              const SizedBox(height: 18),
              EtapaProgreso(estado: lote.estado),
              const SizedBox(height: 12),
              Text(e.ayuda, style: const TextStyle(color: Paleta.textoSuave, height: 1.35)),
            ],
          ),
        ),
        if (lote.estado == 'rechazado') ...[
          const SizedBox(height: 12),
          Panel(
            color: Paleta.peligroSuave,
            borde: Paleta.peligro,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.info_rounded, color: Paleta.peligro, size: 20),
                    SizedBox(width: 8),
                    Text('Motivo del rechazo', style: TextStyle(color: Paleta.peligro, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  lote.motivoRechazo.isEmpty ? 'El centro no indicó un motivo.' : lote.motivoRechazo,
                  style: const TextStyle(height: 1.35),
                ),
              ],
            ),
          ),
        ],
        const TituloSeccion('Datos del lote'),
        Panel(
          child: Column(
            children: [
              FilaDato('Cantidad que anunciaste', kilos(lote.cantidadEstimada)),
              FilaDato('Fecha prevista de llegada', fechaDia(lote.fechaPrevista)),
              if (lote.pesado) ...[
                const Divider(color: Paleta.borde),
                FilaDato('Recibido el', fechaCorta(lote.fechaRecepcion)),
                FilaDato('Peso bruto', kilos(lote.pesoBruto)),
                FilaDato('Peso del recipiente', kilos(lote.pesoRecipiente)),
                FilaDato('Peso neto', kilos(lote.neto), destacado: true),
              ],
            ],
          ),
        ),
        if (valor != null) ...[
          const TituloSeccion('Cuánto vale tu lote'),
          Panel(
            color: Paleta.tarjetaAlta,
            child: Column(
              children: [
                FilaDato('Peso neto', kilos(lote.neto)),
                FilaDato('Precio por kilo', dinero(lote.precioKg)),
                FilaDato('Calidad ${lote.calidad}', 'paga el ${(factor * 100).round()} %'),
                const Divider(color: Paleta.borde),
                FilaDato('Valor del lote', dinero(valor), destacado: true),
              ],
            ),
          ),
        ],
        if (lote.fotos.isNotEmpty) ...[
          const TituloSeccion('Fotos'),
          SizedBox(
            height: 120,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final f in lote.fotos)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        '$urlServidor/api/files/${lote.coleccion}/${lote.id}/$f?thumb=300x300',
                        width: 120,
                        height: 120,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 120,
                          height: 120,
                          color: Paleta.tarjetaAlta,
                          child: const Icon(Icons.image_not_supported_rounded, color: Paleta.textoSuave),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const TituloSeccion('Historial'),
        Panel(
          child: eventos.isEmpty
              ? const Text('Aún no hay movimientos registrados.', style: TextStyle(color: Paleta.textoSuave))
              : Column(
                  children: [
                    for (var i = 0; i < eventos.length; i++)
                      _FilaTiempo(evento: eventos[i], ultimo: i == eventos.length - 1),
                  ],
                ),
        ),
        if (lote.estado == 'anunciado') ...[
          const SizedBox(height: 22),
          OutlinedButton.icon(
            style: botonGrandeBorde(Paleta.peligro),
            onPressed: enLinea ? () => _cancelar(context, ref, lote) : null,
            icon: const Icon(Icons.close_rounded),
            label: const Text('Cancelar este anuncio'),
          ),
          if (!enLinea)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Necesitas conexión para cancelar un anuncio.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Paleta.textoSuave, fontSize: 13),
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _cancelar(BuildContext context, WidgetRef ref, Lote lote) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Paleta.tarjeta,
        title: const Text('¿Cancelar este anuncio?'),
        content: Text('El centro ya no esperará el lote ${lote.codigo}. Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No, mantenerlo')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Paleta.peligro, foregroundColor: Paleta.sobrePrimario),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !context.mounted) return;
    final mensajes = ScaffoldMessenger.of(context);
    try {
      await ref.read(accionesProvider).cancelar(lote.id);
      mensajes.showSnackBar(const SnackBar(content: Text('Anuncio cancelado')));
    } catch (e) {
      mensajes.showSnackBar(SnackBar(content: Text(mensajeError(e))));
    }
  }
}

/// Un paso de la línea de tiempo: la etapa, cuándo ocurrió y, si la hay, la nota del centro.
class _FilaTiempo extends StatelessWidget {
  const _FilaTiempo({required this.evento, required this.ultimo});

  final Evento evento;
  final bool ultimo;

  @override
  Widget build(BuildContext context) {
    final e = etapa(evento.nuevo);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(color: e.fondo, shape: BoxShape.circle),
                  child: Icon(e.icono, size: 18, color: e.color),
                ),
                if (!ultimo) Expanded(child: Container(width: 2, color: Paleta.borde)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: ultimo ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.etiqueta, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(fechaHora(evento.fecha), style: const TextStyle(color: Paleta.textoSuave, fontSize: 13)),
                  if (evento.nota.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(evento.nota, style: const TextStyle(color: Paleta.peligro, fontSize: 13)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
