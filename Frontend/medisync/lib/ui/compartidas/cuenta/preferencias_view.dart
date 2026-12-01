import 'package:flutter/material.dart';

import '../../../data/repositories/perfil_repo.dart';
import '../../../data/repositories/perfil_repo_http.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/sesion.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/pagina_contenido.dart';
import '../../estilos/app_theme.dart';
import '../../estilos/tema_inicio.dart';
import '../iniciar_sesion/componentes/banner_error_sesion.dart';
import '../perfil/componentes/preferencia_correo.dart';
import 'preferencias_view_model.dart';
import 'tarjeta_cuenta.dart';

/// Idiomas que ofrecerá la aplicación.
enum IdiomaApp {
  espanol('Español'),
  ingles('English');

  const IdiomaApp(this.texto);

  final String texto;
}

/// «Preferencias» del área de la cuenta (web y móvil).
///
/// - Notificaciones (solo pacientes): los avisos por correo, que se guardan
///   apenas se toca el interruptor.
/// - Apariencia: el modo oscuro, el mismo que se cambia desde el menú de la
///   cuenta ([TemaInicioController]); se guarda en el dispositivo.
/// - Idioma: por ahora es un placeholder, con la opción deshabilitada y
///   marcada como «Próximamente», hasta que se implemente el inglés.
///
/// El repo inyectado es para tests; si no, se usa el HTTP real con el JWT de
/// [sesion].
class PreferenciasView extends StatefulWidget {
  const PreferenciasView({
    super.key,
    this.sesion,
    this.repositorioPerfil,
    this.movil = false,
  });

  static const titulo = 'Preferencias';
  static const descripcion =
      'Elige qué avisos recibes, cómo se ve la aplicación y en qué idioma se '
      'muestra.';
  static const textoProximamente = 'Próximamente';
  static const avisoProximamente =
      'El cambio de idioma todavía no está disponible. Lo habilitaremos en '
      'una próxima versión.';

  static const claveModoOscuro = Key('preferencias-modo-oscuro');
  static const claveIdioma = Key('preferencias-idioma');

  final SesionActual? sesion;
  final PerfilRepo? repositorioPerfil;

  /// En móvil el título vive en la cabecera del shell y las tarjetas usan
  /// el estilo móvil.
  final bool movil;

  @override
  State<PreferenciasView> createState() => _PreferenciasViewState();
}

class _PreferenciasViewState extends State<PreferenciasView> {
  /// Los avisos por correo solo existen para pacientes.
  late final bool _esPaciente =
      widget.sesion?.sesion?.perfil == Perfil.PACIENTE;

  late final PreferenciasViewModel? _modelo = _esPaciente
      ? PreferenciasViewModel(
          repositorio:
              widget.repositorioPerfil ??
              PerfilRepoHttp(
                api: ApiClient(
                  tokenProvider: TokenProviderSesion(widget.sesion!),
                ),
              ),
          usuarioId: widget.sesion?.sesion?.usuarioId,
        )
      : null;

  @override
  void initState() {
    super.initState();
    _modelo?.cargar();
  }

  @override
  void dispose() {
    _modelo?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final movil = widget.movil;
    final separacion = movil ? AppTheme.espacioMd : AppTheme.espacioLg;
    return PaginaContenido(
      titulo: PreferenciasView.titulo,
      descripcion: PreferenciasView.descripcion,
      mostrarEncabezado: !movil,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_modelo case final modelo?) ...[
            TarjetaCuenta(
              movil: movil,
              child: ListenableBuilder(
                listenable: modelo,
                builder: (context, _) => _notificaciones(modelo),
              ),
            ),
            SizedBox(height: separacion),
          ],
          TarjetaCuenta(
            movil: movil,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TituloTarjetaCuenta('Apariencia', movil: movil),
                const SizedBox(height: AppTheme.espacioMd),
                _Opcion(
                  icono: Icons.dark_mode_outlined,
                  etiqueta: 'Modo oscuro',
                  ayuda:
                      'Muestra la aplicación con colores oscuros, más '
                      'cómodos con poca luz.',
                  proximamente: false,
                  control: _interruptorModoOscuro(context),
                ),
              ],
            ),
          ),
          SizedBox(height: separacion),
          const BannerMensaje(
            tipo: TipoBanner.informacion,
            texto: PreferenciasView.avisoProximamente,
          ),
          SizedBox(height: separacion),
          TarjetaCuenta(
            movil: movil,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TituloTarjetaCuenta('Idioma', movil: movil),
                const SizedBox(height: AppTheme.espacioMd),
                const _Opcion(
                  icono: Icons.language,
                  etiqueta: 'Idioma de la aplicación',
                  ayuda: 'Textos de menús, pantallas y avisos.',
                ),
                const SizedBox(height: AppTheme.espacioMd),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppTheme.anchoFormulario,
                  ),
                  child: DropdownButtonFormField<IdiomaApp>(
                    key: PreferenciasView.claveIdioma,
                    initialValue: IdiomaApp.espanol,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.translate),
                    ),
                    items: [
                      for (final idioma in IdiomaApp.values)
                        DropdownMenuItem(
                          value: idioma,
                          child: Text(idioma.texto),
                        ),
                    ],
                    onChanged: null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Interruptor del modo oscuro, atado al mismo controlador que el menú de
  /// la cuenta. Sin controlador (algunos tests) queda deshabilitado.
  Widget _interruptorModoOscuro(BuildContext context) {
    final tema = TemaInicioScope.maybeOf(context);
    if (tema == null) {
      return const Switch(
        key: PreferenciasView.claveModoOscuro,
        value: false,
        onChanged: null,
      );
    }
    return ListenableBuilder(
      listenable: tema,
      builder: (context, _) => Switch(
        key: PreferenciasView.claveModoOscuro,
        value: tema.oscuro,
        onChanged: (_) => SelectorTemaInicio.alternarConAviso(context, tema),
      ),
    );
  }

  Widget _notificaciones(PreferenciasViewModel modelo) {
    final habilitadas = modelo.notificacionesEmail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloTarjetaCuenta('Notificaciones', movil: widget.movil),
        const SizedBox(height: AppTheme.espacioMd),
        if (modelo.cargando)
          const Padding(
            padding: EdgeInsets.all(AppTheme.espacioMd),
            child: Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Cargando preferencias',
              ),
            ),
          )
        else if (habilitadas != null)
          PreferenciaCorreo(
            habilitada: habilitadas,
            editando: true,
            onChanged: modelo.guardando
                ? null
                : modelo.cambiarNotificacionesEmail,
          ),
        if (modelo.error case final error?) ...[
          const SizedBox(height: AppTheme.espacioMd),
          BannerErrorSesion(mensaje: error),
        ],
        if (modelo.exito case final exito?) ...[
          const SizedBox(height: AppTheme.espacioMd),
          BannerMensaje(tipo: TipoBanner.exito, texto: exito),
        ],
      ],
    );
  }
}

/// Fila de una opción: ícono, etiqueta (con la marca «Próximamente» si la
/// opción todavía no está disponible), ayuda y, a la derecha, el [control]
/// si lo tiene.
class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.icono,
    required this.etiqueta,
    required this.ayuda,
    this.control,
    this.proximamente = true,
  });

  final IconData icono;
  final String etiqueta;
  final String ayuda;
  final Widget? control;
  final bool proximamente;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, color: AppTheme.paleta(context).textoAtenuado),
        const SizedBox(width: AppTheme.espacioSm + AppTheme.espacioXs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppTheme.espacioSm,
                runSpacing: AppTheme.espacioXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(etiqueta, style: AppTheme.etiquetaCampo),
                  if (proximamente) const _MarcaProximamente(),
                ],
              ),
              const SizedBox(height: AppTheme.espacioXs),
              Text(ayuda, style: AppTheme.textoAyudaCampo),
            ],
          ),
        ),
        if (control case final control?) ...[
          const SizedBox(width: AppTheme.espacioSm),
          control,
        ],
      ],
    );
  }
}

class _MarcaProximamente extends StatelessWidget {
  const _MarcaProximamente();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppTheme.espacioSm,
      vertical: AppTheme.espacioXs / 2,
    ),
    decoration: BoxDecoration(
      color: AppTheme.paleta(context).primarioSuave,
      borderRadius: BorderRadius.circular(AppTheme.radioPildora),
    ),
    child: Text(
      PreferenciasView.textoProximamente,
      style: AppTheme.etiquetaOpcional.copyWith(color: AppTheme.paleta(context).primario),
    ),
  );
}
