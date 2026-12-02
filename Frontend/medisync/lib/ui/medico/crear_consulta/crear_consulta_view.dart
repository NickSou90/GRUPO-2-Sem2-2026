import 'package:flutter/material.dart';

import '../../../data/repositories/agenda_medica_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/busqueda_texto.dart';
import '../../../domain/models/agenda.dart';
import '../../../domain/models/turno.dart' show DiaSemana;
import '../../componentes/avatar_usuario.dart';
import '../../componentes/pagina_contenido.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../turnos/agenda_medica.dart';

/// «Crear consulta» del médico (CU 5.1): las reservas de sus turnos con la
/// orden ya emitida en ventanilla, del día de hoy (la consulta se registra el
/// mismo día), que todavía no tienen consulta. El médico elige al paciente y
/// se abre el formulario.
///
/// La lista queda guardada en [agenda] (`paraConsulta`) para que la ruta del
/// formulario encuentre la reserva elegida.
class CrearConsultaView extends StatefulWidget {
  const CrearConsultaView({
    super.key,
    required this.agenda,
    required this.repositorio,
    required this.onSeleccionar,
    this.onVerHistoria,
    this.hoy,
  });

  final AgendaMedica agenda;
  final ReservasParaConsultaRepository repositorio;
  final ValueChanged<ReservaOrden> onSeleccionar;

  /// Abre la historia clínica del paciente de la reserva; null → sin botón.
  final ValueChanged<ReservaOrden>? onVerHistoria;

  /// Reloj para tests; null → hoy.
  final DateTime? hoy;

  static const titulo = 'Crear consulta';
  static const descripcion =
      'Reservas de hoy con la orden emitida que todavía no tienen consulta. '
      'La consulta se registra el mismo día de la reserva. Elige al paciente '
      'para registrarla.';
  static const textoVacio =
      'No hay reservas de hoy con la orden emitida pendientes de consulta.';
  static const textoSinCoincidencias =
      'Ningún paciente coincide con la búsqueda.';

  @override
  State<CrearConsultaView> createState() => _CrearConsultaViewState();
}

class _CrearConsultaViewState extends State<CrearConsultaView> {
  bool _cargando = true;
  String? _error;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final reservas = await widget.repositorio.listar();
      if (!mounted) return;
      setState(() => widget.agenda.paraConsulta = reservas);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  List<ReservaOrden> get _filtradas {
    final texto = _busqueda.trim();
    final digitos = texto.replaceAll(RegExp(r'[^0-9]'), '');
    return [
      for (final reserva in widget.agenda.paraConsulta)
        if (texto.isEmpty ||
            contieneBusqueda(reserva.paciente ?? '', texto) ||
            (digitos.isNotEmpty &&
                (reserva.cedulaPaciente ?? '')
                    .replaceAll(RegExp(r'[^0-9]'), '')
                    .contains(digitos)))
          reserva,
    ];
  }

  String _etiquetaDia(DateTime fecha) {
    final ahora = widget.hoy ?? DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final dias = hoy.difference(fecha).inDays;
    final nombre =
        '${DiaSemana.values[fecha.weekday - 1].etiqueta} '
        '${DateUtilsAgenda.fechaCorta(fecha)}';
    return switch (dias) {
      0 => 'Hoy · $nombre',
      1 => 'Ayer · $nombre',
      _ => nombre,
    };
  }

  Widget _contenido() {
    if (_cargando && widget.agenda.paraConsulta.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(AppTheme.espacioLg),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final error = _error;
    if (error != null) {
      return Tarjeta(
        padding: const EdgeInsets.all(AppTheme.espacioMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(error, style: AppTheme.textoErrorCampo),
            TextButton.icon(
              key: const Key('crear-consulta-reintentar'),
              onPressed: _cargar,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }
    if (widget.agenda.paraConsulta.isEmpty) {
      return const Tarjeta(
        padding: EdgeInsets.all(AppTheme.espacioMd),
        child: Text(CrearConsultaView.textoVacio),
      );
    }
    final filtradas = _filtradas;
    final porDia = <DateTime, List<ReservaOrden>>{};
    for (final reserva in filtradas) {
      porDia.putIfAbsent(reserva.fecha, () => []).add(reserva);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioMd,
      children: [
        TextField(
          key: const Key('crear-consulta-buscar'),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            labelText: 'Buscar paciente por nombre o cédula',
          ),
          onChanged: (valor) => setState(() => _busqueda = valor),
        ),
        Text(
          '${filtradas.length} '
          '${filtradas.length == 1 ? 'reserva pendiente' : 'reservas pendientes'}',
          style: AppTheme.textoAyudaCampo,
        ),
        if (filtradas.isEmpty)
          const Text(CrearConsultaView.textoSinCoincidencias)
        else
          for (final MapEntry(key: dia, value: reservas) in porDia.entries)
            Tarjeta(
              padding: const EdgeInsets.all(AppTheme.espacioMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_etiquetaDia(dia), style: AppTheme.tituloSeccion),
                  const SizedBox(height: AppTheme.espacioSm),
                  for (final (i, reserva) in reservas.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    _FilaReserva(
                      reserva: reserva,
                      onTap: () => widget.onSeleccionar(reserva),
                      onVerHistoria:
                          widget.onVerHistoria == null ||
                              reserva.pacienteId == null
                          ? null
                          : () => widget.onVerHistoria!(reserva),
                    ),
                  ],
                ],
              ),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: CrearConsultaView.titulo,
    descripcion: CrearConsultaView.descripcion,
    child: _contenido(),
  );
}

class _FilaReserva extends StatelessWidget {
  const _FilaReserva({
    required this.reserva,
    required this.onTap,
    this.onVerHistoria,
  });

  final ReservaOrden reserva;
  final VoidCallback onTap;
  final VoidCallback? onVerHistoria;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, restricciones) {
      final conFoto =
          restricciones.maxWidth >= AppTheme.anchoMinimoConFotoLista;
      return ListTile(
        key: ValueKey('crear-consulta-reserva-${reserva.id}'),
        contentPadding: EdgeInsets.zero,
        leading: conFoto
            ? AvatarPersona(
                url: reserva.urlFotoPaciente,
                nombre: reserva.paciente ?? '',
                radio: AppTheme.radioAvatarLista,
              )
            : null,
        title: Text(
          reserva.paciente ?? 'Paciente sin nombre disponible',
          style: AppTheme.etiquetaCampo,
        ),
        subtitle: Text(
          [
            if (reserva.cedulaPaciente case final ci?) 'CI $ci',
            reserva.hora ?? 'Horario no informado',
            'Número ${reserva.numero}',
            reserva.especialidad,
            reserva.consultorio,
          ].whereType<String>().join(' · '),
          style: AppTheme.textoAyudaCampo,
        ),
        trailing: onVerHistoria == null
            ? const Icon(Icons.chevron_right)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: ValueKey('historia-paciente-${reserva.id}'),
                    tooltip: 'Ver historia clínica',
                    onPressed: onVerHistoria,
                    icon:  Icon(
                      Icons.history_edu,
                      color: AppTheme.paleta(context).primario,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
        onTap: onTap,
      );
    },
  );
}
