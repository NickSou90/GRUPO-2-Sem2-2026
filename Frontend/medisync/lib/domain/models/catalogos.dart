enum Perfil {
  paciente('Paciente'),
  medico('Médico'),
  funcionario('Funcionario'),
  administrador('Administrador');

  const Perfil(this.texto);
  final String texto;
}

// Campos de UsuarioDTO, EspecialidadDTO y ConsultorioDTO del proyecto.
class Usuario {
  const Usuario({
    required this.id,
    required this.cedula,
    required this.nombre,
    required this.apellido,
    required this.email,
    required this.perfil,
    this.genero,
  });

  final int id;
  final String cedula;
  final String nombre;
  final String apellido;
  final String email;
  final Perfil perfil;
  final String? genero;
}

class Especialidad {
  const Especialidad({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.requierePase,
  });

  final int id;
  final String nombre;
  final String descripcion;
  final bool requierePase;
}

class Consultorio {
  const Consultorio({
    required this.id,
    required this.numero,
    required this.piso,
  });

  final int id;
  final int numero;
  final int piso;
}
