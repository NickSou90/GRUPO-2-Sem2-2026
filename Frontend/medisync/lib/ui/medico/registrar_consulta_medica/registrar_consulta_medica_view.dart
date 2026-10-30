import 'package:flutter/material.dart';

import '../../../domain/models/agenda.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes/abrir_historial_clinico.dart';
import '../componentes/contexto_consulta.dart';
import '../turnos/agenda_medica.dart';

class RegistrarConsultaMedicaView extends StatefulWidget {
  const RegistrarConsultaMedicaView({
    super.key,
    required this.reserva,
    required this.borrador,
    required this.onVolver,
    required this.onOtorgarPase,
  });

  final ReservaOrden reserva;
  final BorradorConsulta borrador;
  final VoidCallback onVolver;
  final VoidCallback onOtorgarPase;

  @override
  State<RegistrarConsultaMedicaView> createState() =>
      _RegistrarConsultaMedicaViewState();
}

class _RegistrarConsultaMedicaViewState
    extends State<RegistrarConsultaMedicaView> {
  final _formKey = GlobalKey<FormState>();
  late final _motivo = TextEditingController(text: widget.borrador.motivo);
  late final _diagnostico = TextEditingController(
    text: widget.borrador.diagnostico,
  );
  late final _tratamiento = TextEditingController(
    text: widget.borrador.tratamiento,
  );
  late final _seguimiento = TextEditingController(
    text: widget.borrador.seguimiento,
  );

  @override
  void dispose() {
    _motivo.dispose();
    _diagnostico.dispose();
    _tratamiento.dispose();
    _seguimiento.dispose();
    super.dispose();
  }

  void _conservar() {
    final borrador = widget.borrador;
    borrador.motivo = _motivo.text;
    borrador.diagnostico = _diagnostico.text;
    borrador.tratamiento = _tratamiento.text;
    borrador.seguimiento = _seguimiento.text;
    setState(() => borrador.validada = false);
  }

  void _limpiar() {
    _motivo.clear();
    _diagnostico.clear();
    _tratamiento.clear();
    _seguimiento.clear();
    _formKey.currentState?.reset();
    _conservar();
  }

  void _confirmar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => widget.borrador.validada = true);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final padding = EdgeInsets.all(
        constraints.maxWidth < AppTheme.anchoMovil
            ? AppTheme.espacioMd
            : AppTheme.espacioLg,
      );
      return SingleChildScrollView(
        padding: padding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTheme.anchoFormularioAmplio,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppTheme.espacioLg,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: widget.onVolver,
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Volver a Mis turnos'),
                  ),
                ),
                const Text(
                  'Registrar datos de consulta médica',
                  style: AppTheme.tituloPagina,
                ),
                ContextoConsulta(reserva: widget.reserva),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: historialClinicoEnPestanaDisponible
                        ? abrirHistorialClinico
                        : null,
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Ver historial clínico'),
                  ),
                ),
                const Text(
                  'Los datos se conservan solo durante esta sesión. Todavía no se guardan en la historia clínica.',
                  style: AppTheme.textoAyudaCampo,
                ),
                Tarjeta(
                  padding: padding,
                  child: Form(
                    key: _formKey,
                    onChanged: _conservar,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppTheme.espacioLg,
                      children: [
                        const Text(
                          'Datos de la consulta realizada',
                          style: AppTheme.tituloSeccion,
                        ),
                        _campo(
                          'Motivo de la consulta',
                          _motivo,
                          'Describí el motivo expresado por el paciente.',
                        ),
                        _campo(
                          'Diagnóstico',
                          _diagnostico,
                          'Indicá el diagnóstico y los hallazgos clínicos.',
                        ),
                        _campo(
                          'Tratamiento indicado',
                          _tratamiento,
                          'Indicá medicamentos, dosis o procedimientos.',
                        ),
                        _campo(
                          'Instrucciones de seguimiento',
                          _seguimiento,
                          'Indicá cuidados, pautas de alarma y próximo control.',
                        ),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final acciones = [
                              OutlinedButton.icon(
                                onPressed: _limpiar,
                                icon: const Icon(
                                  Icons.cleaning_services_outlined,
                                ),
                                label: const Text('Limpiar'),
                              ),
                              FilledButton.icon(
                                onPressed: _confirmar,
                                icon: const Icon(Icons.check_circle_outline),
                                label: const Text(
                                  'Confirmar datos de consulta',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ];
                            if (constraints.maxWidth <
                                AppTheme.anchoFormulario) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: AppTheme.espacioSm,
                                children: acciones.reversed.toList(),
                              );
                            }
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              spacing: AppTheme.espacioMd,
                              children: [
                                for (final accion in acciones)
                                  Flexible(child: accion),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                Tarjeta(
                  padding: padding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppTheme.espacioMd,
                    children: [
                      const Text(
                        'Pase a especialidad · opcional',
                        style: AppTheme.tituloSeccion,
                      ),
                      Text(
                        widget.borrador.validada
                            ? 'Datos confirmados para esta sesión. Podés preparar un pase para esta consulta.'
                            : 'Completá y confirmá los datos de esta consulta para continuar con el pase.',
                        style: AppTheme.descripcionPagina,
                      ),
                      if (widget.borrador.paseValidado)
                        const Text(
                          'Hay un pase preparado para esta consulta.',
                          style: AppTheme.textoAyudaCampo,
                        ),
                      OutlinedButton.icon(
                        onPressed: widget.borrador.validada
                            ? widget.onOtorgarPase
                            : null,
                        icon: const Icon(Icons.north_east),
                        label: Text(
                          widget.borrador.paseValidado
                              ? 'Ver pase preparado'
                              : 'Otorgar pase',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _campo(
    String etiqueta,
    TextEditingController controller,
    String ayuda,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppTheme.espacioSm,
    children: [
      Text.rich(
        TextSpan(
          text: etiqueta,
          children: const [
            TextSpan(text: ' *', style: AppTheme.indicadorObligatorio),
          ],
        ),
        style: AppTheme.etiquetaCampo,
      ),
      TextFormField(
        controller: controller,
        minLines: 3,
        maxLines: 4,
        decoration: InputDecoration(hintText: ayuda),
        validator: (valor) => valor == null || valor.trim().isEmpty
            ? 'Completá este campo.'
            : null,
      ),
    ],
  );
}
