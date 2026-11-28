import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/repositories/sesion_repo.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/escala_proporcional.dart';
import '../../componentes/panel/fondo_panel.dart';
import '../../estilos/app_theme.dart';
import '../componentes/navbar_publica.dart';
import '../iniciar_sesion/iniciar_sesion_view.dart';
import '../novedades/grilla_novedades.dart';
import '../novedades/novedades_view_model.dart';
import '../../estilos/tema_inicio.dart';
import 'textos_inicio.dart';

/// Pantalla pública (antes de iniciar sesión): hero con la presentación del
/// sistema y el inicio de sesión embebido, y debajo las últimas novedades.
class InicioView extends StatefulWidget {
  const InicioView({
    super.key,
    this.novedades,
    this.sesion,
    this.repositorioSesion,
    this.onNovedades,
    this.onContacto,
  });

  final NovedadesViewModel? novedades;

  /// CU 1.1: sesión del app entregada al inicio de sesión embebido (§7.5);
  /// `null` en tests/demos.
  final SesionActual? sesion;

  /// Inyección para tests (fake); por defecto el login usa el backend HTTP.
  final SesionRepo? repositorioSesion;

  /// Enlace «Novedades» de la barra; el router abre `/novedades`. Sin
  /// valor (tests, demos), baja a la sección «Últimas Novedades».
  final VoidCallback? onNovedades;

  /// Píldora «Contacto» de la barra; el router abre `/contacto`.
  final VoidCallback? onContacto;

  @override
  State<InicioView> createState() => _InicioViewState();
}

class _InicioViewState extends State<InicioView> {
  final _desplazamiento = ScrollController();
  final _claveNovedades = GlobalKey();

  @override
  void dispose() {
    _desplazamiento.dispose();
    super.dispose();
  }

  void _irA(SeccionPublica seccion) {
    switch (seccion) {
      case SeccionPublica.inicio:
        _desplazamiento.animateTo(
          0,
          duration: AppTheme.duracionDesplazamientoSeccion,
          curve: Curves.easeInOut,
        );
      case SeccionPublica.novedades:
        final abrirNovedades = widget.onNovedades;
        if (abrirNovedades != null) {
          abrirNovedades();
          return;
        }
        final destino = _claveNovedades.currentContext;
        if (destino == null) return;
        Scrollable.ensureVisible(
          destino,
          duration: AppTheme.duracionDesplazamientoSeccion,
          curve: Curves.easeInOut,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    // En pantallas más anchas que el diseño la página se amplía entera, así
    // se ve con las mismas proporciones del mockup en cualquier resolución.
    return TemaInicioLocal(
      publico: true,
      child: EscalaProporcional(
        anchoDiseno: AppTheme.anchoDisenoPublico,
        escalaMaxima: AppTheme.escalaMaximaPublica,
        child: Builder(
          builder: (context) => Scaffold(
            backgroundColor: AppTheme.paleta(context).superficie,
            appBar: NavbarPublica(
              onSeleccionar: _irA,
              onContacto: widget.onContacto,
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                controller: _desplazamiento,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Hero(
                      login: IniciarSesionView(
                        embebida: true,
                        sesion: widget.sesion,
                        repositorio: widget.repositorioSesion,
                      ),
                    ),
                    _SeccionNovedades(
                      key: _claveNovedades,
                      modelo: widget.novedades,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Franja superior: descriptores, título y descripción a la izquierda y la
/// tarjeta de login a la derecha. En pantallas angostas se apila en columna.
class _Hero extends StatelessWidget {
  const _Hero({required this.login});

  final Widget login;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ancho = constraints.maxWidth;
        final dosColumnas = ancho >= AppTheme.anchoHeroDosColumnas;
        final margen = ancho < AppTheme.anchoTarjetaCompacta
            ? AppTheme.espacioMd
            : AppTheme.espacioLg;
        final presentacion = _Presentacion(compacta: !dosColumnas);

        // El bloque azul arranca al 60% de la ventana y llega hasta el borde
        // derecho; en ventanas angostas, donde la tarjeta de login queda más
        // a la izquierda, arranca un poco antes que ella para seguir detrás.
        final contenido = AppTheme.anchoContenidoPublico(ancho);
        final bordeTarjeta =
            (ancho - contenido) / 2 +
            contenido -
            margen -
            AppTheme.anchoTarjetaLoginHero;
        final inicioBloque = math.min(
          ancho * AppTheme.inicioDecorativoHero,
          bordeTarjeta - AppTheme.asomaDecorativoHero,
        );
        final paleta = AppTheme.paleta(context);

        return ColoredBox(
          color: paleta.fondo,
          child: Stack(
            children: [
              if (dosColumnas)
                Positioned(
                  top: 0,
                  right: 0,
                  bottom: 0,
                  left: inicioBloque,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: paleta.fondoHero,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(
                          AppTheme.radioDecorativoHero,
                        ),
                      ),
                    ),
                  ),
                ),
              Center(
                child: SizedBox(
                  width: contenido,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: margen,
                      vertical: dosColumnas ? AppTheme.espacioXl : margen,
                    ),
                    child: dosColumnas
                        ? Row(
                            children: [
                              // El texto se limita para que el título quede
                              // en dos líneas; el resto es aire hasta la
                              // tarjeta de login.
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth:
                                          AppTheme.anchoMaximoPresentacionHero,
                                    ),
                                    child: presentacion,
                                  ),
                                ),
                              ),
                              const SizedBox(
                                width: AppTheme.separacionMinimaHeroLogin,
                              ),
                              SizedBox(
                                width: AppTheme.anchoTarjetaLoginHero,
                                child: login,
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              presentacion,
                              const SizedBox(height: AppTheme.espacioLg),
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: AppTheme.anchoFormulario,
                                  ),
                                  child: login,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Presentacion extends StatelessWidget {
  const _Presentacion({required this.compacta});

  final bool compacta;

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: const SelectorTemaInicio(),
        ),
        const SizedBox(height: AppTheme.espacioSm),
        Wrap(
          spacing: AppTheme.espacioSm,
          runSpacing: AppTheme.espacioSm,
          children: [
            for (final (icono, texto) in TextosInicio.descriptores)
              _Descriptor(icono: icono, texto: texto),
          ],
        ),
        const SizedBox(height: AppTheme.espacioMd),
        Text(
          TextosInicio.titulo,
          style: (compacta ? AppTheme.tituloHeroCompacto : AppTheme.tituloHero)
              .copyWith(color: paleta.texto),
        ),
        const SizedBox(height: AppTheme.espacioMd),
        Text(
          TextosInicio.descripcion,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }
}

/// Píldora informativa del hero: describe una función del sistema. NO es un
/// botón (sin gesto ni foco).
class _Descriptor extends StatelessWidget {
  const _Descriptor({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioSm + AppTheme.espacioXs,
        vertical: AppTheme.espacioXs + 2,
      ),
      decoration: BoxDecoration(
        color: paleta.acentoPublicoSuave,
        borderRadius: BorderRadius.circular(AppTheme.radioPildora),
        border: Border.all(color: paleta.acentoPublico),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icono,
            size: AppTheme.iconoTamanoChipHero,
            color: paleta.acentoPublicoOscuro,
          ),
          const SizedBox(width: AppTheme.espacioXs + 2),
          Flexible(
            child: Text(
              texto,
              style: AppTheme.textoChipHero.copyWith(color: paleta.texto),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// El inicio solo muestra las últimas novedades; el listado completo está
/// en la página «Novedades».
const cantidadNovedadesInicio = 4;

class _SeccionNovedades extends StatelessWidget {
  const _SeccionNovedades({super.key, this.modelo});

  final NovedadesViewModel? modelo;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final paleta = AppTheme.paleta(context);
        final margen = constraints.maxWidth < AppTheme.anchoTarjetaCompacta
            ? AppTheme.espacioMd
            : AppTheme.espacioLg;
        // Fondo punteado de borde a borde, como el de los paneles.
        return CustomPaint(
          painter: PuntosFondo(color: paleta.puntoFondo),
          child: Center(
            child: SizedBox(
              width: AppTheme.anchoContenidoPublico(constraints.maxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  margen,
                  AppTheme.espacioXl,
                  margen,
                  AppTheme.espacioLg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      TextosInicio.antetituloNovedades,
                      style: AppTheme.antetituloSeccion.copyWith(
                        color: paleta.acentoPublicoOscuro,
                      ),
                    ),
                    const SizedBox(height: AppTheme.espacioXs),
                    Text(
                      TextosInicio.tituloNovedades,
                      style: AppTheme.tituloPagina.copyWith(color: paleta.texto),
                    ),
                    const SizedBox(height: AppTheme.espacioLg),
                    GrillaNovedades(
                      modelo: modelo,
                      limite: cantidadNovedadesInicio,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
