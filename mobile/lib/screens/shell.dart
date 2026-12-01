import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/tema.dart';
import '../providers/app_providers.dart';
import 'anunciar_screen.dart';
import 'cuenta_tab.dart';
import 'inicio_tab.dart';
import 'lotes_tab.dart';
import 'precios_tab.dart';

/// Estructura principal: cuatro pestañas y el botón para anunciar una entrega.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(conexionProvider.notifier).comprobar();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Al volver a abrir la app se comprueba la conexión y se piden los datos otra vez.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(conexionProvider.notifier).comprobar();
      ref.read(datosProvider.notifier).refrescar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pestana = ref.watch(tabActualProvider);
    final enLinea = ref.watch(conexionProvider);

    return Scaffold(
      body: IndexedStack(
        index: pestana,
        children: const [InicioTab(), LotesTab(), CuentaTab(), PreciosTab()],
      ),
      floatingActionButton: pestana <= 1
          ? FloatingActionButton.extended(
              // Sin conexión no se puede anunciar: el botón se deshabilita.
              onPressed: enLinea
                  ? () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const AnunciarScreen()),
                      )
                  : null,
              backgroundColor: enLinea ? Paleta.primario : Paleta.tarjetaAlta,
              foregroundColor: enLinea ? Paleta.sobrePrimario : Paleta.textoSuave,
              icon: Icon(enLinea ? Icons.add_rounded : Icons.wifi_off_rounded),
              label: Text(
                enLinea ? 'Anunciar entrega' : 'Sin conexión',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: pestana,
        onDestinationSelected: ref.read(tabActualProvider.notifier).ir,
        backgroundColor: Paleta.superficie,
        indicatorColor: Paleta.primarioSuave,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: Paleta.primario),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt_rounded, color: Paleta.primario),
            label: 'Mis lotes',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded, color: Paleta.primario),
            label: 'Mi cuenta',
          ),
          NavigationDestination(
            icon: Icon(Icons.sell_outlined),
            selectedIcon: Icon(Icons.sell_rounded, color: Paleta.primario),
            label: 'Precios',
          ),
        ],
      ),
    );
  }
}
