import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errores.dart';
import '../core/formato.dart';
import '../core/tema.dart';
import '../providers/app_providers.dart';
import '../widgets/comunes.dart';
import 'lote_detalle_screen.dart';

/// Total acreditado, total pagado y saldo pendiente, con el historial de pagos recibidos.
/// Los totales los calcula el servidor; sin conexión se muestra el último dato conocido.
class CuentaTab extends ConsumerWidget {
  const CuentaTab({super.key});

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

    final productos = ref.watch(productosPorIdProvider);
    final cuenta = datos.cuenta;
    final progreso =
        cuenta.acreditado > 0 ? (cuenta.pagado / cuenta.acreditado).clamp(0.0, 1.0).toDouble() : 0.0;
    final aceptados = datos.lotes.where((l) => l.estado == 'aceptado').toList();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => ref.read(datosProvider.notifier).refrescar(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
          children: [
            const Text('Mi cuenta', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            const AvisoSinConexion(),
            Panel(
              color: Paleta.tarjetaAlta,
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Saldo pendiente', style: TextStyle(color: Paleta.textoSuave)),
                  const SizedBox(height: 6),
                  Text(
                    dinero(cuenta.saldo),
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                      color: cuenta.saldo > 0 ? Paleta.primario : Paleta.texto,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progreso,
                      minHeight: 10,
                      backgroundColor: Paleta.borde,
                      color: Paleta.primario,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    cuenta.saldo > 0
                        ? 'El centro te debe ${dinero(cuenta.saldo)}.'
                        : (cuenta.acreditado > 0 ? '¡Estás al día! No te deben nada.' : 'Aún no tienes lotes aceptados.'),
                    style: const TextStyle(color: Paleta.textoSuave),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _Cifra('Total acreditado', dinero(cuenta.acreditado), Icons.trending_up_rounded)),
                const SizedBox(width: 12),
                Expanded(child: _Cifra('Total pagado', dinero(cuenta.pagado), Icons.payments_rounded)),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Acreditado = lo que valen tus lotes aceptados. Pagado = lo que el centro ya te entregó.',
              style: TextStyle(color: Paleta.textoSuave, fontSize: 13, height: 1.3),
            ),
            const TituloSeccion('Pagos recibidos'),
            if (datos.pagos.isEmpty)
              const Panel(
                child: EstadoVacio(
                  icono: Icons.payments_rounded,
                  titulo: 'Todavía no has recibido pagos',
                  mensaje: 'Cuando el centro te pague, cada pago aparecerá aquí con su fecha.',
                ),
              )
            else
              for (final p in datos.pagos)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Panel(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(color: Paleta.primarioSuave, shape: BoxShape.circle),
                          child: const Icon(Icons.south_west_rounded, color: Paleta.primario, size: 20),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Pago recibido', style: TextStyle(fontWeight: FontWeight.w700)),
                              Text(fechaHora(p.fecha), style: const TextStyle(color: Paleta.textoSuave, fontSize: 13)),
                            ],
                          ),
                        ),
                        Text(
                          dinero(p.monto),
                          style: const TextStyle(color: Paleta.primario, fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ),
            if (aceptados.isNotEmpty) ...[
              const TituloSeccion('Lotes que suman a tu cuenta'),
              for (final l in aceptados)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Panel(
                    onTap: () => abrirLote(context, l.id),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        AvatarProducto(productos[l.productoId]?.nombre ?? '', tamano: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                productos[l.productoId]?.nombre ?? 'Producto',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '${l.codigo} · calidad ${l.calidad}',
                                style: const TextStyle(color: Paleta.textoSuave, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          dinero(l.valor(datos.factores) ?? 0),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Cifra extends StatelessWidget {
  const _Cifra(this.etiqueta, this.valor, this.icono);

  final String etiqueta;
  final String valor;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: Paleta.textoSuave, size: 22),
          const SizedBox(height: 10),
          Text(valor, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(etiqueta, style: const TextStyle(color: Paleta.textoSuave, fontSize: 13)),
        ],
      ),
    );
  }
}
