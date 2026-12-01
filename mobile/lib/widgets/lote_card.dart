import 'package:flutter/material.dart';

import '../core/etapas.dart';
import '../core/formato.dart';
import '../core/tema.dart';
import '../data/models.dart';
import 'comunes.dart';

/// Un lote de un vistazo: producto, código, en qué etapa va y qué significa esa etapa.
class LoteCard extends StatelessWidget {
  const LoteCard({
    super.key,
    required this.lote,
    required this.producto,
    required this.factores,
    required this.onTap,
  });

  final Lote lote;
  final Producto? producto;
  final Map<String, double> factores;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final e = etapa(lote.estado);
    final nombre = producto?.nombre ?? 'Producto';
    final detalle = lote.pesado
        ? '${kilos(lote.neto)} netos'
        : '${kilos(lote.cantidadEstimada)} estimados';
    final valor = lote.valor(factores);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AvatarProducto(nombre),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nombre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('${lote.codigo} · $detalle', style: const TextStyle(color: Paleta.textoSuave)),
                    ],
                  ),
                ),
                PillEtapa(lote.estado),
              ],
            ),
            const SizedBox(height: 14),
            EtapaProgreso(estado: lote.estado),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(e.ayuda, style: const TextStyle(color: Paleta.textoSuave, fontSize: 13, height: 1.3)),
                ),
                if (valor != null)
                  Text(
                    dinero(valor),
                    style: const TextStyle(color: Paleta.primario, fontSize: 16, fontWeight: FontWeight.w800),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
