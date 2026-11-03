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

  factory Especialidad.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final nombre = json['nombre'];
    final descripcion = json['descripcion'];
    final requierePase = json['requierePase'];
    if (id is! num ||
        nombre is! String ||
        (descripcion != null && descripcion is! String) ||
        requierePase is! bool) {
      throw const FormatException(
        'La respuesta del servidor contiene una especialidad inválida.',
      );
    }

    return Especialidad(
      id: id.toInt(),
      nombre: nombre,
      descripcion: descripcion as String? ?? '',
      requierePase: requierePase,
    );
  }
}

class Consultorio {
  const Consultorio({
    required this.id,
    required this.numero,
    required this.piso,
    this.ubicacion = '',
  });

  final int id;
  final int numero;
  final int piso;
  final String ubicacion;

  factory Consultorio.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final numero = json['numero'];
    final piso = json['piso'];
    final ubicacion = json['ubicacion'];
    if (id is! num ||
        numero is! num ||
        piso is! num ||
        (ubicacion != null && ubicacion is! String)) {
      throw const FormatException(
        'La respuesta del servidor contiene un consultorio inválido.',
      );
    }

    return Consultorio(
      id: id.toInt(),
      numero: numero.toInt(),
      piso: piso.toInt(),
      ubicacion: ubicacion as String? ?? '',
    );
  }
}
