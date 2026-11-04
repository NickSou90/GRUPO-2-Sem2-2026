import 'package:flutter/material.dart';

import '../../../domain/models/anuncio.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import 'novedades_view_model.dart';

class ListaNovedades extends StatelessWidget {
  const ListaNovedades({super.key, this.modelo, this.acciones});

  final NovedadesViewModel? modelo;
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
              label: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }
    final novedades = modelo?.novedades ?? const <Anuncio>[];
    if (novedades.isEmpty) {
      return const Tarjeta(
        child: Text('No hay novedades institucionales disponibles.'),
      );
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          novedad.titulo,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(width: AppTheme.espacioSm),
                      Text(
                        _fechaPublicacion(novedad.fechaPublicacion),
                        textAlign: TextAlign.right,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.espacioSm),
                  if (novedad.texto.isNotEmpty) Text(novedad.texto),
                  for (final url in novedad.urlsImagenes)
                    Padding(
                      padding: const EdgeInsets.only(top: AppTheme.espacioSm),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppTheme.radio),
                        child: Image.network(
                          url,
                          width: double.infinity,
                          height: 240,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Text(
                                'No se pudo cargar una imagen de esta novedad.',
                              ),
                        ),
                      ),
                    ),
                  if (acciones != null) acciones!(novedad),
                ],
              ),
            ),
          ),
      ],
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
