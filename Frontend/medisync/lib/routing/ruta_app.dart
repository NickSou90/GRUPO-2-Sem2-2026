enum RutaApp {
  inicio('/'),
  paciente('/paciente'),
  medico('/medico'),
  funcionario('/funcionario'),
  administrador('/administrador');

  const RutaApp(this.path);

  final String path;
}
