import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/etapas.dart';
import '../core/formato.dart';
import '../core/tema.dart';
import '../providers/app_providers.dart';

/// Tarjeta redondeada de fondo oscuro, la base de toda la interfaz.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borde,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borde;

  @override
  Widget build(BuildContext context) {
    final radio = BorderRadius.circular(20);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radio, border: Border.all(color: borde ?? Paleta.borde)),
      child: Material(
        color: color ?? Paleta.tarjeta,
        borderRadius: radio,
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

InputDecoration decoracion(String etiqueta, {String? ayuda, IconData? icono, String? sufijo}) {
  OutlineInputBorder borde(Color color, [double ancho = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: ancho),
      );
  return InputDecoration(
    labelText: etiqueta,
    helperText: ayuda,
    helperMaxLines: 3,
    suffixText: sufijo,
    prefixIcon: icono == null ? null : Icon(icono),
    filled: true,
    fillColor: Paleta.tarjeta,
    border: borde(Paleta.borde),
    enabledBorder: borde(Paleta.borde),
    focusedBorder: borde(Paleta.primario, 2),
  );
}

ButtonStyle botonGrande() => FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );

ButtonStyle botonGrandeBorde(Color color) => OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(54),
      foregroundColor: color,
      side: BorderSide(color: color),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );

class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.texto, {super.key, this.accion, this.onAccion});

  final String texto;
  final String? accion;
  final VoidCallback? onAccion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(texto, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          if (accion != null) TextButton(onPressed: onAccion, child: Text(accion!)),
        ],
      ),
    );
  }
}

/// Etiqueta con el color y el icono de una etapa.
class PillEtapa extends StatelessWidget {
  const PillEtapa(this.estado, {super.key});

  final String estado;

  @override
  Widget build(BuildContext context) {
    final e = etapa(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: e.fondo, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(e.icono, size: 14, color: e.color),
          const SizedBox(width: 5),
          Text(e.etiqueta, style: TextStyle(color: e.color, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// Cuatro barritas: anunciado, recibido, en control, aceptado. Las ya superadas se pintan llenas.
class EtapaProgreso extends StatelessWidget {
  const EtapaProgreso({super.key, required this.estado});

  final String estado;

  @override
  Widget build(BuildContext context) {
    final e = etapa(estado);
    if (e.paso < 0) {
      return Container(
        height: 6,
        decoration: BoxDecoration(color: e.fondo, borderRadius: BorderRadius.circular(3)),
      );
    }
    return Row(
      children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: Container(
              height: 6,
              margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
              decoration: BoxDecoration(
                color: i <= e.paso ? e.color : Paleta.borde,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
      ],
    );
  }
}

class AvatarProducto extends StatelessWidget {
  const AvatarProducto(this.nombre, {super.key, this.tamano = 48});

  final String nombre;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colorAvatar(nombre), borderRadius: BorderRadius.circular(tamano * 0.3)),
      child: Text(emojiProducto(nombre), style: TextStyle(fontSize: tamano * 0.5)),
    );
  }
}

class EstadoVacio extends StatelessWidget {
  const EstadoVacio({super.key, required this.icono, required this.titulo, required this.mensaje});

  final IconData icono;
  final String titulo;
  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(color: Paleta.tarjetaAlta, shape: BoxShape.circle),
            child: Icon(icono, size: 30, color: Paleta.textoSuave),
          ),
          const SizedBox(height: 14),
          Text(titulo, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(mensaje, textAlign: TextAlign.center, style: const TextStyle(color: Paleta.textoSuave, height: 1.35)),
        ],
      ),
    );
  }
}

class ErrorCarga extends StatelessWidget {
  const ErrorCarga({super.key, required this.mensaje, required this.onReintentar});

  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 48, color: Paleta.textoSuave),
            const SizedBox(height: 14),
            Text(mensaje, textAlign: TextAlign.center, style: const TextStyle(color: Paleta.textoSuave)),
            const SizedBox(height: 18),
            FilledButton(onPressed: onReintentar, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}

/// Aviso claro de que no hay conexión y de que lo que se ve puede estar desactualizado.
class AvisoSinConexion extends ConsumerWidget {
  const AvisoSinConexion({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enLinea = ref.watch(conexionProvider);
    if (enLinea) return const SizedBox.shrink();
    final datos = ref.watch(datosActualesProvider);
    final texto = datos == null
        ? 'Sin conexión con el servidor.'
        : 'Sin conexión. Estás viendo los datos del ${fechaHoraDe(datos.actualizado)}; pueden estar desactualizados.';
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Paleta.avisoSuave,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Paleta.aviso),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: Paleta.aviso),
          const SizedBox(width: 12),
          Expanded(child: Text(texto, style: const TextStyle(color: Paleta.aviso, height: 1.3))),
        ],
      ),
    );
  }
}

class FilaDato extends StatelessWidget {
  const FilaDato(this.etiqueta, this.valor, {super.key, this.destacado = false});

  final String etiqueta;
  final String valor;
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(etiqueta, style: const TextStyle(color: Paleta.textoSuave))),
          Text(
            valor,
            style: TextStyle(
              fontWeight: destacado ? FontWeight.w800 : FontWeight.w600,
              fontSize: destacado ? 17 : 15,
              color: destacado ? Paleta.primario : Paleta.texto,
            ),
          ),
        ],
      ),
    );
  }
}
