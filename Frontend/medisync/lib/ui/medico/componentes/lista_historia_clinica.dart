import 'package:flutter/material.dart';

import '../../../data/repositories/historia_clinica_medico_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/consulta_clinica.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../turnos/agenda_medica.dart' show DateUtilsAgenda;
import '../../../l10n/idioma_app.dart';

/// Consultas de la historia clínica de un paciente (RF-14), también las de
/// otros médicos, de la más reciente a la más vieja. Cada una se despliega
/// para ver motivo, diagnóstico, tratamiento y seguimiento. No se desplaza
/// sola: va dentro del scroll de la pantalla o del panel que la contiene.
class ListaHistoriaClinica extends StatefulWidget {
  const ListaHistoriaClinica({
    super.key,
    required this.pacienteId,
    required this.repositorio,
  });

  final int pacienteId;
  final HistoriaClinicaMedicoRepository repositorio;

  static String get textoVacio => textosActuales.medSinConsultasPaciente;

  @override
  State<ListaHistoriaClinica> createState() => _ListaHistoriaClinicaState();
}

class _ListaHistoriaClinicaState extends State<ListaHistoriaClinica> {
  List<ConsultaClinica> _consultas = const [];
  bool _cargando = true;
  String? _error;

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
      final consultas = await widget.repositorio.consultasDelPaciente(
        widget.pacienteId,
      );
      if (mounted) setState(() => _consultas = consultas);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppTheme.espacioLg,
    children: _contenido(),
  );

  List<Widget> _contenido() {
    if (_cargando) {
      return const [Center(child: CircularProgressIndicator())];
    }
    if (_error case final error?) {
      return [
        Tarjeta(
          padding: const EdgeInsets.all(AppTheme.espacioMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(error, style: AppTheme.textoErrorCampo),
              TextButton.icon(
                key: const Key('historia-medico-reintentar'),
                onPressed: _cargar,
                icon: const Icon(Icons.refresh),
                label: Text(textosActuales.comunReintentar),
              ),
            ],
          ),
        ),
      ];
    }
    if (_consultas.isEmpty) {
      return [
        Tarjeta(
          padding: EdgeInsets.all(AppTheme.espacioMd),
          child: Text(ListaHistoriaClinica.textoVacio),
        ),
      ];
    }
    return [
      Text(
        textosActuales.medConsultasCantidad(_consultas.length),
        style: AppTheme.textoAyudaCampo,
      ),
      for (final consulta in _consultas)
        _TarjetaConsulta(
          key: ValueKey('historia-consulta-${consulta.id}'),
          consulta: consulta,
          repositorio: widget.repositorio,
        ),
    ];
  }
}

/// Una consulta de la historia: al desplegarla pide su detalle clínico.
class _TarjetaConsulta extends StatefulWidget {
  const _TarjetaConsulta({
    super.key,
    required this.consulta,
    required this.repositorio,
  });

  final ConsultaClinica consulta;
  final HistoriaClinicaMedicoRepository repositorio;

  @override
  State<_TarjetaConsulta> createState() => _TarjetaConsultaState();
}

class _TarjetaConsultaState extends State<_TarjetaConsulta> {
  ConsultaClinica? _detalle;
  bool _cargando = false;
  String? _error;

  Future<void> _cargarDetalle() async {
    if (_detalle != null || _cargando) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final detalle = await widget.repositorio.detalle(widget.consulta.id);
      if (mounted) setState(() => _detalle = detalle);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } catch (_) {
      if (mounted) {
        setState(() => _error = textosActuales.medErrorDetalleConsulta);
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final consulta = widget.consulta;
    final diagnostico = consulta.diagnostico?.trim();
    return Tarjeta(
      padding: EdgeInsets.zero,
      child: Theme(
        // Sin las líneas que ExpansionTile dibuja al abrirse.
        data: Theme.of(context).copyWith(dividerColor: AppTheme.transparente),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppTheme.espacioMd,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppTheme.espacioMd,
            0,
            AppTheme.espacioMd,
            AppTheme.espacioMd,
          ),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          onExpansionChanged: (abierta) {
            if (abierta) _cargarDetalle();
          },
          title: Text(
            '${DateUtilsAgenda.fechaCorta(consulta.fecha)} · '
            '${consulta.especialidad}',
            style: AppTheme.etiquetaCampo,
          ),
          subtitle: Text(
            [
              consulta.medico,
              if (diagnostico != null && diagnostico.isNotEmpty)
                textosActuales.medDiagnosticoDato(diagnostico),
            ].join(' · '),
            style: AppTheme.textoAyudaCampo,
          ),
          children: [
            if (_cargando)
              const LinearProgressIndicator()
            else if (_error case final error?) ...[
              Text(error, style: AppTheme.textoErrorCampo),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _cargarDetalle,
                  icon: const Icon(Icons.refresh),
                  label: Text(textosActuales.comunReintentar),
                ),
              ),
            ] else if (_detalle case final detalle?) ...[
              _Dato(textosActuales.pacMotivoConsulta, detalle.motivo),
              _Dato(textosActuales.pacDiagnostico, detalle.diagnostico),
              _Dato(textosActuales.pacTratamientoIndicado, detalle.tratamiento),
              _Dato(textosActuales.pacInstruccionesSeguimiento, detalle.instrucciones),
              // Campo opcional: solo si el médico lo completó.
              if (detalle.otrosDatos != null)
                _Dato(textosActuales.pacOtrosDatos, detalle.otrosDatos),
            ],
          ],
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.etiqueta, this.texto);

  final String etiqueta;
  final String? texto;

  @override
  Widget build(BuildContext context) {
    final valor = texto?.trim();
    return Padding(
      padding: const EdgeInsets.only(top: AppTheme.espacioSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTheme.espacioXs,
        children: [
          Text(etiqueta, style: AppTheme.etiquetaCampo),
          SelectableText(
            valor == null || valor.isEmpty ? '—' : valor,
            style: AppTheme.textoAyudaCampo,
          ),
        ],
      ),
    );
  }
}
