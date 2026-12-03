import 'package:flutter/material.dart';

import '../../../domain/models/anuncio.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import 'carrusel_medios.dart';
import 'novedades_view_model.dart';
import '../../../l10n/idioma_app.dart';

class ListaNovedades extends StatelessWidget {
  const ListaNovedades({super.key, this.modelo, this.acciones});

  final NovedadesViewModel? modelo;

  /// Acciones de cada novedad (p. ej. editar y eliminar), junto a la fecha.
  final Widget Function(Anuncio)? acciones;

  Widget _lista(BuildContext context) {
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
    final novedades = modelo?.novedades ?? const <Anuncio>[];
    if (novedades.isEmpty) {
      return Tarjeta(child: Text(context.textos.novedadesVacio));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final novedad in novedades)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
            child: Tarjeta(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _encabezado(context, novedad),
                  if (novedad.medios.isNotEmpty) ...[
                    const SizedBox(height: AppTheme.espacioSm),
                    // la clave evita que, al eliminar una novedad, el
                    // carrusel de otra herede su página y su temporizador
                    CarruselMedios(
                      key: ValueKey('carrusel-${novedad.id}'),
                      medios: novedad.medios,
                    ),
                  ],
                  if (novedad.texto.isNotEmpty) ...[
                    const SizedBox(height: AppTheme.espacioSm),
                    Text(novedad.texto),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// Título, acciones y fecha en una fila; en tarjetas angostas las acciones
  /// y la fecha pasan a una segunda línea para que el título no se aplaste.
  Widget _encabezado(BuildContext context, Anuncio novedad) {
    final titulo = Text(
      novedad.titulo,
      style: Theme.of(context).textTheme.titleLarge,
    );
    final fecha = Text(
      _fechaPublicacion(novedad.fechaPublicacion),
      textAlign: TextAlign.right,
      style: Theme.of(context).textTheme.bodySmall,
    );
    final accionesNovedad = acciones?.call(novedad);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AppTheme.anchoTarjetaCompacta) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: titulo),
              if (accionesNovedad != null) ...[
                const SizedBox(width: AppTheme.espacioSm),
                accionesNovedad,
              ],
              const SizedBox(width: AppTheme.espacioSm),
              fecha,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            titulo,
            const SizedBox(height: AppTheme.espacioXs),
            Row(
              children: [
                Expanded(child: fecha),
                if (accionesNovedad != null) ...[
                  const SizedBox(width: AppTheme.espacioSm),
                  accionesNovedad,
                ],
              ],
            ),
          ],
        );
      },
    );
  }

  String _fechaPublicacion(DateTime fecha) {
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year}';
  }

  @override
  Widget build(BuildContext context) => modelo == null
      ? _lista(context)
      : ListenableBuilder(
          listenable: modelo!,
          builder: (context, _) => _lista(context),
        );
}
