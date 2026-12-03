import 'package:flutter/material.dart';

import '../../../data/repositories/perfil_repo.dart';
import '../../../data/repositories/perfil_repo_http.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/sesion.dart';
import '../../../l10n/idioma_app.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/pagina_contenido.dart';
import '../../estilos/app_theme.dart';
import '../../estilos/tema_inicio.dart';
import '../iniciar_sesion/componentes/banner_error_sesion.dart';
import '../perfil/componentes/preferencia_correo.dart';
import 'preferencias_view_model.dart';
import 'tarjeta_cuenta.dart';

/// «Preferencias» del área de la cuenta (web y móvil).
///
/// - Notificaciones (solo pacientes): los avisos por correo, que se guardan
///   apenas se toca el interruptor.
/// - Apariencia: el modo oscuro, el mismo que se cambia desde el menú de la
///   cuenta ([TemaInicioController]); se guarda en el dispositivo.
/// - Idioma: automático (el del dispositivo), español o inglés
///   ([IdiomaController]); se guarda en el dispositivo.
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
    final textos = context.textos;
    return PaginaContenido(
      titulo: textos.preferenciasTitulo,
      descripcion: textos.preferenciasDescripcion,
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
                TituloTarjetaCuenta(textos.preferenciasApariencia, movil: movil),
                const SizedBox(height: AppTheme.espacioMd),
                _Opcion(
                  icono: Icons.dark_mode_outlined,
                  etiqueta: textos.temaModoOscuro,
                  ayuda: textos.preferenciasModoOscuroAyuda,
                  control: _interruptorModoOscuro(context),
                ),
              ],
            ),
          ),
          SizedBox(height: separacion),
          TarjetaCuenta(
            movil: movil,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TituloTarjetaCuenta(textos.preferenciasIdioma, movil: movil),
                const SizedBox(height: AppTheme.espacioMd),
                _Opcion(
                  icono: Icons.language,
                  etiqueta: textos.preferenciasIdiomaApp,
                  ayuda: textos.preferenciasIdiomaAyuda,
                ),
                const SizedBox(height: AppTheme.espacioMd),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppTheme.anchoFormulario,
                  ),
                  child: _selectorIdioma(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Selector del idioma, atado al [IdiomaController] de la app. Sin
  /// controlador (algunos tests) queda deshabilitado en «Automático».
  Widget _selectorIdioma(BuildContext context) {
    final idioma = IdiomaScope.maybeOf(context);
    Widget selector(PreferenciaIdioma valor) =>
        DropdownButtonFormField<PreferenciaIdioma>(
          key: PreferenciasView.claveIdioma,
          initialValue: valor,
          isExpanded: true,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.translate)),
          items: [
            for (final opcion in PreferenciaIdioma.values)
              DropdownMenuItem(
                value: opcion,
                child: Text(
                  opcion.nombrePropio ?? context.textos.idiomaAutomatico,
                ),
              ),
          ],
          onChanged: idioma == null
              ? null
              : (nueva) => _cambiarIdioma(context, idioma, nueva),
        );
    if (idioma == null) return selector(PreferenciaIdioma.automatico);
    return ListenableBuilder(
      listenable: idioma,
      builder: (context, _) => selector(idioma.preferencia),
    );
  }

  Future<void> _cambiarIdioma(
    BuildContext context,
    IdiomaController idioma,
    PreferenciaIdioma? nueva,
  ) async {
    if (nueva == null) return;
    try {
      await idioma.cambiar(nueva);
    } on Exception {
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.textos.idiomaNoGuardado)),
        );
    }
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
        TituloTarjetaCuenta(
          context.textos.preferenciasNotificaciones,
          movil: widget.movil,
        ),
        const SizedBox(height: AppTheme.espacioMd),
        if (modelo.cargando)
          Padding(
            padding: const EdgeInsets.all(AppTheme.espacioMd),
            child: Center(
              child: CircularProgressIndicator(
                semanticsLabel: context.textos.preferenciasCargando,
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

/// Fila de una opción: ícono, etiqueta, ayuda y, a la derecha, el [control]
/// si lo tiene.
class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.icono,
    required this.etiqueta,
    required this.ayuda,
    this.control,
  });

  final IconData icono;
  final String etiqueta;
  final String ayuda;
  final Widget? control;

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
              Text(etiqueta, style: AppTheme.etiquetaCampo),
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
