enum RutaApp {
  inicio('/'),

  /// Ruta SOLO del cliente móvil (plan móvil 1, M3): la pantalla de login
  /// móvil completa. La WEB hace el inicio de sesión como pop-up de
  /// `InicioView` (upstream CU 1.1 M3) y NO registra GoRoute para esta
  /// pantalla: el router solo la crea si `esClienteMovil`.
  iniciarSesion('/iniciar-sesion'),

  /// Ruta SOLO del cliente móvil (plan móvil 1, M3): la pantalla móvil
  /// completa de "Registrarse". En la WEB el registro es un diálogo
  /// (`mostrarRegistro` bajo el pop-up de login) y no existe como ruta:
  /// el router solo la crea si `esClienteMovil`.
  registrarse('/registrarse'),

  /// RF-04 paso 1, ruta SOLO del cliente móvil: pantalla «Recuperar
  /// contraseña» abierta desde el login móvil. En la WEB es un pop-up del
  /// login y no existe como ruta.
  recuperarPassword('/recuperar-password'),

  /// Pública: pantalla «Contacto» (píldora de la barra pública).
  contacto('/contacto'),

  /// Pública: página «Novedades» (enlace de la barra pública).
  novedades('/novedades'),

  // RF-04 paso 2 (pública): abre el enlace del correo de recuperación
  restablecerPassword('/restablecer-password'),

  // RF-27 (pública): abre el enlace del correo de activación de una cuenta
  // interna (CU 3.3, cierre)
  activarCuenta('/activar-cuenta'),

  //paciente
  paciente('/paciente'),
  pacienteReservarOrden('/paciente/reservar-orden'),
  pacienteReservaConfirmada('/paciente/reserva-confirmada'),
  pacienteHistoriaClinica('/paciente/historia-clinica'),
  pacienteReservasVigentes('/paciente/reservas-vigentes'),

  /// Pestaña «Reservas» del paciente en MÓVIL (plan móvil 10, ETA 2): el
  /// listado RF-10/11 a página completa (`ReservasMovilView` con el VM
  /// autónomo) — reemplaza a la pestaña «Reservar» del tab bar. El wizard
  /// NO se redirige: `/paciente/reservar-orden` sigue siendo la ruta del
  /// wizard como pantalla apilada del shell. En WEB la ruta redirige a
  /// `pacienteReservasVigentes` (la pestaña nueva es SOLO móvil).
  pacienteReservas('/paciente/reservas'),

  pacientePerfil('/paciente/perfil'),
  pacientePreferencias('/paciente/preferencias'),
  pacienteSeguridad('/paciente/seguridad'),
  pacienteNovedades('/paciente/novedades'),

  /// «Mis pases» del paciente (web y móvil): pases otorgados y su vencimiento.
  pacientePases('/paciente/pases'),

  //funcionario
  funcionario('/funcionario'),
  funcionarioAltaTurno('/funcionario/alta-turno'),
  funcionarioSuspenderTurno('/funcionario/suspender-turno'),
  funcionarioHabilitarTurno('/funcionario/habilitar-turno'),
  funcionarioTurnosConsultorio('/funcionario/turnos-consultorio'),
  funcionarioEmitirOrden('/funcionario/emitir-orden'),
  funcionarioNovedades('/funcionario/novedades'),
  funcionarioPerfil('/funcionario/perfil'),
  funcionarioPreferencias('/funcionario/preferencias'),
  funcionarioSeguridad('/funcionario/seguridad'),

  //medico
  medico('/medico'),
  medicoRegistrarConsulta('/medico/registrar-consulta'),
  medicoOtorgarPase('/medico/otorgar-pase'),
  medicoTurnos('/medico/turnos'),

  /// Ruta anterior (las consultas se abrían desde «Mis turnos»): redirige a
  /// «Mis turnos».
  medicoConsultasTurno('/medico/turnos/:turnoId/consultas'),

  /// «Crear Consulta»: reservas emitidas sin consulta.
  medicoCrearConsulta('/medico/crear-consulta'),

  /// Formulario de la consulta de una reserva elegida en «Crear Consulta».
  medicoConsulta('/medico/crear-consulta/:reservaId'),

  /// Ruta anterior (el pase se otorgaba aparte de la consulta): redirige al
  /// formulario, que ahora tiene su sección de pases.
  medicoPaseConsulta('/medico/crear-consulta/:reservaId/pase'),

  /// Consulta elegida en «Otorgar pase»: sus datos y sus pases.
  medicoPasesConsulta('/medico/otorgar-pase/:consultaId'),

  /// Historia clínica de un paciente que reservó con el médico (desde «Mis
  /// turnos» o «Crear Consulta»). Query: `nombre`, `cedula` y `desde`.
  medicoHistoriaPaciente('/medico/historia-clinica/:pacienteId'),
  medicoNovedades('/medico/novedades'),
  medicoPerfil('/medico/perfil'),
  medicoPreferencias('/medico/preferencias'),
  medicoSeguridad('/medico/seguridad'),

  //administrador
  administrador('/administrador'),
  adminAltaConsultorios('/administrador/alta-consultorios'),
  adminAltaEspecialidades('/administrador/alta-especialidades'),
  adminAltaPacientes('/administrador/alta-pacientes'),
  adminAltaUsuarios('/administrador/alta-usuarios'),
  adminListadoEspecialidades('/administrador/listado-especialidades'),
  adminListadoUsuarios('/administrador/listado-usuarios'),
  adminListadoConsultorios('/administrador/listado-consultorios'),
  adminEstadisticas('/administrador/estadisticas'),
  adminAuditoria('/administrador/auditoria'),
  adminNovedades('/administrador/novedades'),
  adminPerfil('/administrador/perfil'),
  adminPreferencias('/administrador/preferencias'),
  adminSeguridad('/administrador/seguridad');

  const RutaApp(this.path);

  final String path;
}
