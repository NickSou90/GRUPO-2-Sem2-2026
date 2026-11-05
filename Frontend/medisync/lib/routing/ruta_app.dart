enum RutaApp {
  inicio('/'),

  // RF-04 paso 2 (pública): abre el enlace del correo de recuperación
  restablecerPassword('/restablecer-password'),

  //paciente
  paciente('/paciente'),
  pacienteReservarOrden('/paciente/reservar-orden'),
  pacienteReservaConfirmada('/paciente/reserva-confirmada'),
  pacienteHistoriaClinica('/paciente/historia-clinica'),
  pacienteReservasVigentes('/paciente/reservas-vigentes'),
  pacientePerfil('/paciente/perfil'),

  //funcionario
  funcionario('/funcionario'),
  funcionarioAltaTurno('/funcionario/alta-turno'),
  funcionarioSuspenderTurno('/funcionario/suspender-turno'),
  funcionarioHabilitarTurno('/funcionario/habilitar-turno'),
  funcionarioTurnosConsultorio('/funcionario/turnos-consultorio'),
  funcionarioEmitirOrden('/funcionario/emitir-orden'),
  funcionarioNovedades('/funcionario/novedades'),
  funcionarioPerfil('/funcionario/perfil'),

  //medico
  medico('/medico'),
  medicoRegistrarConsulta('/medico/registrar-consulta'),
  medicoOtorgarPase('/medico/otorgar-pase'),
  medicoTurnos('/medico/turnos'),
  medicoConsultasTurno('/medico/turnos/:turnoId/consultas'),
  medicoConsulta('/medico/turnos/:turnoId/consultas/:reservaId'),
  medicoPaseConsulta('/medico/turnos/:turnoId/consultas/:reservaId/pase'),
  medicoNovedades('/medico/novedades'),
  medicoPerfil('/medico/perfil'),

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
  adminNovedades('/administrador/novedades'),
  adminPerfil('/administrador/perfil');

  const RutaApp(this.path);

  final String path;
}
