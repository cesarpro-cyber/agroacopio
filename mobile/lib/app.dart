import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/tema.dart';
import 'providers/app_providers.dart';
import 'screens/login_screen.dart';
import 'screens/shell.dart';

class AgroApp extends StatelessWidget {
  const AgroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AgroAcopio',
      debugShowCheckedModeBanner: false,
      theme: construirTema(),
      home: const _Raiz(),
    );
  }
}

/// Sin sesión: pantalla de entrada. Con sesión: la app. El código se guarda y no se vuelve a pedir.
class _Raiz extends ConsumerWidget {
  const _Raiz();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionProvider);
    return sesion == null ? const LoginScreen() : const Shell();
  }
}
