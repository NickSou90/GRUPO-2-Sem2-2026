import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/perfil_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/datos_perfil.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/data/repositories/foto_perfil_repo.dart';
import 'package:medisync/domain/reglas_foto_perfil.dart';
import 'package:medisync/ui/compartidas/perfil/componentes/foto_perfil_editable.dart';
import 'package:medisync/ui/compartidas/perfil/foto_perfil_view_model.dart';
import 'package:medisync/ui/compartidas/perfil/perfil_view.dart';
import 'package:medisync/ui/compartidas/perfil/perfil_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

import '../../../support/foto_perfil_repo_fake.dart';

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

SesionActual _sesion({Perfil perfil = Perfil.PACIENTE}) =>
    SesionActual()..guardar(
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
  PerfilRepo repo, {
  double ancho = 1280,
  Perfil rol = Perfil.PACIENTE,
  FotoPerfilRepo? foto,
  SeleccionarFotoPerfil? seleccionar,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        body: PerfilView(
          sesion: _sesion(perfil: rol),
          repositorioPerfil: repo,
          repositorioFoto: foto ?? FotoPerfilRepoFake(),
          seleccionarFoto: seleccionar ?? () async => null,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _campo(String clave) => find.descendant(
  of: find.byKey(Key(clave)),
  matching: find.byType(EditableText),
);

void main() {
  group('PerfilViewModel.validar', () {
    test('respeta los largos de las columnas del backend', () {
      expect(
        PerfilViewModel.validar(telefono: '1' * 31, domicilio: ''),
        contains('30 caracteres'),
      );
      expect(
        PerfilViewModel.validar(telefono: '', domicilio: 'a' * 256),
        contains('255 caracteres'),
      );
      expect(
        PerfilViewModel.validar(telefono: '099', domicilio: 'Calle'),
        isNull,
      );
    });
  });

  group('DatosPerfil.desdeJson', () {
    test('decodifica PerfilDTO con opcionales nulos', () {
      final perfil = DatosPerfil.desdeJson({
        'nombre': 'Ana',
        'apellido': 'Prueba',
        'email': 'ana@dominio.com',
        'telefono': null,
        'domicilio': null,
        'genero': 'OTRO',
      });
      expect(perfil.telefono, isNull);
      expect(perfil.genero, Genero.OTRO);
    });

    test('falla si faltan datos esenciales', () {
      expect(
        () => DatosPerfil.desdeJson({'nombre': 'Ana'}),
        throwsArgumentError,
      );
    });
  });

  Future<void> modificar(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('boton-modificar-perfil')));
    await tester.tap(find.byKey(const Key('boton-modificar-perfil')));
    await tester.pumpAndSettle();
  }

  group('Mi perfil (RF-05)', () {
    for (final ancho in [320.0, 1280.0]) {
      testWidgets('guarda, recarga y reactiva los correos ($ancho px)', (
        tester,
      ) async {
        final repo = _PerfilRepoFake();
        const clave = Key('campo-perfil-notificaciones-email');
        await _montar(tester, repo, ancho: ancho);
        expect(tester.widget<Switch>(find.byKey(clave)).value, isTrue);
        expect(tester.widget<Switch>(find.byKey(clave)).onChanged, isNull);
        expect(
          tester.widget<Switch>(find.byKey(clave)).trackColor?.resolve({
            WidgetState.disabled,
            WidgetState.selected,
          }),
          AppTheme.trackInactivo,
        );
        expect(
          tester.widget<Switch>(find.byKey(clave)).thumbColor?.resolve({
            WidgetState.disabled,
            WidgetState.selected,
          }),
          AppTheme.fondoCampoBloqueado,
        );
        expect(find.text('Activadas'), findsNothing);
        expect(find.text('Desactivadas'), findsNothing);
        await tester.ensureVisible(find.byKey(clave));
        await tester.tap(find.byKey(clave));
        await tester.pumpAndSettle();
        expect(tester.widget<Switch>(find.byKey(clave)).value, isTrue);
        expect(repo.ediciones, isEmpty);
        await modificar(tester);
        await tester.ensureVisible(find.byKey(clave));
        expect(tester.widget<Switch>(find.byKey(clave)).value, isTrue);
        expect(tester.widget<Switch>(find.byKey(clave)).onChanged, isNotNull);
        expect(
          tester.widget<Switch>(find.byKey(clave)).trackColor?.resolve({
            WidgetState.selected,
          }),
          AppTheme.primario,
        );
        expect(
          tester.widget<Switch>(find.byKey(clave)).thumbColor?.resolve({
            WidgetState.selected,
          }),
          AppTheme.superficie,
        );
        await tester.tap(find.byKey(clave));
        await tester.pumpAndSettle();
        expect(repo.ediciones, isEmpty);
        await tester.ensureVisible(
          find.byKey(const Key('boton-guardar-perfil')),
        );
        await tester.tap(find.byKey(const Key('boton-guardar-perfil')));
        await tester.pumpAndSettle();
        expect(repo.ultimaPreferencia, isFalse);
        expect(tester.widget<Switch>(find.byKey(clave)).value, isFalse);
        expect(tester.widget<Switch>(find.byKey(clave)).onChanged, isNull);
        expect(
          tester.widget<Switch>(find.byKey(clave)).trackColor?.resolve({
            WidgetState.disabled,
          }),
          AppTheme.trackInactivo,
        );
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await _montar(tester, repo, ancho: ancho);
        expect(tester.widget<Switch>(find.byKey(clave)).value, isFalse);
        expect(tester.widget<Switch>(find.byKey(clave)).onChanged, isNull);
        await modificar(tester);
        await tester.ensureVisible(find.byKey(clave));
        expect(tester.widget<Switch>(find.byKey(clave)).value, isFalse);
        await tester.tap(find.byKey(clave));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('boton-guardar-perfil')),
        );
        await tester.tap(find.byKey(const Key('boton-guardar-perfil')));
        await tester.pumpAndSettle();
        expect(repo.actual.notificacionesEmail, isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Cancelar restaura la preferencia sin guardarla', (
      tester,
    ) async {
      final repo = _PerfilRepoFake();
      const clave = Key('campo-perfil-notificaciones-email');
      await _montar(tester, repo);
      await modificar(tester);
      await tester.ensureVisible(find.byKey(clave));
      await tester.tap(find.byKey(clave));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(repo.ediciones, isEmpty);
      expect(tester.widget<Switch>(find.byKey(clave)).value, isTrue);
      expect(tester.widget<Switch>(find.byKey(clave)).onChanged, isNull);
      await modificar(tester);
      expect(tester.widget<Switch>(find.byKey(clave)).value, isTrue);
    });

    for (final rol in [
      Perfil.MEDICO,
      Perfil.FUNCIONARIO,
      Perfil.ADMINISTRADOR,
    ]) {
      testWidgets('no ofrece la preferencia para ${rol.name}', (tester) async {
        final repo = _PerfilRepoFake();
        await _montar(tester, repo, rol: rol);
        await modificar(tester);
        expect(find.byType(Switch), findsNothing);
        await tester.ensureVisible(
          find.byKey(const Key('boton-guardar-perfil')),
        );
        await tester.tap(find.byKey(const Key('boton-guardar-perfil')));
        await tester.pumpAndSettle();
        expect(repo.ultimaPreferencia, isNull);
      });
    }

    testWidgets('por defecto muestra los datos compactos, sin formulario', (
      tester,
    ) async {
      await _montar(tester, _PerfilRepoFake());

      expect(find.text('099111222'), findsOneWidget);
      expect(find.text('Femenino'), findsOneWidget);
      expect(find.text('Calle 1'), findsOneWidget);
      expect(find.byKey(const Key('boton-modificar-perfil')), findsOneWidget);
      expect(find.byKey(const Key('campo-perfil-telefono')), findsNothing);
      expect(find.byKey(const Key('boton-guardar-perfil')), findsNothing);
    });

    testWidgets('los datos vacíos se muestran como «Sin especificar»', (
      tester,
    ) async {
      final repo = _PerfilRepoFake()
        ..actual = const DatosPerfil(
          nombre: 'Ana',
          apellido: 'Prueba',
          email: 'ana@dominio.com',
        );
      await _montar(tester, repo);

      expect(find.text(textoSinEspecificar), findsNWidgets(3));
    });

    for (final ancho in [320.0, 1280.0]) {
      testWidgets('modifica, guarda y vuelve a la vista compacta ($ancho px)', (
        tester,
      ) async {
        final repo = _PerfilRepoFake();
        await _montar(tester, repo, ancho: ancho);

        expect(find.text('ana@dominio.com'), findsOneWidget);
        expect(find.text('Paciente'), findsOneWidget);

        await modificar(tester);
        expect(
          tester
              .widget<EditableText>(_campo('campo-perfil-telefono'))
              .controller
              .text,
          '099111222',
        );
        expect(find.byKey(const Key('boton-modificar-perfil')), findsNothing);

        await tester.enterText(_campo('campo-perfil-telefono'), '098765432');
        await tester.enterText(
          _campo('campo-perfil-domicilio'),
          'Av. Nueva 99',
        );
        await tester.ensureVisible(
          find.byKey(const Key('boton-guardar-perfil')),
        );
        await tester.tap(find.byKey(const Key('boton-guardar-perfil')));
        await tester.pumpAndSettle();

        expect(repo.ediciones, [
          ('42', '098765432', 'Av. Nueva 99', Genero.FEMENINO),
        ]);
        expect(find.text(PerfilViewModel.textoGuardado), findsOneWidget);
        // Vuelve a la vista compacta con los valores nuevos.
        expect(find.byKey(const Key('campo-perfil-telefono')), findsNothing);
        expect(find.text('098765432'), findsOneWidget);
        expect(find.text('Av. Nueva 99'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('si el guardado falla sigue en edición con el mensaje', (
      tester,
    ) async {
      final repo = _PerfilRepoFake(
        errorAlEditar: const ErrorSesion(
          'Solo puede editar su propio perfil.',
          403,
        ),
      );
      await _montar(tester, repo);

      await modificar(tester);
      await tester.tap(find.byKey(const Key('boton-guardar-perfil')));
      await tester.pumpAndSettle();

      expect(find.text('Solo puede editar su propio perfil.'), findsOneWidget);
      expect(find.text(PerfilViewModel.textoGuardado), findsNothing);
      expect(find.byKey(const Key('boton-guardar-perfil')), findsOneWidget);
    });

    testWidgets('Cancelar descarta lo escrito y vuelve a la vista compacta', (
      tester,
    ) async {
      final repo = _PerfilRepoFake();
      await _montar(tester, repo);

      await modificar(tester);
      await tester.enterText(_campo('campo-perfil-telefono'), '000');
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('campo-perfil-telefono')), findsNothing);
      expect(find.text('099111222'), findsOneWidget);
      expect(find.text('000'), findsNothing);
      expect(repo.ediciones, isEmpty);

      // Al volver a modificar, el campo trae el valor guardado.
      await modificar(tester);
      expect(
        tester
            .widget<EditableText>(_campo('campo-perfil-telefono'))
            .controller
            .text,
        '099111222',
      );
    });

    testWidgets('si la carga falla permite reintentar', (tester) async {
      final repo = _PerfilRepoFake(
        errorAlObtener: const ErrorConexion(
          'No se pudo conectar con el servidor.',
        ),
      );
      await _montar(tester, repo);

      expect(find.text('No se pudo conectar con el servidor.'), findsOneWidget);
      repo.errorAlObtener = null;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('ana@dominio.com'), findsOneWidget);
      // «Cambiar contraseña» (RF-03) se movió al menú de la cuenta.
      expect(find.byKey(const Key('boton-cambiar-password')), findsNothing);
    });
  });

  group('Foto de perfil', () {
    Future<FotoPerfilRepoFake> montarConFoto(
      WidgetTester tester, {
      String? url,
      SeleccionarFotoPerfil? seleccionar,
      double ancho = 1280,
    }) async {
      final foto = FotoPerfilRepoFake(url: url);
      await _montar(
        tester,
        _PerfilRepoFake(),
        ancho: ancho,
        foto: foto,
        seleccionar: seleccionar,
      );
      return foto;
    }

    testWidgets('sin foto: iniciales, «Subir foto» y sin «Eliminar»', (
      tester,
    ) async {
      await montarConFoto(tester);

      expect(find.text('AP'), findsOneWidget);
      expect(find.text('Subir foto'), findsOneWidget);
      expect(find.byKey(const Key('boton-eliminar-foto-perfil')), findsNothing);
      expect(find.text(ReglasFotoPerfil.textoFormatos), findsOneWidget);
    });

    testWidgets('con foto: muestra la imagen, «Cambiar foto» y «Eliminar»', (
      tester,
    ) async {
      await montarConFoto(tester, url: 'https://storage.test/a.png');

      expect(find.byKey(const Key('imagen-foto-perfil')), findsOneWidget);
      expect(find.text('Cambiar foto'), findsOneWidget);
      expect(
        find.byKey(const Key('boton-eliminar-foto-perfil')),
        findsOneWidget,
      );
    });

    testWidgets('subir: elige la imagen, la sube y confirma', (tester) async {
      final foto = await montarConFoto(
        tester,
        seleccionar: () async => (nombreArchivo: 'yo.png', bytes: pngDePrueba),
      );

      await tester.tap(find.byKey(const Key('boton-subir-foto-perfil')));
      await tester.pumpAndSettle();

      expect(foto.cargas.single.tipo, 'image/png');
      expect(find.text(FotoPerfilViewModel.textoSubida), findsOneWidget);
      expect(find.text('Cambiar foto'), findsOneWidget);
    });

    testWidgets('el botón de cámara del avatar también sube la foto', (
      tester,
    ) async {
      final foto = await montarConFoto(
        tester,
        seleccionar: () async => (nombreArchivo: 'yo.png', bytes: pngDePrueba),
      );

      await tester.tap(find.byKey(const Key('boton-camara-foto-perfil')));
      await tester.pumpAndSettle();

      expect(foto.cargas, hasLength(1));
    });

    testWidgets('cancelar el selector no sube nada', (tester) async {
      final foto = await montarConFoto(tester, seleccionar: () async => null);

      await tester.tap(find.byKey(const Key('boton-subir-foto-perfil')));
      await tester.pumpAndSettle();

      expect(foto.cargas, isEmpty);
      expect(find.byKey(const Key('error-foto-perfil')), findsNothing);
    });

    testWidgets('una selección inválida muestra el error y no sube', (
      tester,
    ) async {
      final foto = await montarConFoto(
        tester,
        seleccionar: () async =>
            throw const FotoNoValida(ReglasFotoPerfil.errorTamano),
      );

      await tester.tap(find.byKey(const Key('boton-subir-foto-perfil')));
      await tester.pumpAndSettle();

      expect(foto.cargas, isEmpty);
      expect(find.text(ReglasFotoPerfil.errorTamano), findsOneWidget);
    });

    testWidgets('eliminar pide confirmación; «Cancelar» no borra nada', (
      tester,
    ) async {
      final foto = await montarConFoto(
        tester,
        url: 'https://storage.test/a.png',
      );

      await tester.tap(find.byKey(const Key('boton-eliminar-foto-perfil')));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar la foto de perfil?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('cancelar-eliminar-foto-perfil')));
      await tester.pumpAndSettle();
      expect(foto.eliminaciones, 0);
      expect(find.byKey(const Key('imagen-foto-perfil')), findsOneWidget);

      await tester.tap(find.byKey(const Key('boton-eliminar-foto-perfil')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmar-eliminar-foto-perfil')));
      await tester.pumpAndSettle();

      expect(foto.eliminaciones, 1);
      expect(find.text('AP'), findsOneWidget);
      expect(find.text(FotoPerfilViewModel.textoEliminada), findsOneWidget);
      expect(find.byKey(const Key('boton-eliminar-foto-perfil')), findsNothing);
    });

    for (final ancho in [320.0, 1280.0]) {
      testWidgets('sin overflow a ${ancho.toInt()}px con foto', (tester) async {
        await montarConFoto(
          tester,
          url: 'https://storage.test/a.png',
          ancho: ancho,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
