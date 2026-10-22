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
                  Text(
                    novedad.titulo,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppTheme.espacioSm),
                  Text(novedad.texto),
                  if (acciones != null) acciones!(novedad),
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => modelo == null
      ? _lista(context)
      : ListenableBuilder(
          listenable: modelo!,
          builder: (context, _) => _lista(context),
        );
}
