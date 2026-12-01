import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errores.dart';
import '../core/tema.dart';
import '../providers/app_providers.dart';
import '../widgets/comunes.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _codigo = TextEditingController();
  late final TextEditingController _url;
  bool _mostrarServidor = false;
  bool _cargando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: ref.read(urlGuardadaProvider));
  }

  @override
  void dispose() {
    _codigo.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await ref.read(sesionProvider.notifier).entrar(_codigo.text, _url.text);
      // Al guardarse la sesión, la app cambia sola a la pantalla principal.
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = mensajeError(e);
          _cargando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: const BoxDecoration(color: Paleta.primarioSuave, shape: BoxShape.circle),
                      child: const Icon(Icons.eco_rounded, size: 50, color: Paleta.primario),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'AgroAcopio',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Anuncia tus entregas y sigue tus lotes y tus pagos.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Paleta.textoSuave, fontSize: 15, height: 1.35),
                  ),
                  const SizedBox(height: 34),
                  TextField(
                    controller: _codigo,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _entrar(),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 1),
                    decoration: decoracion(
                      'Tu código de productor',
                      icono: Icons.badge_rounded,
                      ayuda: 'Te lo da el centro al registrarte. Ejemplo: PRD-0001',
                    ),
                  ),
                  if (_mostrarServidor) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: _url,
                      keyboardType: TextInputType.url,
                      decoration: decoracion(
                        'Dirección del servidor',
                        icono: Icons.dns_rounded,
                        ayuda:
                            'En el teléfono usa la IP de la computadora del centro, por ejemplo http://192.168.1.10:8090',
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 14),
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
                  const SizedBox(height: 20),
                  FilledButton(
                    style: botonGrande(),
                    onPressed: _cargando ? null : _entrar,
                    child: _cargando
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 3),
                          )
                        : const Text('Entrar'),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => setState(() => _mostrarServidor = !_mostrarServidor),
                    child: Text(_mostrarServidor ? 'Ocultar la dirección del servidor' : 'Cambiar la dirección del servidor'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
