import 'package:flutter/material.dart';

import '../../../domain/models/anuncio.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import 'carrusel_medios.dart';
import 'novedades_view_model.dart';
import '../../../l10n/idioma_app.dart';

/// Fecha corta de una novedad en el idioma en uso, p. ej. «20 nov 2024» o
/// «Nov 20, 2024».
String fechaCortaNovedad(DateTime fecha) {
  final textos = textosActuales;
  final mes = textos.novedadesMesesCortos.split(',')[fecha.month - 1];
  return textos.novedadesFechaCorta(fecha.day, mes, fecha.year);
}

/// Novedades de la pantalla pública en tarjetas (imagen, fecha, título,
/// resumen y «Leer más»): 4 o 3 columnas en escritorio, 2 en anchos medios y 1 en
/// pantallas angostas. «Leer más» abre la novedad completa en un pop-up.
class GrillaNovedades extends StatelessWidget {
  const GrillaNovedades({
    super.key,
    this.modelo,
    this.limite,
    this.proveedorImagen = _desdeLaRed,
  });

  final NovedadesViewModel? modelo;

  /// Cantidad máxima de novedades a mostrar (las más recientes, mismo orden
  /// que el backend: fecha de publicación y luego id, descendentes). Sin
  /// valor muestra todas.
  final int? limite;

  /// De dónde sale la imagen de portada; los tests usan imágenes en memoria.
  final ImageProvider Function(String url) proveedorImagen;

  static ImageProvider _desdeLaRed(String url) => NetworkImage(url);

  List<Anuncio> _recientes(List<Anuncio> todas) {
    final tope = limite;
    if (tope == null || todas.length <= tope) return todas;
    final ordenadas = List.of(todas)
      ..sort((a, b) {
        final porFecha = b.fechaPublicacion.compareTo(a.fechaPublicacion);
        return porFecha != 0 ? porFecha : b.id.compareTo(a.id);
      });
    return ordenadas.take(tope).toList();
  }

  Widget _contenido(BuildContext context) {
    if (modelo?.cargando ?? false) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = modelo?.error;
    if (error != null) {
      return Tarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(error),
            TextButton.icon(
              onPressed: modelo!.cargar,
              icon: const Icon(Icons.refresh),
              label: Text(context.textos.comunReintentar),
            ),
          ],
        ),
      );
    }
    final novedades = _recientes(modelo?.novedades ?? const <Anuncio>[]);
    if (novedades.isEmpty) {
      return Tarjeta(child: Text(context.textos.novedadesVacio));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columnas =
            constraints.maxWidth >= AppTheme.anchoGrillaCuatroColumnas
            ? 4
            : constraints.maxWidth >= AppTheme.anchoGrillaTresColumnas
            ? 3
            : constraints.maxWidth >= AppTheme.anchoGrillaDosColumnas
            ? 2
            : 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var inicio = 0; inicio < novedades.length; inicio += columnas)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
                // Las tarjetas de una misma fila quedan del mismo alto.
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < columnas; i++) ...[
                        if (i > 0) const SizedBox(width: AppTheme.espacioMd),
                        Expanded(
                          child: inicio + i < novedades.length
                              ? _TarjetaNovedad(
                                  novedad: novedades[inicio + i],
                                  proveedorImagen: proveedorImagen,
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => modelo == null
      ? _contenido(context)
      : ListenableBuilder(
          listenable: modelo!,
          builder: (context, _) => _contenido(context),
        );
}

class _TarjetaNovedad extends StatelessWidget {
  const _TarjetaNovedad({required this.novedad, required this.proveedorImagen});

  final Anuncio novedad;
  final ImageProvider Function(String url) proveedorImagen;

  Widget _portadaVacia(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    return ColoredBox(
      color: paleta.acentoPublicoSuave,
      child: Center(
        child: Icon(
          Icons.campaign_outlined,
          color: paleta.acentoPublicoOscuro,
          size: AppTheme.ladoIconoModulo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fotos = novedad.medios.where((medio) => !medio.esVideo);
    final portada = fotos.isEmpty ? null : fotos.first.url;
    final paleta = AppTheme.paleta(context);

    return Container(
      decoration: BoxDecoration(
        color: paleta.superficie,
        borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
        border: Border.all(color: paleta.borde),
        boxShadow: AppTheme.sombraTarjeta,
      ),
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radio),
            child: AspectRatio(
              aspectRatio: AppTheme.proporcionMedioNovedad,
              child: portada == null
                  ? _portadaVacia(context)
                  : Image(
                      image: proveedorImagen(portada),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, traza) =>
                          _portadaVacia(context),
                    ),
            ),
          ),
          const SizedBox(height: AppTheme.espacioMd),
          Text(
            fechaCortaNovedad(novedad.fechaPublicacion),
            style: AppTheme.textoFechaNovedad.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: AppTheme.espacioXs),
          Text(
            novedad.titulo,
            style: AppTheme.tituloTarjetaNovedad.copyWith(
              color: paleta.texto,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (novedad.texto.isNotEmpty) ...[
            const SizedBox(height: AppTheme.espacioXs),
            Text(
              novedad.texto,
              style: Theme.of(context).textTheme.bodyMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const Spacer(),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => mostrarDetalleNovedad(context, novedad),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                foregroundColor: paleta.acentoPublicoOscuro,
                textStyle: AppTheme.textoBoton,
              ),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.chevron_right),
              label: Text(context.textos.novedadesLeerMas),
            ),
          ),
        ],
      ),
    );
  }
}

/// Abre la novedad completa (todas sus imágenes y videos y el texto entero).
Future<void> mostrarDetalleNovedad(BuildContext context, Anuncio novedad) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final paleta = AppTheme.paleta(dialogContext);
      return Dialog(
      backgroundColor: paleta.superficie,
      insetPadding: const EdgeInsets.all(AppTheme.espacioMd),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
      ),
      constraints: const BoxConstraints(
        maxWidth: AppTheme.anchoFormularioAmplio,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    novedad.titulo,
                    style: AppTheme.tituloTarjetaModal.copyWith(
                      color: paleta.texto,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.textos.comunCerrar,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ],
            ),
            Text(
              fechaCortaNovedad(novedad.fechaPublicacion),
              style: AppTheme.textoFechaNovedad.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
            if (novedad.medios.isNotEmpty) ...[
              const SizedBox(height: AppTheme.espacioMd),
              CarruselMedios(medios: novedad.medios),
            ],
            if (novedad.texto.isNotEmpty) ...[
              const SizedBox(height: AppTheme.espacioMd),
              Text(
                novedad.texto,
                style: Theme.of(dialogContext).textTheme.bodyLarge,
              ),
            ],
          ],
        ),
      ),
    );
    },
  );
}
