import 'package:flutter/material.dart';

import '../../../../domain/models/anuncio.dart';
import '../../../compartidas/novedades/carrusel_medios.dart';
import '../../../compartidas/novedades/novedades_view_model.dart';
import '../../../estilos/app_theme.dart';
import '../componentes/tarjeta_consulta.dart';
import '../../../../l10n/idioma_app.dart';

/// Pestaña «Novedades» del paciente en móvil (RF-06): la cartelera
/// institucional completa, con texto, imágenes y videos (mismo contenido que
/// la web). El título vive en la cabecera del shell.
///
/// Usa el [NovedadesViewModel] COMPARTIDO de la app y lo recarga al entrar y
/// al deslizar hacia abajo: así una carga fallida al arrancar la app (por
/// ejemplo, con el backend todavía despertando) no deja la pestaña vacía.
class NovedadesMovilView extends StatefulWidget {
  const NovedadesMovilView({super.key, required this.modelo});

  final NovedadesViewModel modelo;

  static String get textoVacio => textosActuales.pacSinNovedades;

  @override
  State<NovedadesMovilView> createState() => _NovedadesMovilViewState();
}

class _NovedadesMovilViewState extends State<NovedadesMovilView> {
  @override
  void initState() {
    super.initState();
    // Tras el primer frame: `cargar` notifica a otros oyentes del modelo
    // compartido y no puede hacerlo en plena construcción.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.modelo.cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.modelo,
      builder: (context, _) {
        final modelo = widget.modelo;
        final novedades = modelo.novedades;
        final List<Widget> contenido;
        if (novedades.isEmpty && modelo.cargando) {
          contenido = [
            Padding(
              padding: EdgeInsets.all(AppTheme.espacioLg),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: textosActuales.pacCargandoNovedades,
                ),
              ),
            ),
          ];
        } else if (novedades.isEmpty && modelo.error != null) {
          contenido = [
            EstadoNovedadesMovil(
              texto: modelo.error!,
              onReintentar: modelo.cargar,
            ),
          ];
        } else if (novedades.isEmpty) {
          contenido = [
            EstadoNovedadesMovil(texto: NovedadesMovilView.textoVacio),
          ];
        } else {
          contenido = [
            for (final (i, novedad) in novedades.indexed) ...[
              if (i > 0) const SizedBox(height: AppTheme.espacioMd),
              _TarjetaNovedad(
                key: ValueKey('novedad-movil-${novedad.id}'),
                novedad: novedad,
              ),
            ],
          ];
        }
        return RefreshIndicator(
          onRefresh: modelo.cargar,
          child: ListView(
            primary: false,
            // Deslizar para refrescar también con la lista corta o vacía.
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppTheme.espacioMd,
              AppTheme.espacioMd,
              AppTheme.espacioMd,
              AppTheme.espacioLg,
            ),
            children: contenido,
          ),
        );
      },
    );
  }
}

/// Caja de estado vacío o de error de la cartelera (con «Reintentar» si se
/// pasa [onReintentar]).
class EstadoNovedadesMovil extends StatelessWidget {
  const EstadoNovedadesMovil({
    super.key,
    required this.texto,
    this.onReintentar,
  });

  final String texto;
  final VoidCallback? onReintentar;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTheme.espacioLg),
    decoration: BoxDecoration(
      color: AppTheme.paleta(context).superficie,
      borderRadius: BorderRadius.circular(AppTheme.radio),
      border: Border.all(color: AppTheme.paleta(context).borde),
    ),
    alignment: Alignment.center,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          texto,
          textAlign: TextAlign.center,
          style: AppTheme.estiloConPaleta(
            context,
            AppTheme.textoEstadoVacioMovil,
          ),
        ),
        if (onReintentar != null) ...[
          const SizedBox(height: AppTheme.espacioSm),
          TextButton.icon(
            key: const Key('novedades-movil-reintentar'),
            onPressed: onReintentar,
            icon: const Icon(Icons.refresh),
            label: Text(textosActuales.comunReintentar),
          ),
        ],
      ],
    ),
  );
}

/// Contenido completo de una novedad: fecha, título, imágenes/videos y
/// texto (tarjeta de la pestaña).
class ContenidoNovedadMovil extends StatelessWidget {
  const ContenidoNovedadMovil({super.key, required this.novedad});

  final Anuncio novedad;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        TarjetaConsulta.formatearDiaMes(novedad.fechaPublicacion),
        style: AppTheme.textoFechaNovedadMovil,
      ),
      const SizedBox(height: AppTheme.espacioXs),
      Text(novedad.titulo, style: AppTheme.textoTituloNovedadMovil),
      if (novedad.medios.isNotEmpty) ...[
        const SizedBox(height: AppTheme.espacioSm),
        // La clave evita que un carrusel herede la página de otro.
        CarruselMedios(
          key: ValueKey('carrusel-movil-${novedad.id}'),
          medios: novedad.medios,
        ),
      ],
      if (novedad.texto.isNotEmpty) ...[
        const SizedBox(height: AppTheme.espacioSm),
        Text(novedad.texto),
      ],
    ],
  );
}

class _TarjetaNovedad extends StatelessWidget {
  const _TarjetaNovedad({super.key, required this.novedad});

  final Anuncio novedad;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTheme.espacioMd),
    decoration: BoxDecoration(
      color: AppTheme.paleta(context).superficie,
      borderRadius: BorderRadius.circular(AppTheme.radio),
      border: Border.all(color: AppTheme.paleta(context).borde),
    ),
    child: ContenidoNovedadMovil(novedad: novedad),
  );
}
