enum RutaApp {
  inicio('/'),
  paciente('/paciente'),
  medico('/medico'),
  funcionario('/funcionario'),
  funcionarioAltaTurno('/funcionario/alta-turno'),
  administrador('/administrador');

  const RutaApp(this.path);

  final String path;
}
