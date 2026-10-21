enum RutaApp {
  inicio('/'),
  paciente('/paciente'),
  medico('/medico'),
  funcionario('/funcionario'),
  administrador('/administrador'),
  funcionarioSuspenderTurno('/funcionario/suspender-turno');

  const RutaApp(this.path);

  final String path;
}
