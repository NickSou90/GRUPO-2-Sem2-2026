class RechazoImportacion {
  const RechazoImportacion({required this.numeroFila, required this.motivo});

  final int numeroFila;
  final String motivo;

  factory RechazoImportacion.fromJson(Map<String, Object?> json) {
    final numeroFila = json['numeroFila'];
    final motivo = json['motivo'];
    if (numeroFila is! int || motivo is! String) {
      throw const FormatException(
        'El rechazo CSV no tiene el formato esperado.',
      );
    }
    return RechazoImportacion(numeroFila: numeroFila, motivo: motivo);
  }
}

class ReporteImportacion {
  const ReporteImportacion({
    required this.totalFilas,
    required this.filasDadasDeAlta,
    required this.rechazos,
  });

  final int totalFilas;
  final int filasDadasDeAlta;
  final List<RechazoImportacion> rechazos;

  int get filasRechazadas => rechazos.length;

  factory ReporteImportacion.fromJson(Map<String, Object?> json) {
    final totalFilas = json['totalFilas'];
    final filasDadasDeAlta = json['filasDadasDeAlta'];
    final rechazos = json['rechazos'];
    if (totalFilas is! int || filasDadasDeAlta is! int || rechazos is! List) {
      throw const FormatException(
        'El reporte de importación no tiene el formato esperado.',
      );
    }
    return ReporteImportacion(
      totalFilas: totalFilas,
      filasDadasDeAlta: filasDadasDeAlta,
      rechazos: rechazos
          .map((rechazo) {
            if (rechazo is! Map) {
              throw const FormatException(
                'Un rechazo del reporte no tiene el formato esperado.',
              );
            }
            return RechazoImportacion.fromJson(
              Map<String, Object?>.from(rechazo),
            );
          })
          .toList(growable: false),
    );
  }
}
