import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/resumen_admin_repo.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/ui/administrador/componentes_admin/navbar_admin.dart';
import 'package:medisync/ui/administrador/inicio/inicio_admin_view.dart';
import 'package:medisync/ui/administrador/navegacion/admin_shell.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

class _ResumenFijo implements ResumenAdminRepository {
  const _ResumenFijo(this.resumen);

  final ResumenAdmin resumen;

  @override
  Future<ResumenAdmin> obtener() async => resumen;
}

class _ResumenFallido implements ResumenAdminRepository {
  const _ResumenFallido();

  @override
  Future<ResumenAdmin> obtener() async => throw Exception('sin red');
}

const _resumen = (
  pacientes: 1250,
  consultorios: 12,
  especialidades: 25,
  usuarios: null,
);

Future<void> _abrir(
  WidgetTester tester, {
  required ResumenAdminRepository repositorio,
  double ancho = 1280,
  SesionActual? sesion,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: AdminShell(
        seccionActual: SeccionAdmin.inicio,
        sesion: sesion,
        child: InicioAdminView(repositorio: repositorio),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final ancho in [320.0, 420.0, 800.0, 1280.0, 1920.0]) {
    testWidgets('El inicio del administrador no desborda en $ancho', (
      tester,
    ) async {
      await _abrir(
        tester,
        repositorio: const _ResumenFijo(_resumen),
        ancho: ancho,
      );

      expect(find.text(NavbarAdmin.rotulo), findsOneWidget);
      expect(find.text(InicioAdminView.titulo), findsOneWidget);
      expect(find.text(InicioAdminView.subtitulo), findsOneWidget);
      for (final seccion in [
        SeccionAdmin.altaConsultorios,
        SeccionAdmin.altaPacientes,
        SeccionAdmin.listadoEspecialidades,
        SeccionAdmin.altaEspecialidades,
        SeccionAdmin.altaUsuarios,
        SeccionAdmin.listadoUsuarios,
      ]) {
        expect(
          find.byKey(ValueKey('admin-modulo-${seccion.name}')),
          findsOneWidget,
        );
      }
      expect(find.text('Acceder'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Los indicadores muestran los totales del backend', (
    tester,
  ) async {
    await _abrir(tester, repositorio: const _ResumenFijo(_resumen));

    expect(find.text('Pacientes Registrados:'), findsOneWidget);
    expect(find.text('1.250'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
    // El total que no llegó queda con «—».
    expect(find.text(InicioAdminView.sinValor), findsOneWidget);
  });

  testWidgets('Si el backend falla, los indicadores quedan con «—»', (
    tester,
  ) async {
    await _abrir(tester, repositorio: const _ResumenFallido());

    expect(find.text(InicioAdminView.sinValor), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('La cuenta muestra el nombre de la sesión y su menú', (
    tester,
  ) async {
    final sesion = SesionActual()
      ..guardar(
        const Sesion(
          tokenAcceso: 'token',
          tokenRefresco: null,
          usuarioId: 'u-1',
          correo: 'ana@medisync.test',
          nombreCompleto: 'Ana Pérez',
          perfil: Perfil.ADMINISTRADOR,
        ),
      );
    addTearDown(sesion.dispose);
    await _abrir(
      tester,
      repositorio: const _ResumenFijo(_resumen),
      sesion: sesion,
    );

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text(AdminShell.nombrePorDefecto), findsNothing);
    await tester.tap(find.byKey(NavbarAdmin.claveCuenta));
    await tester.pumpAndSettle();
    expect(find.text(NavbarAdmin.textoMiPerfil), findsOneWidget);
    expect(find.text(NavbarAdmin.textoCerrarSesion), findsOneWidget);
  });
}
