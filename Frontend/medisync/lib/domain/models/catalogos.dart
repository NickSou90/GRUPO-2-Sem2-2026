enum Perfil {
  paciente('Paciente'),
  medico('Médico'),
  funcionario('Funcionario'),
  administrador('Administrador');

  const Perfil(this.texto);
  final String texto;
}

// Campos de UsuarioDTO, EspecialidadDTO, ConsultorioDTO y PacienteDTO del proyecto.
class Usuario {
  const Usuario({
    required this.id,
    required this.cedula,
    required this.nombre,
    required this.apellido,
    required this.email,
    required this.perfil,
    this.genero,
    this.especialidadId,
  });

  final int id;
  final String cedula;
  final String nombre;
  final String apellido;
  final String email;
  final Perfil perfil;
  final String? genero;
  final int? especialidadId;

  factory Usuario.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final cedula = json['cedula'];
    final nombre = json['nombre'];
    final apellido = json['apellido'];
    final email = json['email'];
    final perfilValor = json['perfil'];
    final genero = json['genero'];
    final especialidadId = json['especialidadId'];

    if (id is! num ||
        cedula is! String ||
        nombre is! String ||
        apellido is! String ||
        email is! String) {
      throw const FormatException(
        'La respuesta del servidor contiene un usuario inválido.',
      );
    }

    Perfil perfil;
    if (perfilValor is String) {
      perfil = Perfil.values.firstWhere(
        (p) => p.name.toUpperCase() == perfilValor.toUpperCase(),
        orElse: () => Perfil.paciente,
      );
    } else {
      perfil = Perfil.paciente;
    }

    return Usuario(
      id: id.toInt(),
      cedula: cedula,
      nombre: nombre,
      apellido: apellido,
      email: email,
      perfil: perfil,
      genero: genero as String?,
      especialidadId: (especialidadId as num?)?.toInt(),
    );
  }
}

class Paciente {
  const Paciente({
    required this.id,
    required this.cedula,
    required this.nombre,
    required this.apellido,
    required this.email,
  });

  final int id;
  final String cedula;
  final String nombre;
  final String apellido;
  final String email;

  factory Paciente.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final cedula = json['cedula'];
    final nombre = json['nombre'];
    final apellido = json['apellido'];
    final email = json['email'];

    if (id is! num ||
        cedula is! String ||
        nombre is! String ||
        apellido is! String ||
        email is! String) {
      throw const FormatException(
        'La respuesta del servidor contiene un paciente inválido.',
      );
    }

    return Paciente(
      id: id.toInt(),
      cedula: cedula,
      nombre: nombre,
      apellido: apellido,
      email: email,
    );
  }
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
    this.ubicacion,
  });

  final int id;
  final int numero;
  final int piso;
  final String? ubicacion;

  factory Consultorio.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final numero = json['numero'];
    final piso = json['piso'];
    final ubicacion = json['ubicacion'];
    if (id is! num || numero is! num || piso is! num) {
      throw const FormatException(
        'La respuesta del servidor contiene un consultorio inválido.',
      );
    }
    return Consultorio(
      id: id.toInt(),
      numero: numero.toInt(),
      piso: piso.toInt(),
      ubicacion: ubicacion as String?,
    );
  }
}
