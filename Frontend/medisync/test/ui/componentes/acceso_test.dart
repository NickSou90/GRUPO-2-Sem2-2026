import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/app.dart';
import 'package:medisync/data/repositories/registro_paciente_repo.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/paciente/registrarse/registro_view.dart';

class _RegistroRepoFalso implements RegistroPacienteRepository {
  String? cedula;
  String? email;
  String? password;

  @override
  Future<String> registrar({
    required String cedula,
    required String email,
    required String password,
  }) async {
    this.cedula = cedula;
    this.email = email;
    this.password = password;
    return 'Registro completado para Ana Pérez ($email).';
  }
}

void main() {
  // CU 1.1 M3 (web): «Iniciar sesión» del navbar público ABRE UN POP-UP sobre
  // la landing. El envío valida el Form localmente y no cruza a la red.
  // Flujo WEB con ubicación explícita: el default móvil sigue otro recorrido
  // (ver widget_test / app_router_test).
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Iniciar sesión: abre el pop-up y valida en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MediSyncApp(ubicacionInicial: RutaApp.inicio.path),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();

      // Pop-up (no una página) con la cabecera del mock-up.
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('Bienvenido'), findsOneWidget);
      final campos = find.byType(TextFormField);
      expect(campos, findsNWidgets(2));

      Future<void> enviar() async {
        // M2: los chips agrandan la tarjeta; a 320px el botón puede quedar
        // fuera del viewport y requiere scroll (mismo patrón del test de
        // Registrarse de este archivo).
        await tester.ensureVisible(find.text('Iniciar Sesión'));
        await tester.tap(find.text('Iniciar Sesión'));
        await tester.pumpAndSettle();
      }

      await enviar();
      expect(find.text('Ingresá un correo válido.'), findsOneWidget);
      expect(find.text('Ingresá una contraseña.'), findsOneWidget);

      await tester.enterText(campos.first, 'correo-invalido');
      await tester.enterText(campos.at(1), 'prueba123');
      await enviar();
      expect(find.text('Ingresá un correo válido.'), findsOneWidget);
      expect(find.text('Ingresá una contraseña.'), findsNothing);

      // Email válido + contraseña vacía: el validador local acepta el correo
      // y el Form sigue inválido, así que NO se dispara la red (el app real
      // usa el repo HTTP porque tiene `SesionActual`).
      await tester.enterText(campos.first, 'paciente@example.com');
      await tester.enterText(campos.at(1), '');
      await enviar();
      expect(find.text('Ingresá un correo válido.'), findsNothing);
      expect(find.text('Ingresá una contraseña.'), findsOneWidget);
      expect(find.byType(Dialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  // CU 2.1 — Registro del portal (común a web y móvil en el navbar
  // público): se monta `RegistroView` con un repo falso para cubrir la
  // validación y el envío sin tocar la red. El registro PROPIAMENTE MÓVIL
  // (pantalla completa de la ruta `/registrarse`) tiene su suite en
  // test/ui/paciente/movil/registrarse/.
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Registro valida y envía los datos al repositorio en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = _RegistroRepoFalso();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: RegistroView(repositorio: repo)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final resultado = find.text('Cuenta creada');
      final campos = find.byType(TextFormField);

      Future<void> enviar() async {
        await tester.ensureVisible(find.text('Crear cuenta'));
        await tester.tap(find.text('Crear cuenta'));
        await tester.pumpAndSettle();
      }

      await enviar();
      expect(find.text('Ingresá una cédula de 7 u 8 dígitos.'), findsOneWidget);
      expect(resultado, findsNothing);
      expect(repo.cedula, isNull);

      await tester.enterText(campos.at(0), '12345678');
      await tester.enterText(campos.at(1), 'correo-invalido');
      await tester.enterText(campos.at(2), 'prueba123');
      await tester.enterText(campos.at(3), 'otra-clave');
      await enviar();
      expect(find.text('Ingresá un correo válido.'), findsOneWidget);
      expect(resultado, findsNothing);

      await tester.enterText(campos.at(1), 'paciente@example.com');
      await enviar();
      expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
      expect(resultado, findsNothing);
      await tester.enterText(campos.at(3), 'prueba123');

      await enviar();
      expect(resultado, findsOneWidget);
      expect(repo.cedula, '12345678');
      expect(repo.email, 'paciente@example.com');
      expect(repo.password, 'prueba123');
      expect(tester.takeException(), isNull);
    });
  }
}
