import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errores.dart';
import '../core/etapas.dart';
import '../core/tema.dart';
import '../providers/app_providers.dart';
import '../widgets/comunes.dart';
import '../widgets/lote_card.dart';
import 'lote_detalle_screen.dart';

class LotesTab extends ConsumerWidget {
  const LotesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDatos = ref.watch(datosProvider);
    final datos = asyncDatos.valueOrNull;
    if (datos == null) {
      return SafeArea(
        child: asyncDatos.hasError
            ? ErrorCarga(
                mensaje: mensajeError(asyncDatos.error!),
                onReintentar: () => ref.invalidate(datosProvider),
              )
            : const Center(child: CircularProgressIndicator()),
      );
    }

    final filtro = ref.watch(filtroEtapaProvider);
    final lotes = ref.watch(lotesFiltradosProvider);
    final productos = ref.watch(productosPorIdProvider);
    final conteo = <String, int>{};
    for (final l in datos.lotes) {
      conteo[l.estado] = (conteo[l.estado] ?? 0) + 1;
    }

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Text('Mis lotes', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _chip(ref, 'Todos', datos.lotes.length, null, filtro),
                for (final clave in etapasOrden)
                  if ((conteo[clave] ?? 0) > 0 || clave == filtro)
                    _chip(ref, etapa(clave).etiqueta, conteo[clave] ?? 0, clave, filtro),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(datosProvider.notifier).refrescar(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
                children: [
                  const AvisoSinConexion(),
                  if (lotes.isEmpty)
                    Panel(
                      child: EstadoVacio(
                        icono: Icons.inbox_rounded,
                        titulo: datos.lotes.isEmpty ? 'Aún no tienes lotes' : 'No hay lotes en esta etapa',
                        mensaje: datos.lotes.isEmpty
                            ? 'Anuncia tu primera entrega con el botón verde de abajo.'
                            : 'Elige otra etapa arriba para ver tus demás lotes.',
                      ),
                    )
                  else
                    for (final l in lotes)
                      LoteCard(
                        lote: l,
                        producto: productos[l.productoId],
                        factores: datos.factores,
                        onTap: () => abrirLote(context, l.id),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(WidgetRef ref, String texto, int cantidad, String? clave, String? filtro) {
    final elegido = filtro == clave;
    final color = clave == null ? Paleta.primario : etapa(clave).color;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$texto · $cantidad'),
        selected: elegido,
        showCheckmark: false,
        onSelected: (_) => ref.read(filtroEtapaProvider.notifier).elegir(clave),
        selectedColor: clave == null ? Paleta.primarioSuave : etapa(clave).fondo,
        backgroundColor: Paleta.tarjeta,
        side: BorderSide(color: elegido ? color : Paleta.borde),
        labelStyle: TextStyle(
          color: elegido ? color : Paleta.textoSuave,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
