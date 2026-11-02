enum RutaApp {
  inicio('/'),

  //paciente
  paciente('/paciente'),
  pacienteReservarOrden('/paciente/reservar-orden'),
  pacienteReservaConfirmada('/paciente/reserva-confirmada'),
  pacienteHistoriaClinica('/paciente/historia-clinica'),
  pacienteReservasVigentes('/paciente/reservas-vigentes'),
  pacientePerfil('/paciente/perfil'),
  pacienteNovedades('/paciente/novedades'),

  //funcionario
  funcionario('/funcionario'),
  funcionarioAltaTurno('/funcionario/alta-turno'),
  funcionarioSuspenderTurno('/funcionario/suspender-turno'),
  funcionarioEmitirOrden('/funcionario/emitir-orden'),
  funcionarioNovedades('/funcionario/novedades'),
  funcionarioPerfil('/funcionario/perfil'),

  //medico
  medico('/medico'),
  medicoRegistrarConsulta('/medico/registrar-consulta'),
  medicoOtorgarPase('/medico/otorgar-pase'),
  medicoTurnos('/medico/turnos'),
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
  adminNovedades('/administrador/novedades'),
  adminPerfil('/administrador/perfil');

  const RutaApp(this.path);

  final String path;
}
