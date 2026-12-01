import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errores.dart';
import '../core/formato.dart';
import '../core/tema.dart';
import '../providers/app_providers.dart';
import '../widgets/comunes.dart';
import '../widgets/lote_card.dart';
import 'ajustes_sheet.dart';
import 'lote_detalle_screen.dart';

class InicioTab extends ConsumerWidget {
  const InicioTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionProvider);
    final asyncDatos = ref.watch(datosProvider);
    final datos = asyncDatos.valueOrNull;
    if (sesion == null) return const SizedBox.shrink();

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

    final productos = ref.watch(productosPorIdProvider);
    final enCurso = datos.lotes
        .where((l) => l.estado == 'anunciado' || l.estado == 'recibido' || l.estado == 'en_control')
        .toList();
    final resultados =
        datos.lotes.where((l) => l.estado == 'aceptado' || l.estado == 'rechazado').take(3).toList();
    final cuenta = datos.cuenta;
    final progreso =
        cuenta.acreditado > 0 ? (cuenta.pagado / cuenta.acreditado).clamp(0.0, 1.0).toDouble() : 0.0;
    final nombre = sesion.nombre.trim().split(' ').first;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => ref.read(datosProvider.notifier).refrescar(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Hola,', style: TextStyle(color: Paleta.textoSuave, fontSize: 15)),
                      Text(nombre, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: Paleta.tarjeta, borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    sesion.codigo,
                    style: const TextStyle(color: Paleta.primario, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  onPressed: () => mostrarAjustes(context),
                  icon: const Icon(Icons.settings_rounded, color: Paleta.textoSuave),
                  tooltip: 'Ajustes',
                ),
              ],
            ),
            const SizedBox(height: 16),
            const AvisoSinConexion(),
            Panel(
              onTap: () => ref.read(tabActualProvider.notifier).ir(2),
              color: Paleta.tarjetaAlta,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.account_balance_wallet_rounded, color: Paleta.primario, size: 20),
                      SizedBox(width: 8),
                      Text('Lo que te deben', style: TextStyle(color: Paleta.textoSuave)),
                      Spacer(),
                      Icon(Icons.chevron_right_rounded, color: Paleta.textoSuave),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    dinero(cuenta.saldo),
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      color: cuenta.saldo > 0 ? Paleta.primario : Paleta.texto,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progreso,
                      minHeight: 8,
                      backgroundColor: Paleta.borde,
                      color: Paleta.primario,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    cuenta.acreditado > 0
                        ? 'Ya recibiste ${dinero(cuenta.pagado)} de ${dinero(cuenta.acreditado)}'
                        : 'Cuando el centro acepte tus lotes, aquí verás lo que se te debe.',
                    style: const TextStyle(color: Paleta.textoSuave, height: 1.3),
                  ),
                ],
              ),
            ),
            TituloSeccion(
              'Lotes en curso',
              accion: datos.lotes.isEmpty ? null : 'Ver todos',
              onAccion: () => ref.read(tabActualProvider.notifier).ir(1),
            ),
            if (enCurso.isEmpty)
              const Panel(
                child: EstadoVacio(
                  icono: Icons.eco_rounded,
                  titulo: 'No tienes lotes en curso',
                  mensaje: 'Toca «Anunciar entrega» para avisar al centro qué vas a llevar.',
                ),
              )
            else
              for (final l in enCurso)
                LoteCard(
                  lote: l,
                  producto: productos[l.productoId],
                  factores: datos.factores,
                  onTap: () => abrirLote(context, l.id),
                ),
            if (resultados.isNotEmpty) ...[
              const TituloSeccion('Últimos resultados'),
              for (final l in resultados)
                LoteCard(
                  lote: l,
                  producto: productos[l.productoId],
                  factores: datos.factores,
                  onTap: () => abrirLote(context, l.id),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
