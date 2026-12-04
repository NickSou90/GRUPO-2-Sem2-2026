import 'package:flutter/material.dart';

import 'data/services/notificaciones_push.dart';
import 'data/services/sesion_actual.dart';
import 'l10n/idioma_app.dart';
import 'routing/app_router.dart';
import 'ui/componentes/aviso_conexion_servidor.dart';
import 'ui/estilos/app_theme.dart';
import 'ui/estilos/tema_inicio.dart';
import 'ui/compartidas/novedades/novedades_view_model.dart';

class MediSyncApp extends StatefulWidget {
  /// Ubicación inicial del router; `null` → decide por plataforma
  /// (`ubicacionInicialPorPlataforma`): móvil abre en /iniciar-sesion y
  /// web en el portal público. Los tests de flujos web pasan
  /// `RutaApp.inicio.path` explícito.
  const MediSyncApp({super.key, this.ubicacionInicial, this.proveedorPush});

  final String? ubicacionInicial;

  /// Push (FCM) del celular; `null` en la web y en los tests: sin push.
  final ProveedorPush? proveedorPush;

  @override
  State<MediSyncApp> createState() => _MediSyncAppState();
}

class _MediSyncAppState extends State<MediSyncApp> {
  final _sesion = SesionActual();
  final _mensajero = GlobalKey<ScaffoldMessengerState>();
  final _temaInicio = TemaInicioController();
  late final _cargaTemaInicio = _temaInicio.cargar();
  bool _avisoErrorTemaMostrado = false;

  /// Idioma elegido en «Preferencias»; si falla la carga queda en automático.
  final _idioma = IdiomaController();
  late final _cargaIdioma = _idioma.cargar().catchError((Object _) {});

  /// Una sola espera para las dos preferencias del dispositivo.
  late final _cargaPreferencias = Future.wait([_cargaTemaInicio, _cargaIdioma]);

  /// Registra el token de push al iniciar sesión un paciente y lo da de
  /// baja al cerrarla (RF-35). Con la app abierta, el push se muestra como
  /// aviso dentro de la app (Android no lo muestra en ese caso).
  NotificacionesPush? _push;

  /// La sesión alimenta las novedades (CU 1.1 merged): el repo HTTP usa su
  /// token mientras exista; sin sesión el `ApiClient` clasifica el `ErrorSesion`.
  late final _novedades = NovedadesViewModel(sesion: _sesion);
  late final _router = crearAppRouter(
    // El parámetro explícito (tests móviles/web) tiene prioridad; si es
    // `null`, RF-04/RF-27 (web) deciden desde el enlace profundo en `Uri.base`
    // (`/restablecer-password?...` o `/activar-cuenta?...`), y si tampoco hay enlace, el router
    // resuelve por plataforma (`ubicacionInicialPorPlataforma`).
    ubicacionInicial: widget.ubicacionInicial ?? ubicacionDesdeEnlace(Uri.base),
    novedades: _novedades,
    sesion: _sesion,
  );

  @override
  void initState() {
    super.initState();
    final proveedor = widget.proveedorPush;
    if (proveedor != null) {
      _push = NotificacionesPush(
        sesion: _sesion,
        proveedor: proveedor,
        alRecibirEnPrimerPlano: _mostrarPushEnPrimerPlano,
      )..iniciar();
    }
  }

  void _mostrarPushEnPrimerPlano(MensajePush mensaje) {
    final texto = mensaje.cuerpo.isEmpty
        ? mensaje.titulo
        : '${mensaje.titulo}: ${mensaje.cuerpo}';
    _mensajero.currentState?.showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  void dispose() {
    _push?.dispose();
    _router.dispose();
    _novedades.dispose();
    _temaInicio.dispose();
    _idioma.dispose();
    _sesion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_temaInicio, _idioma]),
      builder: (context, _) => MaterialApp.router(
        title: 'MediSync',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: _mensajero,
        theme: AppTheme.claro,
        darkTheme: AppTheme.temaInicio(oscuro: true),
        themeMode: _temaInicio.oscuro ? ThemeMode.dark : ThemeMode.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: _idioma.locale,
        localeListResolutionCallback: resolverIdioma,
        routerConfig: _router,
        // Aviso global mientras el backend se despierta (EstadoServidor).
        builder: (context, child) => FutureBuilder<void>(
          future: _cargaPreferencias,
          builder: (context, estadoTema) {
            if (estadoTema.hasError && !_avisoErrorTemaMostrado) {
              _avisoErrorTemaMostrado = true;
              final aviso = context.textos.temaNoCargado;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _mensajero.currentState?.showSnackBar(
                  SnackBar(content: Text(aviso)),
                );
              });
            }
            return IdiomaScope(
              controller: _idioma,
              child: TemaInicioScope(
                controller: _temaInicio,
                child: IdiomaActual(
                  child: AvisoConexionServidor(
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
