import 'dart:convert';
import 'dart:typed_data';

import 'url_foto.dart';

class ReservaParaEmision {
  const ReservaParaEmision({
    required this.identificador,
    required this.numero,
    required this.fecha,
    required this.hora,
    required this.paciente,
    required this.cedula,
    required this.especialidad,
    required this.medico,
    required this.consultorio,
    required this.estado,
    this.urlFotoPaciente,
    this.urlFotoMedico,
  });

  final int identificador;
  final int numero;
  final String fecha;
  final String hora;
  final String paciente;
  final String cedula;
  final String especialidad;
  final String medico;
  final String consultorio;
  final String estado;

  /// URLs firmadas (duran pocos minutos) de las fotos; `null` sin foto.
  final String? urlFotoPaciente;
  final String? urlFotoMedico;

  DateTime get fechaHoraReserva {
    final fechaHora = DateTime.tryParse('${fecha}T$hora');
    if (fechaHora == null) {
      throw const FormatException(
        'El servidor devolvió una fecha u hora de reserva inválida.',
      );
    }
    return fechaHora;
  }

  bool puedeEmitirseEn(DateTime ahora) =>
      estado == 'RESERVADO' &&
      !ahora.isAfter(fechaHoraReserva.subtract(const Duration(minutes: 15)));

  factory ReservaParaEmision.fromJson(Map<String, Object?> json) {
    final identificador = json['identificador'];
    final numero = json['numero'];
    final requiredStrings = {
      'fecha': json['fecha'],
      'hora': json['hora'],
      'paciente': json['paciente'],
      'cedula': json['cedula'],
      'especialidad': json['especialidad'],
      'medico': json['medico'],
      'consultorio': json['consultorio'],
      'estado': json['estado'],
    };
    if (identificador is! num ||
        numero is! num ||
        requiredStrings.values.any((value) => value is! String)) {
      throw const FormatException(
        'El servidor devolvió una reserva con datos incompletos.',
      );
    }

    final fecha = json['fecha']! as String;
    final hora = json['hora']! as String;
    if (DateTime.tryParse('${fecha}T$hora') == null) {
      throw const FormatException(
        'El servidor devolvió una fecha u hora de reserva inválida.',
      );
    }

    return ReservaParaEmision(
      identificador: identificador.toInt(),
      numero: numero.toInt(),
      fecha: fecha,
      hora: hora,
      paciente: json['paciente']! as String,
      cedula: json['cedula']! as String,
      especialidad: json['especialidad']! as String,
      medico: json['medico']! as String,
      consultorio: json['consultorio']! as String,
      estado: json['estado']! as String,
      urlFotoPaciente: urlFotoDe(json['urlFotoPaciente']),
      urlFotoMedico: urlFotoDe(json['urlFotoMedico']),
    );
  }
}

class OrdenEmitida {
  const OrdenEmitida({
    required this.reservaId,
    required this.nombreArchivo,
    required this.pdf,
  });

  final int reservaId;
  final String nombreArchivo;
  final Uint8List pdf;

  factory OrdenEmitida.fromJson(Map<String, Object?> json) {
    final reserva = json['reserva'];
    final nombreArchivo = json['nombreArchivo'];
    final pdfBase64 = json['pdf'];
    if (reserva is! Map ||
        nombreArchivo is! String ||
        nombreArchivo.trim().isEmpty ||
        pdfBase64 is! String) {
      throw const FormatException(
        'El servidor devolvió una orden emitida con formato inválido.',
      );
    }
    final reservaJson = Map<String, Object?>.from(reserva);
    final reservaId = reservaJson['id'];
    if (reservaId is! num) {
      throw const FormatException(
        'La orden emitida no contiene un identificador válido.',
      );
    }
    try {
      final pdf = base64Decode(pdfBase64);
      if (pdf.isEmpty) throw const FormatException('El PDF está vacío.');
      return OrdenEmitida(
        reservaId: reservaId.toInt(),
        nombreArchivo: nombreArchivo,
        pdf: pdf,
      );
    } on FormatException {
      throw const FormatException(
        'El servidor devolvió un PDF con formato inválido.',
      );
    }
  }
}
