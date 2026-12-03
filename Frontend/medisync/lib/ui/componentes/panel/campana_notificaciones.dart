import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/repositories/notificaciones_repo.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/notificacion.dart';
import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

/// Campana de notificaciones de la barra de los paneles (todos los perfiles).
///
/// Muestra una bolita azul cuando hay notificaciones sin leer; el contador se
/// consulta al montarse y cada [intervaloActualizacion]. Al abrirla carga las
/// más recientes, resalta las que todavía no se habían visto y las marca como
/// leídas (la bolita desaparece).
///
/// Sin sesión ni [repositorio] (tests y demos) no consulta nada: la campana
/// se ve sin bolita y el panel vacío.
class CampanaNotificaciones extends StatefulWidget {
  const CampanaNotificaciones({super.key, this.sesion, this.repositorio});

  static const clave = ValueKey('panel-notificaciones');
  static const claveIndicadorNoLeidas = ValueKey('notificaciones-no-leidas');
  static String get textoTitulo => textosActuales.preferenciasNotificaciones;
  static String get textoVacio => textosActuales.notificacionesVacio;
  static String get textoError => textosActuales.notificacionesError;
  static String get textoErrorBorrar =>
      textosActuales.notificacionesErrorBorrar;
  static String get textoBorrarTodas =>
      textosActuales.notificacionesBorrarTodas;
  static String get textoConfirmarBorrarTodas =>
      textosActuales.notificacionesConfirmarBorrarTodas;
  static String get textoBorrarUna => textosActuales.notificacionesBorrarUna;
  static const claveBorrarTodas = ValueKey('notificaciones-borrar-todas');
  static const claveConfirmarBorrarTodas = ValueKey(
    'notificaciones-confirmar-borrar-todas',
  );
  static ValueKey<String> claveBorrar(int id) =>
      ValueKey('notificacion-borrar-$id');
  static const intervaloActualizacion = Duration(minutes: 1);

  final SesionActual? sesion;

  /// Para tests; si no, el repo HTTP con el JWT de [sesion].
  final NotificacionesRepo? repositorio;

  @override
  State<CampanaNotificaciones> createState() => _CampanaNotificacionesState();
}

class _CampanaNotificacionesState extends State<CampanaNotificaciones> {
  late final NotificacionesRepo? _repositorio =
      widget.repositorio ??
      (widget.sesion?.sesion == null
          ? null
          : NotificacionesRepoHttp(
              ApiClient(tokenProvider: TokenProviderSesion(widget.sesion!)),
            ));

  Timer? _temporizador;
  int _noLeidas = 0;
  List<Notificacion>? _notificaciones;
  bool _cargando = false;
  bool _error = false;

  /// «Borrar todas» pidió confirmación (se confirma en el mismo panel: un
  /// diálogo cerraría el desplegable).
  bool _confirmandoBorrarTodas = false;

  /// Falló un borrado: aviso breve en el panel.
  bool _errorBorrar = false;

  @override
  void initState() {
    super.initState();
    if (_repositorio == null) return;
    _actualizarContador();
    _temporizador = Timer.periodic(
      CampanaNotificaciones.intervaloActualizacion,
      (_) => _actualizarContador(),
    );
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }

  Future<void> _actualizarContador() async {
    final repositorio = _repositorio;
    if (repositorio == null) return;
    try {
      final cantidad = await repositorio.contarNoLeidas();
      if (mounted && cantidad != _noLeidas) {
        setState(() => _noLeidas = cantidad);
      }
    } catch (_) {
      // Sin contador: la campana queda como estaba.
    }
  }

  /// Al abrir: carga las notificaciones y, si había sin leer, las marca.
  Future<void> _cargar() async {
    final repositorio = _repositorio;
    if (repositorio == null) {
      setState(() => _notificaciones = const []);
      return;
    }
    setState(() {
      _cargando = true;
      _error = false;
      _errorBorrar = false;
      _confirmandoBorrarTodas = false;
    });
    try {
      final notificaciones = await repositorio.listar();
      if (!mounted) return;
      setState(() {
        _notificaciones = notificaciones;
        _cargando = false;
      });
      if (notificaciones.any((n) => !n.leida) || _noLeidas > 0) {
        await repositorio.marcarLeidas();
        if (mounted) setState(() => _noLeidas = 0);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = true;
        });
      }
    }
  }

  /// Borra una de la bandeja: desaparece enseguida y, si el backend falla,
  /// vuelve a su lugar con un aviso.
  Future<void> _borrar(Notificacion notificacion) async {
    final repositorio = _repositorio;
    final lista = _notificaciones;
    if (repositorio == null || lista == null) return;
    final indice = lista.indexOf(notificacion);
    if (indice < 0) return;
    setState(() {
      _notificaciones = [...lista]..removeAt(indice);
      _errorBorrar = false;
    });
    try {
      await repositorio.eliminar(notificacion.id);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        final actual = [...?_notificaciones];
        actual.insert(indice.clamp(0, actual.length), notificacion);
        _notificaciones = actual;
        _errorBorrar = true;
      });
    }
  }

  /// Borra todas de la bandeja (ya confirmado); si falla, las conserva.
  Future<void> _borrarTodas() async {
    final repositorio = _repositorio;
    final lista = _notificaciones;
    if (repositorio == null || lista == null) return;
    setState(() {
      _notificaciones = const [];
      _confirmandoBorrarTodas = false;
      _errorBorrar = false;
    });
    try {
      await repositorio.eliminarTodas();
      if (mounted) setState(() => _noLeidas = 0);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _notificaciones = lista;
        _errorBorrar = true;
      });
    }
  }

  /// Cabecera: título y «Borrar todas»; al pedirlo, la confirmación va en
  /// una franja propia debajo (con lugar para el texto en dos líneas).
  Widget _cabecera() {
    final esquema = Theme.of(context).colorScheme;
    final puedeBorrar =
        _repositorio != null && (_notificaciones?.isNotEmpty ?? false);
    final titulo = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.espacioMd,
        AppTheme.espacioXs,
        AppTheme.espacioXs,
        AppTheme.espacioXs,
      ),
      child: SizedBox(
        // Mismo alto con o sin el botón.
        height: kMinInteractiveDimension,
        child: Row(
          children: [
            Expanded(
              child: Text(
                CampanaNotificaciones.textoTitulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.tituloPanelNotificaciones,
              ),
            ),
            if (puedeBorrar && !_confirmandoBorrarTodas)
              TextButton(
                key: CampanaNotificaciones.claveBorrarTodas,
                onPressed: () => setState(() => _confirmandoBorrarTodas = true),
                child: Text(CampanaNotificaciones.textoBorrarTodas),
              ),
          ],
        ),
      ),
    );
    if (!puedeBorrar || !_confirmandoBorrarTodas) return titulo;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        titulo,
        Container(
          color: esquema.errorContainer,
          padding: const EdgeInsets.fromLTRB(
            AppTheme.espacioMd,
            AppTheme.espacioXs,
            AppTheme.espacioXs,
            AppTheme.espacioXs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  CampanaNotificaciones.textoConfirmarBorrarTodas,
                  style: AppTheme.mensajeNotificacion.copyWith(
                    color: esquema.onErrorContainer,
                  ),
                ),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _confirmandoBorrarTodas = false),
                child: Text(context.textos.comunCancelar),
              ),
              TextButton(
                key: CampanaNotificaciones.claveConfirmarBorrarTodas,
                onPressed: _borrarTodas,
                style: TextButton.styleFrom(
                  foregroundColor: esquema.onErrorContainer,
                ),
                child: Text(context.textos.comunBorrar),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _icono() {
    final hayNoLeidas = _noLeidas > 0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
         Icon(
          Icons.notifications_none_outlined,
          size: AppTheme.iconoTamanoCampana,
          color: AppTheme.paleta(context).texto,
        ),
        if (hayNoLeidas)
          Positioned(
            top: 1,
            right: 1,
            child: Container(
              key: CampanaNotificaciones.claveIndicadorNoLeidas,
              width: AppTheme.ladoIndicadorNoLeidas,
              height: AppTheme.ladoIndicadorNoLeidas,
              decoration: BoxDecoration(
                color: AppTheme.paleta(context).primario,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.paleta(context).superficie,
                  width: AppTheme.grosorAnilloIndicadorNoLeidas,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _panel() {
    final notificaciones = _notificaciones;
    final esquema = Theme.of(context).colorScheme;
    final Widget cuerpo;
    if (_cargando || (notificaciones == null && !_error)) {
      cuerpo = const Padding(
        padding: EdgeInsets.all(AppTheme.espacioLg),
        child: Center(
          child: SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    } else if (_error) {
      cuerpo = Padding(
        padding: const EdgeInsets.all(AppTheme.espacioMd),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              CampanaNotificaciones.textoError,
              textAlign: TextAlign.center,
              style: AppTheme.mensajeNotificacion,
            ),
            const SizedBox(height: AppTheme.espacioSm),
            TextButton(
              onPressed: _cargar,
              child: Text(context.textos.comunReintentar),
            ),
          ],
        ),
      );
    } else if (notificaciones!.isEmpty) {
      cuerpo = Padding(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: Text(
          CampanaNotificaciones.textoVacio,
          textAlign: TextAlign.center,
          style: AppTheme.mensajeNotificacion,
        ),
      );
    } else {
      cuerpo = Flexible(
        // El menú ya tiene su propio scroll con el PrimaryScrollController:
        // esta lista usa uno propio para no chocar con él.
        child: SingleChildScrollView(
          primary: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < notificaciones.length; i++) ...[
                if (i > 0)  Divider(height: 1, color: AppTheme.paleta(context).borde),
                _ItemNotificacion(
                  key: ValueKey(notificaciones[i].id),
                  notificacion: notificaciones[i],
                  onBorrar: _repositorio == null
                      ? null
                      : () => _borrar(notificaciones[i]),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AppTheme.anchoPanelNotificaciones,
        maxHeight: AppTheme.altoMaximoPanelNotificaciones,
      ),
      child: SizedBox(
        width: AppTheme.anchoPanelNotificaciones,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cabecera(),
             Divider(height: 1, color: AppTheme.paleta(context).borde),
            if (_errorBorrar)
              Container(
                color: esquema.errorContainer,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.espacioMd,
                  vertical: AppTheme.espacioSm,
                ),
                child: Text(
                  CampanaNotificaciones.textoErrorBorrar,
                  style: AppTheme.textoErrorNotificacion.copyWith(
                    color: esquema.onErrorContainer,
                  ),
                ),
              ),
            cuerpo,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final etiqueta = _noLeidas > 0
        ? context.textos.notificacionesSinLeer(
            CampanaNotificaciones.textoTitulo,
            _noLeidas,
          )
        : CampanaNotificaciones.textoTitulo;
    return MenuAnchor(
      alignmentOffset: const Offset(0, AppTheme.espacioXs),
      onOpen: _cargar,
      menuChildren: [_panel()],
      builder: (context, controlador, _) => Semantics(
        label: etiqueta,
        button: true,
        excludeSemantics: true,
        child: IconButton(
          key: CampanaNotificaciones.clave,
          tooltip: CampanaNotificaciones.textoTitulo,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(
            width: AppTheme.ladoBotonCampana,
            height: AppTheme.ladoBotonCampana,
          ),
          onPressed: () =>
              controlador.isOpen ? controlador.close() : controlador.open(),
          icon: _icono(),
        ),
      ),
    );
  }
}

class _ItemNotificacion extends StatelessWidget {
  const _ItemNotificacion({
    super.key,
    required this.notificacion,
    required this.onBorrar,
  });

  final Notificacion notificacion;

  /// Borra la notificación de la bandeja; `null` sin backend (demo).
  final VoidCallback? onBorrar;

  static String _dosDigitos(int valor) => valor.toString().padLeft(2, '0');

  static String _fecha(DateTime fecha) =>
      '${_dosDigitos(fecha.day)}/${_dosDigitos(fecha.month)}/${fecha.year} '
      '${_dosDigitos(fecha.hour)}:${_dosDigitos(fecha.minute)}';

  @override
  Widget build(BuildContext context) {
    final nueva = !notificacion.leida;
    final borrar = onBorrar;
    return Container(
      color: nueva ? AppTheme.fondoNotificacionNoLeida : null,
      padding: const EdgeInsets.fromLTRB(
        AppTheme.espacioMd,
        AppTheme.espacioSm + AppTheme.espacioXs,
        AppTheme.espacioXs,
        AppTheme.espacioSm + AppTheme.espacioXs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(notificacion.titulo, style: AppTheme.tituloNotificacion),
                const SizedBox(height: AppTheme.espacioXs),
                Text(notificacion.mensaje, style: AppTheme.mensajeNotificacion),
                const SizedBox(height: AppTheme.espacioXs),
                Text(
                  _fecha(notificacion.fecha),
                  style: AppTheme.fechaNotificacion,
                ),
              ],
            ),
          ),
          if (nueva) ...[
            const SizedBox(width: AppTheme.espacioSm),
            Container(
              margin: const EdgeInsets.only(top: AppTheme.espacioXs),
              width: AppTheme.ladoIndicadorNoLeidas - 2,
              height: AppTheme.ladoIndicadorNoLeidas - 2,
              decoration:  BoxDecoration(
                color: AppTheme.paleta(context).primario,
                shape: BoxShape.circle,
              ),
            ),
          ],
          if (borrar != null)
            IconButton(
              key: CampanaNotificaciones.claveBorrar(notificacion.id),
              tooltip: CampanaNotificaciones.textoBorrarUna,
              onPressed: borrar,
              visualDensity: VisualDensity.compact,
              icon:  Icon(
                Icons.close,
                size: AppTheme.iconoTamanoBorrarNotificacion,
                color: AppTheme.paleta(context).textoSecundario,
              ),
            )
          else
            const SizedBox(width: AppTheme.espacioSm + AppTheme.espacioXs),
        ],
      ),
    );
  }
}
