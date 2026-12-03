import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../compartidas/cuenta/seccion_cuenta.dart';
import '../../../l10n/idioma_app.dart';

enum SeccionAdmin {
  inicio(icono: Icons.home_outlined, ruta: RutaApp.administrador),
  altaConsultorios(icono: Icons.meeting_room_outlined, ruta: RutaApp.adminAltaConsultorios),
  altaEspecialidades(icono: Icons.add_box_outlined, ruta: RutaApp.adminAltaEspecialidades),
  altaPacientes(icono: Icons.person_add_alt_outlined, ruta: RutaApp.adminAltaPacientes),
  altaUsuarios(icono: Icons.group_outlined, ruta: RutaApp.adminAltaUsuarios),
  listadoEspecialidades(icono: Icons.medical_information_outlined, ruta: RutaApp.adminListadoEspecialidades),
  listadoUsuarios(icono: Icons.contacts_outlined, ruta: RutaApp.adminListadoUsuarios),
  listadoConsultorios(icono: Icons.meeting_room_outlined, ruta: RutaApp.adminListadoConsultorios),
  estadisticas(icono: Icons.bar_chart_outlined, ruta: RutaApp.adminEstadisticas),
  auditoria(icono: Icons.history_outlined, ruta: RutaApp.adminAuditoria),
  novedades(icono: Icons.campaign_outlined, ruta: RutaApp.adminNovedades),
  perfil(icono: Icons.person_outline, ruta: RutaApp.adminPerfil),
  preferencias(icono: Icons.tune, ruta: RutaApp.adminPreferencias),
  seguridad(icono: Icons.lock_outline, ruta: RutaApp.adminSeguridad);

  const SeccionAdmin({required this.icono, required this.ruta});

  String get texto => switch (this) {
    SeccionAdmin.inicio => textosActuales.publicaInicio,
    SeccionAdmin.altaConsultorios => textosActuales.admAltaConsultorios,
    SeccionAdmin.altaEspecialidades => textosActuales.admAltaEspecialidades,
    SeccionAdmin.altaPacientes => textosActuales.admAltaPacientes,
    SeccionAdmin.altaUsuarios => textosActuales.admAltaUsuarios,
    SeccionAdmin.listadoEspecialidades => textosActuales.admListadoEspecialidades,
    SeccionAdmin.listadoUsuarios => textosActuales.admListadoUsuarios,
    SeccionAdmin.listadoConsultorios => textosActuales.admListadoConsultorios,
    SeccionAdmin.estadisticas => textosActuales.admEstadisticas,
    SeccionAdmin.auditoria => textosActuales.admRegistroAuditoria,
    SeccionAdmin.novedades => textosActuales.admVerNovedades,
    SeccionAdmin.perfil => textosActuales.perfilTitulo,
    SeccionAdmin.preferencias => textosActuales.preferenciasTitulo,
    SeccionAdmin.seguridad => textosActuales.cuentaSeguridad,
  };

  String get descripcion => switch (this) {
    SeccionAdmin.inicio => textosActuales.admInicioDescripcion,
    SeccionAdmin.altaConsultorios => textosActuales.admAltaConsultoriosDescripcion,
    SeccionAdmin.altaEspecialidades => textosActuales.admAltaEspecialidadesDescripcion,
    SeccionAdmin.altaPacientes => textosActuales.admAltaPacientesDescripcion,
    SeccionAdmin.altaUsuarios => textosActuales.admAltaUsuariosDescripcion,
    SeccionAdmin.listadoEspecialidades => textosActuales.admListadoEspecialidadesDescripcion,
    SeccionAdmin.listadoUsuarios => textosActuales.admListadoUsuariosDescripcion,
    SeccionAdmin.listadoConsultorios => textosActuales.admListadoConsultoriosDescripcion,
    SeccionAdmin.estadisticas => textosActuales.admEstadisticasDescripcion,
    SeccionAdmin.auditoria => textosActuales.admAuditoriaDescripcion,
    SeccionAdmin.novedades => textosActuales.medNovedadesDescripcion,
    SeccionAdmin.perfil => textosActuales.funPerfilDescripcion,
    SeccionAdmin.preferencias => textosActuales.pacPreferenciasDescripcion,
    SeccionAdmin.seguridad => textosActuales.pacSeguridadDescripcion,
  };

  final IconData icono;
  final RutaApp ruta;

  /// Pantalla del área de la cuenta (menú del usuario) que es esta sección,
  /// o null si es una sección de la navegación principal.
  SeccionCuenta? get cuenta => switch (this) {
    SeccionAdmin.perfil => SeccionCuenta.perfil,
    SeccionAdmin.preferencias => SeccionCuenta.preferencias,
    SeccionAdmin.seguridad => SeccionCuenta.seguridad,
    _ => null,
  };

  /// Sección de la pantalla [cuenta] del área de la cuenta.
  static SeccionAdmin deCuenta(SeccionCuenta cuenta) =>
      values.firstWhere((seccion) => seccion.cuenta == cuenta);
}
