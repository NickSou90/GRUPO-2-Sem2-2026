import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/cuenta_repo.dart';
import 'package:medisync/data/repositories/foto_perfil_repo.dart';
import 'package:medisync/data/repositories/perfil_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/datos_perfil.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/ui/compartidas/perfil/cambiar_password_view.dart';
import 'package:medisync/ui/compartidas/perfil/componentes/foto_perfil_editable.dart';
import 'package:medisync/ui/compartidas/perfil/perfil_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/perfil/perfil_movil_view.dart';

import '../../../../support/foto_perfil_repo_fake.dart';

const _perfilInicial = DatosPerfil(
  nombre: 'Ana',
  apellido: 'Prueba',
  email: 'ana@dominio.com',
  telefono: '099111222',
  domicilio: 'Calle 1',
  genero: Genero.FEMENINO,
  notificacionesEmail: true,
);

class _PerfilRepoFake implements PerfilRepo {
  _PerfilRepoFake({this.errorAlObtener, this.errorAlEditar});

  ApiError? errorAlObtener;
  final ApiError? errorAlEditar;
  final ediciones = <(String, String, String, Genero?)>[];
  DatosPerfil actual = _perfilInicial;
  bool? ultimaPreferencia;

  @override
  Future<DatosPerfil> obtener() async {
    if (errorAlObtener != null) throw errorAlObtener!;
    return actual;
  }

  @override
  Future<DatosPerfil> editar({
    required String usuarioId,
    required String telefono,
    required String domicilio,
    Genero? genero,
    bool? notificacionesEmail,
  }) async {
    ediciones.add((usuarioId, telefono, domicilio, genero));
    ultimaPreferencia = notificacionesEmail;
    if (errorAlEditar != null) throw errorAlEditar!;
    actual = DatosPerfil(
      nombre: actual.nombre,
      apellido: actual.apellido,
      email: actual.email,
      telefono: telefono,
      domicilio: domicilio,
      genero: genero ?? actual.genero,
      notificacionesEmail: notificacionesEmail ?? actual.notificacionesEmail,
    );
    return actual;
  }
}

class _CuentaRepoFake implements CuentaRepo {
  _CuentaRepoFake({this.error});

  final ApiError? error;
  final cambios = <(String, String)>[];

  @override
  Future<void> cambiarPassword({
    required String claveActual,
    required String claveNueva,
  }) async {
    cambios.add((claveActual, claveNueva));
    if (error != null) throw error!;
  }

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

SesionActual _sesion() => SesionActual()
  ..guardar(
    const Sesion(
      tokenAcceso: 'jwt',
      tokenRefresco: null,
      usuarioId: '42',
      correo: 'ana@dominio.com',
      nombreCompleto: 'Ana Prueba',
      perfil: Perfil.PACIENTE,
    ),
  );

Future<void> _montar(
  WidgetTester tester, {
  required PerfilRepo perfil,
  double ancho = 390,
  FotoPerfilRepo? foto,
  SeleccionarFotoPerfil? seleccionar,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        body: PerfilMovilView(
          sesion: _sesion(),
          repositorioPerfil: perfil,
          repositorioFoto: foto ?? FotoPerfilRepoFake(),
          seleccionarFoto: seleccionar ?? () async => null,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Monta un botón que abre la hoja de RF-03 (la abre el menú del avatar de
/// la cabecera; acá se prueba la hoja sola).
Future<void> _montarHojaPassword(WidgetTester tester, CuentaRepo cuenta) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            key: const Key('abrir-hoja-password'),
            onPressed: () async {
              final cambiada = await mostrarCambiarPasswordMovil(
                context,
                repositorio: cuenta,
              );
              if (cambiada && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text(textoPasswordActualizada)),
                );
              }
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('abrir-hoja-password')));
  await tester.pumpAndSettle();
}

Finder _campo(String clave) => find.descendant(
  of: find.byKey(Key(clave)),
  matching: find.byType(EditableText),
);

Future<void> _tocar(WidgetTester tester, Finder objetivo) async {
  await tester.ensureVisible(objetivo);
  await tester.pumpAndSettle();
  await tester.tap(objetivo);
  await tester.pumpAndSettle();
}

void main() {
  for (final ancho in [320.0, 430.0]) {
    testWidgets('guarda y recupera la preferencia de correo ($ancho px)', (
      tester,
    ) async {
      final repo = _PerfilRepoFake();
      const clave = Key('campo-perfil-notificaciones-email');
      await _montar(tester, perfil: repo, ancho: ancho);
      expect(tester.widget<Switch>(find.byKey(clave)).value, isTrue);
      expect(tester.widget<Switch>(find.byKey(clave)).onChanged, isNull);
      expect(find.text('Activadas'), findsNothing);
      expect(find.text('Desactivadas'), findsNothing);
      await _tocar(tester, find.byKey(clave));
      expect(tester.widget<Switch>(find.byKey(clave)).value, isTrue);
      expect(repo.ediciones, isEmpty);
      await _tocar(
        tester,
        find.byKey(const Key('boton-modificar-perfil-movil')),
      );
      expect(tester.widget<Switch>(find.byKey(clave)).value, isTrue);
      expect(tester.widget<Switch>(find.byKey(clave)).onChanged, isNotNull);
      await _tocar(tester, find.byKey(clave));
      expect(repo.ediciones, isEmpty);
      await _tocar(tester, find.byKey(const Key('boton-guardar-perfil-movil')));
      expect(repo.ultimaPreferencia, isFalse);
      expect(tester.widget<Switch>(find.byKey(clave)).value, isFalse);
      expect(tester.widget<Switch>(find.byKey(clave)).onChanged, isNull);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await _montar(tester, perfil: repo, ancho: ancho);
      expect(tester.widget<Switch>(find.byKey(clave)).value, isFalse);
      expect(tester.widget<Switch>(find.byKey(clave)).onChanged, isNull);
      await _tocar(
        tester,
        find.byKey(const Key('boton-modificar-perfil-movil')),
      );
      expect(tester.widget<Switch>(find.byKey(clave)).value, isFalse);
      await _tocar(tester, find.byKey(clave));
      await _tocar(tester, find.byKey(const Key('boton-guardar-perfil-movil')));
      expect(repo.actual.notificacionesEmail, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Cancelar restaura el interruptor sin llamar al backend', (
    tester,
  ) async {
    final repo = _PerfilRepoFake();
    const clave = Key('campo-perfil-notificaciones-email');
    await _montar(tester, perfil: repo);
    await _tocar(tester, find.byKey(const Key('boton-modificar-perfil-movil')));
    await _tocar(tester, find.byKey(clave));
    await _tocar(tester, find.byKey(const Key('boton-cancelar-perfil-movil')));
    expect(repo.ediciones, isEmpty);
    expect(tester.widget<Switch>(find.byKey(clave)).value, isTrue);
    expect(tester.widget<Switch>(find.byKey(clave)).onChanged, isNull);
    await _tocar(tester, find.byKey(const Key('boton-modificar-perfil-movil')));
    expect(tester.widget<Switch>(find.byKey(clave)).value, isTrue);
  });

  testWidgets('muestra los datos de la cuenta y de contacto en solo lectura', (
    tester,
  ) async {
    await _montar(tester, perfil: _PerfilRepoFake());

    expect(find.text('Ana Prueba'), findsOneWidget);
    expect(find.text('AP'), findsOneWidget);
    expect(find.text('Datos de la cuenta'), findsOneWidget);
    expect(find.text('Paciente'), findsWidgets);
    expect(find.text('099111222'), findsOneWidget);
    expect(find.text('Femenino'), findsOneWidget);
    expect(find.text('Calle 1'), findsOneWidget);
    // Como en la web, el cambio de contraseña no está en «Mi perfil» (vive
    // en el menú del avatar de la cabecera).
    expect(find.text('Seguridad'), findsNothing);
    expect(find.text('Cambiar contraseña'), findsNothing);
    // Hasta «Modificar información» no hay campos editables.
    expect(find.byKey(const Key('campo-perfil-telefono-movil')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('los datos de contacto vacíos se muestran como sin especificar', (
    tester,
  ) async {
    final repo = _PerfilRepoFake()
      ..actual = const DatosPerfil(
        nombre: 'Ana',
        apellido: 'Prueba',
        email: 'ana@dominio.com',
      );
    await _montar(tester, perfil: repo);

    expect(find.text('Sin especificar'), findsNWidgets(3));
  });

  testWidgets('edita y guarda teléfono y domicilio con el id de la sesión', (
    tester,
  ) async {
    final repo = _PerfilRepoFake();
    await _montar(tester, perfil: repo);

    await _tocar(tester, find.byKey(const Key('boton-modificar-perfil-movil')));
    await tester.enterText(_campo('campo-perfil-telefono-movil'), '098765432');
    await tester.enterText(_campo('campo-perfil-domicilio-movil'), 'Calle 2');
    await _tocar(tester, find.byKey(const Key('boton-guardar-perfil-movil')));

    expect(repo.ediciones.single, (
      '42',
      '098765432',
      'Calle 2',
      Genero.FEMENINO,
    ));
    expect(find.text(PerfilViewModel.textoGuardado), findsOneWidget);
    // Vuelve a solo lectura con los datos nuevos.
    expect(find.byKey(const Key('campo-perfil-telefono-movil')), findsNothing);
    expect(find.text('098765432'), findsOneWidget);
  });

  testWidgets('Cancelar descarta lo escrito sin llamar al backend', (
    tester,
  ) async {
    final repo = _PerfilRepoFake();
    await _montar(tester, perfil: repo);

    await _tocar(tester, find.byKey(const Key('boton-modificar-perfil-movil')));
    await tester.enterText(_campo('campo-perfil-telefono-movil'), '000');
    await _tocar(tester, find.byKey(const Key('boton-cancelar-perfil-movil')));

    expect(repo.ediciones, isEmpty);
    expect(find.text('099111222'), findsOneWidget);
  });

  testWidgets('muestra el error del backend al guardar', (tester) async {
    final repo = _PerfilRepoFake(
      errorAlEditar: const ErrorDatosInvalidos('El teléfono no es válido.'),
    );
    await _montar(tester, perfil: repo);

    await _tocar(tester, find.byKey(const Key('boton-modificar-perfil-movil')));
    await _tocar(tester, find.byKey(const Key('boton-guardar-perfil-movil')));

    expect(find.text('El teléfono no es válido.'), findsOneWidget);
    // Sigue en edición para corregir.
    expect(
      find.byKey(const Key('campo-perfil-telefono-movil')),
      findsOneWidget,
    );
  });

  testWidgets('si falla la carga ofrece reintentar', (tester) async {
    final repo = _PerfilRepoFake(
      errorAlObtener: const ErrorServidor('No se pudo cargar el perfil.'),
    );
    await _montar(tester, perfil: repo);

    expect(find.text('No se pudo cargar el perfil.'), findsOneWidget);

    repo.errorAlObtener = null;
    await _tocar(
      tester,
      find.byKey(const Key('boton-reintentar-perfil-movil')),
    );

    expect(find.text('Ana Prueba'), findsOneWidget);
  });

  testWidgets('RF-03: cambia la contraseña desde la hoja inferior', (
    tester,
  ) async {
    final cuenta = _CuentaRepoFake();
    await _montarHojaPassword(tester, cuenta);

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(CambiarPasswordView), findsOneWidget);

    await tester.enterText(_campo('campo-password-actual'), 'vieja123');
    await tester.enterText(_campo('campo-password-nueva'), 'nueva123');
    await tester.enterText(_campo('campo-password-confirmacion'), 'nueva123');
    await _tocar(
      tester,
      find.byKey(const Key('boton-confirmar-cambio-password')),
    );

    expect(cuenta.cambios.single, ('vieja123', 'nueva123'));
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text(textoPasswordActualizada), findsOneWidget);
  });

  testWidgets('RF-03: un error del backend queda en la hoja', (tester) async {
    final cuenta = _CuentaRepoFake(
      error: const ErrorDatosInvalidos('La contraseña actual es incorrecta.'),
    );
    await _montarHojaPassword(tester, cuenta);

    await tester.enterText(_campo('campo-password-actual'), 'mala123');
    await tester.enterText(_campo('campo-password-nueva'), 'nueva123');
    await tester.enterText(_campo('campo-password-confirmacion'), 'nueva123');
    await _tocar(
      tester,
      find.byKey(const Key('boton-confirmar-cambio-password')),
    );

    expect(find.text('La contraseña actual es incorrecta.'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text(textoPasswordActualizada), findsNothing);
  });

  for (final ancho in [320.0, 430.0]) {
    testWidgets('sin overflow en ${ancho.toInt()}px (lectura y edición)', (
      tester,
    ) async {
      await _montar(tester, perfil: _PerfilRepoFake(), ancho: ancho);
      expect(tester.takeException(), isNull);

      await _tocar(
        tester,
        find.byKey(const Key('boton-modificar-perfil-movil')),
      );
      expect(tester.takeException(), isNull);
    });
  }

  group('Foto de perfil (móvil)', () {
    testWidgets('sube y elimina la foto desde el encabezado centrado', (
      tester,
    ) async {
      final foto = FotoPerfilRepoFake();
      await _montar(
        tester,
        perfil: _PerfilRepoFake(),
        foto: foto,
        seleccionar: () async => (nombreArchivo: 'yo.png', bytes: pngDePrueba),
      );

      expect(find.text('AP'), findsOneWidget);
      await _tocar(tester, find.byKey(const Key('boton-subir-foto-perfil')));
      expect(foto.cargas, hasLength(1));
      expect(find.byKey(const Key('imagen-foto-perfil')), findsOneWidget);

      await _tocar(tester, find.byKey(const Key('boton-eliminar-foto-perfil')));
      await _tocar(
        tester,
        find.byKey(const Key('confirmar-eliminar-foto-perfil')),
      );
      expect(foto.eliminaciones, 1);
      expect(find.text('AP'), findsOneWidget);
    });

    testWidgets('sin overflow a 320px con foto', (tester) async {
      await _montar(
        tester,
        perfil: _PerfilRepoFake(),
        foto: FotoPerfilRepoFake(url: 'https://storage.test/a.png'),
        ancho: 320,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
