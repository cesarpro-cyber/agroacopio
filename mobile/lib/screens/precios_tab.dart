import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errores.dart';
import '../core/etapas.dart';
import '../core/formato.dart';
import '../core/tema.dart';
import '../data/models.dart';
import '../providers/app_providers.dart';
import '../widgets/comunes.dart';

/// Precios vigentes de cada producto, factor de cada calidad y un simulador
/// para saber qué conviene entregar.
class PreciosTab extends ConsumerStatefulWidget {
  const PreciosTab({super.key});

  @override
  ConsumerState<PreciosTab> createState() => _PreciosTabState();
}

class _PreciosTabState extends ConsumerState<PreciosTab> {
  String? _productoId;
  double _kg = 100;
  String _calidad = 'A';

  @override
  Widget build(BuildContext context) {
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

    final productos = datos.productos;
    Producto? elegido;
    for (final p in productos) {
      if (p.id == _productoId) elegido = p;
    }
    elegido ??= productos.isEmpty ? null : productos.first;
    final factores = datos.factores;
    final claves = factores.keys.toList()..sort();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => ref.read(datosProvider.notifier).refrescar(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
          children: [
            const Text('Precios', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text(
              'Se te paga el precio vigente cuando el centro acepta tu lote.',
              style: TextStyle(color: Paleta.textoSuave),
            ),
            const SizedBox(height: 16),
            const AvisoSinConexion(),
            for (final p in productos)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      AvatarProducto(p.nombre),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.nombre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                            Text(
                              'Aguanta ${p.vidaUtilDias} días en el almacén',
                              style: const TextStyle(color: Paleta.textoSuave, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            dinero(p.precioKg),
                            style: const TextStyle(color: Paleta.primario, fontSize: 20, fontWeight: FontWeight.w800),
                          ),
                          const Text('por kilo', style: TextStyle(color: Paleta.textoSuave, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const TituloSeccion('Cuánto paga cada calidad'),
            Panel(
              child: Column(
                children: [
                  for (final c in claves)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c == 'A' ? Paleta.primarioSuave : (c == 'B' ? Paleta.avisoSuave : Paleta.peligroSuave),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              c,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                color: c == 'A' ? Paleta.primario : (c == 'B' ? Paleta.aviso : Paleta.peligro),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'Calidad $c paga el ${((factores[c] ?? 0) * 100).round()} % del precio',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          if (elegido != null)
                            Text(
                              '${dinero(elegido.precioKg * (factores[c] ?? 0))}/kg',
                              style: const TextStyle(color: Paleta.textoSuave),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  const Text(
                    'La calidad la decide el centro al revisar tu lote.',
                    style: TextStyle(color: Paleta.textoSuave, fontSize: 13),
                  ),
                ],
              ),
            ),
            if (elegido != null && claves.isNotEmpty) ...[
              const TituloSeccion('Simulador: ¿cuánto me pagarían?'),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final p in productos)
                          ChoiceChip(
                            label: Text('${emojiProducto(p.nombre)} ${p.nombre}'),
                            selected: p.id == elegido.id,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _productoId = p.id),
                            selectedColor: Paleta.primarioSuave,
                            backgroundColor: Paleta.tarjetaAlta,
                            side: BorderSide(color: p.id == elegido.id ? Paleta.primario : Paleta.borde),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Text('Cantidad', style: TextStyle(color: Paleta.textoSuave)),
                        const Spacer(),
                        Text(kilos(_kg), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                      ],
                    ),
                    Slider(
                      value: _kg,
                      min: 10,
                      max: 1000,
                      divisions: 99,
                      label: kilos(_kg),
                      activeColor: Paleta.primario,
                      onChanged: (v) => setState(() => _kg = v),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final c in claves)
                          ChoiceChip(
                            label: Text('Calidad $c'),
                            selected: c == _calidad,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _calidad = c),
                            selectedColor: Paleta.primarioSuave,
                            backgroundColor: Paleta.tarjetaAlta,
                            side: BorderSide(color: c == _calidad ? Paleta.primario : Paleta.borde),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Paleta.tarjetaAlta, borderRadius: BorderRadius.circular(16)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Te pagarían aproximadamente', style: TextStyle(color: Paleta.textoSuave)),
                          const SizedBox(height: 4),
                          Text(
                            dinero(_kg * elegido.precioKg * (factores[_calidad] ?? 0)),
                            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Paleta.primario),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${kilos(_kg)} × ${dinero(elegido.precioKg)} × ${((factores[_calidad] ?? 0) * 100).round()} %',
                            style: const TextStyle(color: Paleta.textoSuave, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
