import 'package:flutter/material.dart';

import '../../componentes/escala_proporcional.dart';
import '../../componentes/panel/fondo_panel.dart';
import '../../estilos/app_theme.dart';
import '../componentes/navbar_publica.dart';
import 'lista_novedades.dart';
import 'novedades_view_model.dart';
import '../../../l10n/idioma_app.dart';

/// Página pública de novedades (antes de iniciar sesión): todas las
/// novedades de la institución completas (imágenes, videos y texto).
///
/// Usa la misma barra que el inicio, con «Novedades» marcada. La navegación
/// la resuelve el router con [onSeleccionar] y [onContacto].
class NovedadesPublicasView extends StatelessWidget {
  const NovedadesPublicasView({
    super.key,
    this.modelo,
    this.onSeleccionar,
    this.onContacto,
  });

  static String get titulo => textosActuales.novedadesTitulo;
  static String get subtitulo => textosActuales.novedadesSubtitulo;

  final NovedadesViewModel? modelo;
  final ValueChanged<SeccionPublica>? onSeleccionar;
  final VoidCallback? onContacto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    // Misma escala que el inicio: la barra se ve idéntica en ambas páginas.
    return EscalaProporcional(
      anchoDiseno: AppTheme.anchoDisenoPublico,
      escalaMaxima: AppTheme.escalaMaximaPublica,
      child: Theme(
        data: AppTheme.temaInicio(
          oscuro: tema.brightness == Brightness.dark,
          publico: true,
        ),
        child: Scaffold(
          appBar: NavbarPublica(
            seccionActual: SeccionPublica.novedades,
            onSeleccionar: onSeleccionar,
            onContacto: onContacto,
          ),
          body: FondoPunteado(
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppTheme.anchoContenido,
                  ),
                  child: ListView(
                    padding: const EdgeInsets.all(AppTheme.espacioLg),
                    children: [
                      Text(titulo, style: tema.textTheme.headlineLarge),
                      const SizedBox(height: AppTheme.espacioSm),
                      Text(subtitulo, style: tema.textTheme.bodyLarge),
                      const SizedBox(height: AppTheme.espacioLg),
                      ListaNovedades(modelo: modelo),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
