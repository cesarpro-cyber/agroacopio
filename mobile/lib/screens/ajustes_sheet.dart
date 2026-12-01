import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errores.dart';
import '../core/tema.dart';
import '../providers/app_providers.dart';
import '../widgets/comunes.dart';

Future<void> mostrarAjustes(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Paleta.tarjeta,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _AjustesContenido(),
  );
}

class _AjustesContenido extends ConsumerStatefulWidget {
  const _AjustesContenido();

  @override
  ConsumerState<_AjustesContenido> createState() => _AjustesContenidoState();
}

class _AjustesContenidoState extends ConsumerState<_AjustesContenido> {
  late final TextEditingController _url;
  String? _mensaje;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: ref.read(sesionProvider)?.url ?? '');
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _guardarServidor() async {
    try {
      await ref.read(sesionProvider.notifier).cambiarServidor(_url.text);
      if (mounted) {
        setState(() {
          _mensaje = 'Dirección guardada.';
          _error = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _mensaje = mensajeError(e);
          _error = true;
        });
      }
    }
  }

  Future<void> _salir() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Paleta.tarjeta,
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Tendrás que escribir tu código de productor otra vez para entrar.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sí, cerrar sesión')),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    // Primero se cierra esta hoja y después la sesión, para que no quede abierta sobre la pantalla de entrada.
    final sesion = ref.read(sesionProvider.notifier);
    Navigator.of(context).pop();
    await sesion.salir();
  }

  @override
  Widget build(BuildContext context) {
    final sesion = ref.watch(sesionProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(22, 22, 22, 22 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Ajustes', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            Row(
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: Paleta.primarioSuave,
                  child: Icon(Icons.person_rounded, color: Paleta.primario),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sesion?.nombre ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      Text('Código ${sesion?.codigo ?? ''}', style: const TextStyle(color: Paleta.textoSuave)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              decoration: decoracion('Dirección del servidor', icono: Icons.dns_rounded),
            ),
            if (_mensaje != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_mensaje!, style: TextStyle(color: _error ? Paleta.peligro : Paleta.primario)),
              ),
            const SizedBox(height: 12),
            OutlinedButton(
              style: botonGrandeBorde(Paleta.primario),
              onPressed: _guardarServidor,
              child: const Text('Guardar dirección'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: botonGrandeBorde(Paleta.peligro),
              onPressed: _salir,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}
