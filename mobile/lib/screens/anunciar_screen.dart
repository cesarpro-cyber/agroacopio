import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/errores.dart';
import '../core/formato.dart';
import '../core/tema.dart';
import '../data/models.dart';
import '../providers/app_providers.dart';
import '../widgets/comunes.dart';

/// Anunciar una entrega en cuatro pasos: producto, cantidad, día de llegada y fotos (opcional).
class AnunciarScreen extends ConsumerStatefulWidget {
  const AnunciarScreen({super.key});

  @override
  ConsumerState<AnunciarScreen> createState() => _AnunciarScreenState();
}

class _AnunciarScreenState extends ConsumerState<AnunciarScreen> {
  final _kilos = TextEditingController(text: '100');
  final _picker = ImagePicker();
  final List<FotoElegida> _fotos = [];
  late final List<DateTime> _dias;
  late DateTime _fecha;
  String? _productoId;
  bool _enviando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ahora = DateTime.now();
    _dias = [for (var i = 0; i < 14; i++) DateTime(ahora.year, ahora.month, ahora.day + i)];
    _fecha = _dias[1];
    _kilos.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _kilos.dispose();
    super.dispose();
  }

  double get _valor => double.tryParse(_kilos.text.replaceAll(',', '.')) ?? 0;

  void _ajustar(double delta) {
    final nuevo = (_valor + delta) < 0 ? 0.0 : (_valor + delta);
    _kilos.text = nuevo == nuevo.roundToDouble() ? nuevo.toStringAsFixed(0) : nuevo.toString();
  }

  Future<void> _elegirOrigen() async {
    final origen = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Paleta.tarjeta,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded, color: Paleta.primario),
              title: const Text('Tomar una foto'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: Paleta.primario),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (origen == null) return;

    final restantes = 3 - _fotos.length;
    if (restantes <= 0) return;
    try {
      final elegidas = <XFile>[];
      if (origen == ImageSource.camera) {
        final x = await _picker.pickImage(source: origen, maxWidth: 1600, imageQuality: 80);
        if (x != null) elegidas.add(x);
      } else {
        final xs = await _picker.pickMultiImage(maxWidth: 1600, imageQuality: 80);
        elegidas.addAll(xs.take(restantes));
      }
      for (final x in elegidas) {
        _fotos.add(FotoElegida(x.name, await x.readAsBytes()));
      }
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo abrir la cámara o la galería.');
    }
  }

  Future<void> _enviar() async {
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      final codigo = await ref.read(accionesProvider).anunciar(
            productoId: _productoId!,
            kilos: _valor,
            fecha: fechaApi(_fecha),
            fotos: _fotos,
          );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: Paleta.tarjeta,
          title: const Text('¡Entrega anunciada!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_rounded, color: Paleta.primario, size: 52),
              const SizedBox(height: 14),
              const Text('El código de tu lote es', style: TextStyle(color: Paleta.textoSuave)),
              const SizedBox(height: 4),
              Text(
                codigo,
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Paleta.primario, letterSpacing: 1),
              ),
              const SizedBox(height: 12),
              const Text(
                'Llévalo al centro el día indicado. Podrás seguir el lote desde «Mis lotes».',
                textAlign: TextAlign.center,
                style: TextStyle(color: Paleta.textoSuave, height: 1.35),
              ),
            ],
          ),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendido'))],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = mensajeError(e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productos = ref.watch(datosActualesProvider)?.productos ?? const <Producto>[];
    final enLinea = ref.watch(conexionProvider);
    final valido = _productoId != null && _valor > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Anunciar entrega'),
        backgroundColor: Paleta.fondo,
        scrolledUnderElevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          const AvisoSinConexion(),
          _Paso(numero: 1, titulo: '¿Qué vas a llevar?'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.1,
            children: [
              for (final p in productos)
                _TarjetaProducto(
                  producto: p,
                  elegido: p.id == _productoId,
                  onTap: () => setState(() => _productoId = p.id),
                ),
            ],
          ),
          _Paso(numero: 2, titulo: '¿Cuántos kilos aproximadamente?'),
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: () => _ajustar(-10),
                icon: const Icon(Icons.remove_rounded),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _kilos,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                  decoration: decoracion('Cantidad estimada', sufijo: 'kg'),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                onPressed: () => _ajustar(10),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          _Paso(numero: 3, titulo: '¿Qué día llegas al centro?'),
          SizedBox(
            height: 92,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _dias.length,
              itemBuilder: (_, i) {
                final d = _dias[i];
                final elegido = d == _fecha;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => setState(() => _fecha = d),
                    child: Container(
                      width: 66,
                      decoration: BoxDecoration(
                        color: elegido ? Paleta.primarioSuave : Paleta.tarjeta,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: elegido ? Paleta.primario : Paleta.borde, width: elegido ? 2 : 1),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(i == 0 ? 'Hoy' : diaSemana(d), style: const TextStyle(color: Paleta.textoSuave, fontSize: 13)),
                          const SizedBox(height: 2),
                          Text(
                            '${d.day}',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: elegido ? Paleta.primario : Paleta.texto,
                            ),
                          ),
                          Text(mesCorto(d), style: const TextStyle(color: Paleta.textoSuave, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          _Paso(numero: 4, titulo: 'Fotos del lote', opcional: true),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _fotos.length; i++)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(_fotos[i].bytes, width: 96, height: 96, fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: InkWell(
                        onTap: () => setState(() => _fotos.removeAt(i)),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(color: Color(0xCC000000), shape: BoxShape.circle),
                          child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              if (_fotos.length < 3)
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _elegirOrigen,
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: Paleta.tarjeta,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Paleta.borde),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_rounded, color: Paleta.primario),
                        SizedBox(height: 6),
                        Text('Añadir', style: TextStyle(color: Paleta.textoSuave, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text('${_fotos.length} de 3 fotos', style: const TextStyle(color: Paleta.textoSuave, fontSize: 13)),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Paleta.peligroSuave,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Paleta.peligro),
              ),
              child: Text(_error!, style: const TextStyle(color: Paleta.peligro, height: 1.3)),
            ),
          ],
          const SizedBox(height: 26),
          FilledButton(
            style: botonGrande(),
            onPressed: (valido && enLinea && !_enviando) ? _enviar : null,
            child: _enviando
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3))
                : Text(enLinea ? 'Anunciar entrega' : 'Sin conexión'),
          ),
          if (!valido)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'Elige un producto y escribe una cantidad para continuar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Paleta.textoSuave, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso({required this.numero, required this.titulo, this.opcional = false});

  final int numero;
  final String titulo;
  final bool opcional;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 12),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Paleta.primarioSuave, shape: BoxShape.circle),
            child: Text('$numero', style: const TextStyle(color: Paleta.primario, fontWeight: FontWeight.w800, fontSize: 13)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(titulo, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          if (opcional) const Text('opcional', style: TextStyle(color: Paleta.textoSuave, fontSize: 13)),
        ],
      ),
    );
  }
}

class _TarjetaProducto extends StatelessWidget {
  const _TarjetaProducto({required this.producto, required this.elegido, required this.onTap});

  final Producto producto;
  final bool elegido;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: elegido ? Paleta.primarioSuave : Paleta.tarjeta,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: elegido ? Paleta.primario : Paleta.borde, width: elegido ? 2 : 1),
        ),
        child: Row(
          children: [
            AvatarProducto(producto.nombre, tamano: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    producto.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text('${dinero(producto.precioKg)}/kg', style: const TextStyle(color: Paleta.textoSuave, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
