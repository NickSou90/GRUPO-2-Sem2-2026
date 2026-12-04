import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/cuenta_repo.dart';
import 'package:medisync/data/repositories/dos_pasos_repo.dart';
import 'package:medisync/data/repositories/perfil_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/datos_perfil.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/l10n/idioma_app.dart';
import 'package:medisync/ui/compartidas/cuenta/marco_cuenta.dart';
import 'package:medisync/ui/compartidas/cuenta/preferencias_view.dart';
import 'package:medisync/ui/compartidas/cuenta/preferencias_view_model.dart';
import 'package:medisync/ui/compartidas/cuenta/seccion_cuenta.dart';
import 'package:medisync/ui/compartidas/cuenta/seguridad_view.dart';
import 'package:medisync/ui/compartidas/perfil/cambiar_password_view.dart';
import 'package:medisync/ui/compartidas/perfil/componentes/seccion_dos_pasos.dart';
import 'package:medisync/ui/componentes/pagina_contenido.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/estilos/tema_inicio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CuentaRepoFake implements CuentaRepo {
  @override
  Future<void> cambiarPassword({
    required String claveActual,
    required String claveNueva,
  }) async {}

  @override
  Future<void> solicitarRecuperacion({required String correo}) =>
      throw UnimplementedError();

  @override
  Future<void> restablecerPassword({
    required String token,
    required String claveNueva,
  }) => throw UnimplementedError();

  @override
  Future<void> activarCuenta({
    required String token,
    required String claveNueva,
  }) => throw UnimplementedError();
}

class _DosPasosRepoFake implements DosPasosRepo {
  @override
  Future<bool> estaActiva() async => false;

  @override
  Future<String> solicitarActivacion({required String clave}) =>
      throw UnimplementedError();

  @override
  Future<void> activar({required String codigo}) => throw UnimplementedError();

  @override
  Future<void> desactivar({required String clave}) =>
      throw UnimplementedError();
}

class _PerfilRepoFake implements PerfilRepo {
  _PerfilRepoFake({this.errorAlGuardar});

  final ApiError? errorAlGuardar;
  bool habilitadas = true;
  final guardados = <(String, bool)>[];

  @override
  Future<DatosPerfil> obtener() async => _perfil();

  DatosPerfil _perfil() => DatosPerfil(
    nombre: 'Ana',
    apellido: 'Prueba',
    email: 'ana@dominio.com',
    notificacionesEmail: habilitadas,
  );

  @override
  Future<DatosPerfil> editar({
    required String usuarioId,
    required String telefono,
    required String domicilio,
    Genero? genero,
  }) => throw UnimplementedError();

  @override
  Future<DatosPerfil> editarNotificacionesEmail({
    required String usuarioId,
    required bool habilitadas,
  }) async {
    guardados.add((usuarioId, habilitadas));
    if (errorAlGuardar != null) throw errorAlGuardar!;
    this.habilitadas = habilitadas;
    return _perfil();
  }
}

SesionActual _sesion(Perfil perfil) => SesionActual()
  ..guardar(
    Sesion(
      tokenAcceso: 'jwt',
      tokenRefresco: null,
      usuarioId: '42',
      correo: 'ana@dominio.com',
      nombreCompleto: 'Ana Prueba',
      perfil: perfil,
    ),
  );

Future<void> _montar(
  WidgetTester tester,
  Widget pantalla, {
  double ancho = 1280,
  TemaInicioController? tema,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final contenido = Scaffold(body: pantalla);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: tema == null
          ? contenido
          : TemaInicioScope(controller: tema, child: contenido),
    ),
  );
  await tester.pumpAndSettle();
}

Widget _seguridad({bool movil = false}) => SeguridadView(
  repositorioCuenta: _CuentaRepoFake(),
  repositorioDosPasos: _DosPasosRepoFake(),
  movil: movil,
);

void main() {
  group('MarcoCuenta', () {
    Widget marco(SeccionCuenta actual, List<SeccionCuenta> elegidas) =>
        MarcoCuenta(
          actual: actual,
          onSeleccionar: elegidas.add,
          child: const Text('contenido'),
        );

    testWidgets('en pantallas anchas la navegación va a la izquierda', (
      tester,
    ) async {
      final elegidas = <SeccionCuenta>[];
      await _montar(tester, marco(SeccionCuenta.perfil, elegidas));

      final opcion = find.byKey(
        MarcoCuenta.claveOpcion(SeccionCuenta.seguridad),
      );
      expect(find.byType(ChoiceChip), findsNothing);
      expect(
        tester.getTopLeft(opcion).dx,
        lessThan(tester.getTopLeft(find.text('contenido')).dx),
      );

      await tester.tap(opcion);
      // La pantalla actual no vuelve a navegar.
      await tester.tap(
        find.byKey(MarcoCuenta.claveOpcion(SeccionCuenta.perfil)),
      );
      expect(elegidas, [SeccionCuenta.seguridad]);
    });

    Future<void> montarAlineado(WidgetTester tester, double ancho) => _montar(
      tester,
      MarcoCuenta(
        actual: SeccionCuenta.perfil,
        onSeleccionar: (_) {},
        child: const PaginaContenido(
          titulo: 'Mi perfil',
          mostrarEncabezado: false,
          child: SizedBox(key: Key('contenido-alineado'), height: 10),
        ),
      ),
      ancho: ancho,
    );

    Finder tarjetaNavegacion() => find.ancestor(
      of: find.byKey(MarcoCuenta.claveOpcion(SeccionCuenta.perfil)),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is SizedBox && widget.width == AppTheme.anchoMenuCuenta,
      ),
    );

    testWidgets('en pantallas anchas el contenido queda centrado como el '
        'resto de la web y la navegación a su izquierda', (tester) async {
      const ancho = 1920.0;
      await montarAlineado(tester, ancho);

      // Bordes del contenido de cualquier PaginaContenido a este ancho.
      const izquierda =
          (ancho - AppTheme.anchoContenido) / 2 + AppTheme.espacioLg;
      const derecha =
          (ancho + AppTheme.anchoContenido) / 2 - AppTheme.espacioLg;
      final contenido = find.byKey(const Key('contenido-alineado'));
      expect(tester.getTopLeft(contenido).dx, izquierda);
      expect(tester.getTopRight(contenido).dx, derecha);
      // La navegación, fuera del centrado y pegada a su izquierda.
      expect(
        tester.getTopRight(tarjetaNavegacion()).dx,
        izquierda - AppTheme.espacioLg,
      );
    });

    testWidgets('si a la izquierda no entra la navegación, el contenido se '
        'corre sin taparla', (tester) async {
      await montarAlineado(tester, 1280);

      final contenido = find.byKey(const Key('contenido-alineado'));
      expect(tester.getTopLeft(tarjetaNavegacion()).dx, AppTheme.espacioLg);
      expect(
        tester.getTopLeft(contenido).dx,
        tester.getTopRight(tarjetaNavegacion()).dx + AppTheme.espacioLg,
      );
      expect(tester.getTopRight(contenido).dx, 1280 - AppTheme.espacioLg);
      expect(tester.takeException(), isNull);
    });

    testWidgets('la tarjeta de la navegación solo enmarca las opciones', (
      tester,
    ) async {
      await _montar(tester, marco(SeccionCuenta.perfil, []));

      final tarjeta = find.ancestor(
        of: find.byKey(MarcoCuenta.claveOpcion(SeccionCuenta.perfil)),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SizedBox && widget.width == AppTheme.anchoMenuCuenta,
        ),
      );
      final ultima = find.byKey(
        MarcoCuenta.claveOpcion(SeccionCuenta.values.last),
      );
      // Termina justo debajo de la última opción (margen interno), no al
      // final de la pantalla.
      expect(
        tester.getBottomLeft(tarjeta).dy,
        tester.getBottomLeft(ultima).dy + AppTheme.espacioSm,
      );
    });

    testWidgets('en pantallas angostas la navegación pasa arriba', (
      tester,
    ) async {
      final elegidas = <SeccionCuenta>[];
      await _montar(
        tester,
        marco(SeccionCuenta.seguridad, elegidas),
        ancho: 320,
      );

      expect(find.byType(ChoiceChip), findsNWidgets(3));
      final seleccionado = tester.widget<ChoiceChip>(
        find.byKey(MarcoCuenta.claveOpcion(SeccionCuenta.seguridad)),
      );
      expect(seleccionado.selected, isTrue);
      expect(
        tester.getTopLeft(find.byType(ChoiceChip).first).dy,
        lessThan(tester.getTopLeft(find.text('contenido')).dy),
      );

      await tester.tap(
        find.byKey(MarcoCuenta.claveOpcion(SeccionCuenta.preferencias)),
      );
      expect(elegidas, [SeccionCuenta.preferencias]);
      expect(tester.takeException(), isNull);
    });
  });

  group('PreferenciasView', () {
    const claveCorreo = Key('campo-perfil-notificaciones-email');

    testWidgets('el paciente guarda los avisos por correo al tocar el '
        'interruptor', (tester) async {
      final sesion = _sesion(Perfil.PACIENTE);
      addTearDown(sesion.dispose);
      final repo = _PerfilRepoFake();
      await _montar(
        tester,
        PreferenciasView(sesion: sesion, repositorioPerfil: repo),
      );

      expect(find.text('Notificaciones'), findsOneWidget);
      expect(tester.widget<Switch>(find.byKey(claveCorreo)).value, isTrue);

      await tester.tap(find.byKey(claveCorreo));
      await tester.pumpAndSettle();
      expect(repo.guardados, [('42', false)]);
      expect(tester.widget<Switch>(find.byKey(claveCorreo)).value, isFalse);
      expect(find.text(PreferenciasViewModel.textoGuardado), findsOneWidget);

      await tester.tap(find.byKey(claveCorreo));
      await tester.pumpAndSettle();
      expect(repo.guardados.last, ('42', true));
      expect(repo.habilitadas, isTrue);
    });

    testWidgets('si el guardado falla vuelve al valor anterior', (
      tester,
    ) async {
      final sesion = _sesion(Perfil.PACIENTE);
      addTearDown(sesion.dispose);
      final repo = _PerfilRepoFake(
        errorAlGuardar: const ErrorServidor('No se pudo guardar.'),
      );
      await _montar(
        tester,
        PreferenciasView(sesion: sesion, repositorioPerfil: repo),
      );

      await tester.tap(find.byKey(claveCorreo));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byKey(claveCorreo)).value, isTrue);
      expect(find.text('No se pudo guardar.'), findsOneWidget);
    });

    for (final rol in [
      Perfil.MEDICO,
      Perfil.FUNCIONARIO,
      Perfil.ADMINISTRADOR,
    ]) {
      testWidgets('no ofrece los avisos por correo a ${rol.name}', (
        tester,
      ) async {
        final sesion = _sesion(rol);
        addTearDown(sesion.dispose);
        await _montar(
          tester,
          PreferenciasView(
            sesion: sesion,
            repositorioPerfil: _PerfilRepoFake(),
          ),
        );
        expect(find.text('Notificaciones'), findsNothing);
        expect(find.byKey(claveCorreo), findsNothing);
        expect(find.byKey(PreferenciasView.claveModoOscuro), findsOneWidget);
      });
    }

    testWidgets('sin controladores, tema e idioma quedan deshabilitados', (
      tester,
    ) async {
      await _montar(tester, const PreferenciasView());

      expect(find.text('Preferencias'), findsOneWidget);
      expect(find.text('Próximamente'), findsNothing);

      // Sin controlador del tema el interruptor no tiene a quién avisar.
      final modoOscuro = tester.widget<Switch>(
        find.byKey(PreferenciasView.claveModoOscuro),
      );
      expect(modoOscuro.value, isFalse);
      expect(modoOscuro.onChanged, isNull);

      expect(find.text('Automático (idioma del dispositivo)'), findsOneWidget);
      final idioma = tester.widget<DropdownButton<PreferenciaIdioma>>(
        find.byType(DropdownButton<PreferenciaIdioma>),
      );
      expect(idioma.onChanged, isNull);
    });

    testWidgets('el interruptor cambia el modo oscuro y lo guarda', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final tema = TemaInicioController();
      addTearDown(tema.dispose);
      await tester.runAsync(tema.cargar);
      await _montar(tester, const PreferenciasView(), tema: tema);

      Switch interruptor() =>
          tester.widget<Switch>(find.byKey(PreferenciasView.claveModoOscuro));
      expect(interruptor().value, isFalse);

      await tester.runAsync(() async {
        await tester.tap(find.byKey(PreferenciasView.claveModoOscuro));
        // Deja terminar el guardado en las preferencias locales.
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(tema.oscuro, isTrue);
      expect(interruptor().value, isTrue);
      final guardadas = await SharedPreferences.getInstance();
      expect(guardadas.getBool(TemaInicioController.clavePreferencia), isTrue);
    });

    testWidgets('en móvil no repite el título de la cabecera', (tester) async {
      await _montar(tester, const PreferenciasView(movil: true), ancho: 360);
      expect(find.text('Preferencias'), findsNothing);
      expect(find.byKey(PreferenciasView.claveModoOscuro), findsOneWidget);
    });
  });

  group('SeguridadView', () {
    testWidgets(
      'reúne el cambio de contraseña y la verificación en dos pasos',
      (tester) async {
        await _montar(tester, _seguridad());

        expect(find.text(SeguridadView.titulo), findsOneWidget);
        expect(find.byType(SeccionDosPasos), findsOneWidget);
        // «Cambiar contraseña» despliega los campos ahí mismo, sin
        // ventana emergente.
        expect(find.byKey(const Key('campo-password-actual')), findsNothing);
        await tester.tap(find.byKey(CambiarPasswordView.claveAbrir));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('campo-password-actual')), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
      },
    );

    testWidgets('en móvil el formulario también está en la pantalla', (
      tester,
    ) async {
      await _montar(tester, _seguridad(movil: true), ancho: 360);

      expect(find.text(SeguridadView.titulo), findsNothing);
      await tester.tap(find.byKey(CambiarPasswordView.claveAbrir));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('campo-password-actual')), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
    });
  });

  for (final ancho in [320.0, 420.0, 768.0, 1280.0]) {
    for (final seccion in SeccionCuenta.values.where(
      (seccion) => seccion != SeccionCuenta.perfil,
    )) {
      testWidgets(
        '${seccion.name} en su marco sin overflow a ${ancho.toInt()}px',
        (tester) async {
          await _montar(
            tester,
            MarcoCuenta(
              actual: seccion,
              onSeleccionar: (_) {},
              child: seccion == SeccionCuenta.preferencias
                  ? PreferenciasView(
                      sesion: _sesion(Perfil.PACIENTE),
                      repositorioPerfil: _PerfilRepoFake(),
                    )
                  : _seguridad(),
            ),
            ancho: ancho,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
