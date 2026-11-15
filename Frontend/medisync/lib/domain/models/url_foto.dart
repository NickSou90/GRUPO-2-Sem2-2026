/// URL de foto de perfil de un DTO del backend: `null` si falta, no es texto
/// o está vacía (el backend manda `null` cuando no hay foto o no la pudo
/// firmar). Las URLs son firmadas y duran pocos minutos.
String? urlFotoDe(Object? valor) =>
    valor is String && valor.trim().isNotEmpty ? valor : null;
