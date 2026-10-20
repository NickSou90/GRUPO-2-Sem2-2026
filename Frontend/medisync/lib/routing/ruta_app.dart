enum RutaApp {
  inicio('/'),
  paciente('/paciente'),
  medico('/medico'),
  funcionario('/funcionario'),
  administrador('/administrador'),
  adminAltaConsultorios('/administrador/alta-consultorios'),
  adminAltaEspecialidades('/administrador/alta-especialidades'),
  adminAltaPacientes('/administrador/alta-pacientes'),
  adminAltaUsuarios('/administrador/alta-usuarios'),
  adminListadoEspecialidades('/administrador/listado-especialidades'),
  adminListadoUsuarios('/administrador/listado-usuarios'),
  adminNovedades('/administrador/novedades');

  const RutaApp(this.path);

  final String path;
}
