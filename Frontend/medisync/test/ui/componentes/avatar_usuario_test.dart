import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/ui/administrador/componentes_admin/navbar_admin.dart';
import 'package:medisync/ui/componentes/avatar_usuario.dart';
import 'package:medisync/ui/componentes/panel/barra_panel.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/funcionario/componentes/navbar_funcionario.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';
import 'package:medisync/ui/paciente/movil/componentes/cabecera_movil.dart';

import '../../support/foto_perfil_repo_fake.dart';

SesionActual _sesion({String nombre = 'Ana María Prueba'}) =>
    SesionActual()..guardar(
      Sesion(
        tokenAcceso: 'jwt',
        tokenRefresco: null,
        usuarioId: '42',
        correo: 'ana@dominio.com',
        nombreCompleto: nombre,
        perfil: Perfil.MEDICO,
      ),
    );

Future<void> _montar(
  WidgetTester tester,
  Widget hijo, {
  double ancho = 1280,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(body: hijo),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('inicialesDe', () {
    test('primera letra del primer y del último término', () {
      expect(inicialesDe('Ana María Prueba'), 'AP');
      expect(inicialesDe('  ana  '), 'A');
      expect(inicialesDe(''), '');
    });
  });

  group('AvatarUsuario', () {
    testWidgets('sin sesión muestra el ícono de persona', (tester) async {
      await _montar(tester, const AvatarUsuario(sesion: null));

      expect(find.byIcon(Icons.person_outline), findsOneWidget);
    });

    testWidgets('sin foto muestra las iniciales del nombre de la sesión', (
      tester,
    ) async {
      final repo = FotoPerfilRepoFake();
      await _montar(
        tester,
        AvatarUsuario(sesion: _sesion(), repositorio: repo),
      );

      expect(find.text('AP'), findsOneWidget);
      expect(find.byKey(const Key('imagen-avatar-usuario')), findsNothing);
    });

    testWidgets('con foto la muestra; dos avatares consultan una sola vez', (
      tester,
    ) async {
      final sesion = _sesion();
      var consultas = 0;
      final repo = _RepoContador(
        FotoPerfilRepoFake(url: 'https://storage.test/a.png'),
        () => consultas++,
      );
      await _montar(
        tester,
        Row(
          children: [
            AvatarUsuario(sesion: sesion, repositorio: repo),
            AvatarUsuario(sesion: sesion, repositorio: repo),
          ],
        ),
      );

      expect(consultas, 1);
      expect(find.byKey(const Key('imagen-avatar-usuario')), findsNWidgets(2));
    });

    testWidgets('se actualiza al cambiar la foto desde «Mi perfil»', (
      tester,
    ) async {
      final sesion = _sesion();
      await _montar(
        tester,
        AvatarUsuario(sesion: sesion, repositorio: FotoPerfilRepoFake()),
      );
      expect(find.text('AP'), findsOneWidget);

      sesion.asignarFotoPerfil('https://storage.test/nueva.png');
      await tester.pump();
      expect(find.byKey(const Key('imagen-avatar-usuario')), findsOneWidget);

      sesion.asignarFotoPerfil(null);
      await tester.pump();
      expect(find.text('AP'), findsOneWidget);
    });
  });

  group('Barras de navegación con avatar', () {
    // La foto ya conocida evita que el avatar consulte al backend.
    SesionActual conFoto() =>
        _sesion()..asignarFotoPerfil('https://storage.test/a.png');

    final barras = <String, Widget Function(SesionActual, VoidCallback)>{
      'médico': (s, ver) => NavbarMedico(sesion: s, onAbrirCuenta: (_) => ver()),
      'paciente': (s, ver) => NavbarPaciente(sesion: s, onAbrirCuenta: (_) => ver()),
      'funcionario': (s, ver) => NavbarFuncionario(sesion: s, onAbrirCuenta: (_) => ver()),
    };

    // Barra de los paneles (BarraPanel): la foto va en la cuenta y tocarla
    // abre el menú con «Mi perfil» y «Cerrar sesión».
    Future<void> abrirPerfilDesdeLaFoto(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('imagen-avatar-usuario')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(BarraPanel.textoMiPerfil));
      await tester.pumpAndSettle();
    }

    for (final MapEntry(key: rol, value: crear) in barras.entries) {
      testWidgets('$rol: muestra la foto y su menú abre el perfil', (
        tester,
      ) async {
        var abiertas = 0;
        await _montar(tester, crear(conFoto(), () => abiertas++));

        expect(find.byKey(const Key('imagen-avatar-usuario')), findsOneWidget);
        await abrirPerfilDesdeLaFoto(tester);
        expect(abiertas, 1);
      });

      for (final ancho in [320.0, 1280.0]) {
        testWidgets('$rol: sin overflow a ${ancho.toInt()}px', (tester) async {
          await _montar(tester, crear(conFoto(), () {}), ancho: ancho);
          expect(tester.takeException(), isNull);
        });
      }
    }

    for (final MapEntry(key: rol, value: crear) in barras.entries) {
      testWidgets('$rol: muestra el nombre de la sesión, no el rol', (
        tester,
      ) async {
        await _montar(tester, crear(conFoto(), () {}));
        expect(find.text('Ana María Prueba'), findsOneWidget);
      });

      testWidgets('$rol: un nombre muy largo se recorta sin overflow', (
        tester,
      ) async {
        final largo = _sesion(
          nombre: 'María de los Ángeles Fernández Rodríguez de la Concepción',
        )..asignarFotoPerfil('https://storage.test/a.png');
        await _montar(tester, crear(largo, () {}), ancho: 700);
        expect(find.textContaining('María de los Ángeles'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('$rol: en pantalla angosta muestra la foto sin overflow', (
        tester,
      ) async {
        await _montar(tester, crear(conFoto(), () {}), ancho: 320);
        expect(find.byKey(const Key('imagen-avatar-usuario')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('sin sesión la barra sigue mostrando el rol', (tester) async {
      await _montar(tester, NavbarMedico(onAbrirCuenta: (_) {}));
      expect(find.text('Médico'), findsOneWidget);
    });

    testWidgets('admin: muestra la foto y su menú abre el perfil', (
      tester,
    ) async {
      var abiertas = 0;
      await _montar(
        tester,
        NavbarAdmin(sesion: conFoto(), onAbrirCuenta: (_) => abiertas++),
      );

      expect(find.byKey(const Key('imagen-avatar-usuario')), findsOneWidget);
      await abrirPerfilDesdeLaFoto(tester);
      expect(abiertas, 1);
    });

    testWidgets('admin sin sesión conserva el ícono genérico', (tester) async {
      await _montar(tester, const NavbarAdmin());
      expect(find.byKey(const Key('avatar-usuario')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('avatar-usuario')),
          matching: find.byIcon(Icons.person_outline),
        ),
        findsOneWidget,
      );
    });

    for (final MapEntry(key: rol, value: barra) in {
      'médico': NavbarMedico(onAbrirCuenta: (_) {}),
      'paciente': NavbarPaciente(onAbrirCuenta: (_) {}),
      'funcionario': NavbarFuncionario(onAbrirCuenta: (_) {}),
    }.entries) {
      testWidgets('$rol sin sesión muestra el ícono genérico', (tester) async {
        await _montar(tester, barra);
        expect(
          find.descendant(
            of: find.byKey(const Key('avatar-usuario')),
            matching: find.byIcon(Icons.person_outline),
          ),
          findsOneWidget,
        );
      });
    }

    testWidgets('cabecera móvil: avatar a la derecha de la marca', (
      tester,
    ) async {
      await _montar(
        tester,
        CabeceraMovil(accion: AvatarUsuario(sesion: conFoto())),
        ancho: 320,
      );
      expect(find.byKey(const Key('imagen-avatar-usuario')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

/// Cuenta las consultas de la URL delegando en otro repo.
class _RepoContador extends FotoPerfilRepoFake {
  _RepoContador(FotoPerfilRepoFake base, this._alConsultar)
    : super(url: base.url);

  final VoidCallback _alConsultar;

  @override
  Future<String?> obtenerUrl() {
    _alConsultar();
    return super.obtenerUrl();
  }
}
