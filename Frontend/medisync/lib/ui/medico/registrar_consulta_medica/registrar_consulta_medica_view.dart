import 'package:flutter/material.dart';

import '../../../data/repositories/consulta_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/banner_mensaje.dart';
import '../../../domain/models/agenda.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../turnos/agenda_medica.dart';
import 'consulta_agenda_view.dart';

class RegistrarConsultaMedicaView extends StatefulWidget {
  const RegistrarConsultaMedicaView({
    super.key,
    this.repositorio,
    this.sesion,
    this.idReservaInicial,
    this.cedulaPacienteInicial,
  }) : _agenda = null;

  const RegistrarConsultaMedicaView.agenda({
    super.key,
    required ReservaOrden reserva,
    required BorradorConsulta borrador,
    required VoidCallback onVolver,
    required VoidCallback onOtorgarPase,
  }) : _agenda = (
         reserva: reserva,
         borrador: borrador,
         onVolver: onVolver,
         onOtorgarPase: onOtorgarPase,
       ),
       repositorio = null,
       sesion = null,
       idReservaInicial = null,
       cedulaPacienteInicial = null;

  final ({
    ReservaOrden reserva,
    BorradorConsulta borrador,
    VoidCallback onVolver,
    VoidCallback onOtorgarPase,
  })?
  _agenda;

  final ConsultaRepository? repositorio;

  /// Sesión del app (CU 1.1), que alimenta al `TokenProviderSesion` dentro de
  /// `crearConsultaRepository`; `null` en tests (que inyectan su fake repo y
  /// jamás tocan el cable de la fábrica).
  final SesionActual? sesion;
  final int? idReservaInicial;
  final String? cedulaPacienteInicial;

  @override
  State<RegistrarConsultaMedicaView> createState() =>
      _RegistrarConsultaMedicaViewState();
}

class _RegistrarConsultaMedicaViewState
    extends State<RegistrarConsultaMedicaView> {
  final _formKey = GlobalKey<FormState>();

  late final _cedulaController = TextEditingController(
    text: widget.cedulaPacienteInicial,
  );
  late final _reservaController = TextEditingController(
    text: widget.idReservaInicial?.toString(),
  );
  final _motivoController = TextEditingController();
  final _diagnosticoController = TextEditingController();
  final _tratamientoController = TextEditingController();
  final _seguimientoController = TextEditingController();
  final _otrosDatosController = TextEditingController();

  final _cedulaFocusNode = FocusNode();
  final _reservaFocusNode = FocusNode();
  final _motivoFocusNode = FocusNode();
  final _diagnosticoFocusNode = FocusNode();
  final _tratamientoFocusNode = FocusNode();
  final _seguimientoFocusNode = FocusNode();
  final _otrosDatosFocusNode = FocusNode();

  late final ConsultaRepository _repositorio =
      widget.repositorio ?? crearConsultaRepository(sesion: widget.sesion);

  bool _guardando = false;
  (TipoBanner, String)? _banner;

  @override
  void dispose() {
    _cedulaController.dispose();
    _reservaController.dispose();
    _motivoController.dispose();
    _diagnosticoController.dispose();
    _tratamientoController.dispose();
    _seguimientoController.dispose();
    _otrosDatosController.dispose();

    _cedulaFocusNode.dispose();
    _reservaFocusNode.dispose();
    _motivoFocusNode.dispose();
    _diagnosticoFocusNode.dispose();
    _tratamientoFocusNode.dispose();
    _seguimientoFocusNode.dispose();
    _otrosDatosFocusNode.dispose();
    super.dispose();
  }

  void _limpiar({bool limpiarBanner = true}) {
    _formKey.currentState?.reset();
    _cedulaController.clear();
    _reservaController.clear();
    _motivoController.clear();
    _diagnosticoController.clear();
    _tratamientoController.clear();
    _seguimientoController.clear();
    _otrosDatosController.clear();
    if (limpiarBanner) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      setState(() {
        _banner = null;
      });
    }
  }

  Future<void> _confirmar() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _guardando = true;
      _banner = null;
    });

    try {
      final cedula = _cedulaController.text.replaceAll(RegExp(r'[^0-9]'), '');
      final idReserva = int.parse(_reservaController.text.trim());
      final motivo = _motivoController.text.trim();
      final diagnostico = _diagnosticoController.text.trim();
      final tratamiento = _tratamientoController.text.trim();
      final seguimiento = _seguimientoController.text.trim();
      final otrosDatos = _otrosDatosController.text.trim().isEmpty
          ? null
          : _otrosDatosController.text.trim();

      final consulta = await _repositorio.registrarConsulta(
        cedulaPaciente: cedula,
        idReserva: idReserva,
        motivoConsulta: motivo,
        diagnostico: diagnostico,
        tratamientoIndicado: tratamiento,
        instruccionesSeguimiento: seguimiento,
        otrosDatos: otrosDatos,
      );

      if (!mounted) return;
      setState(() {
        _banner = (
          TipoBanner.exito,
          'Consulta médica #${consulta.id} registrada con éxito.',
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Consulta médica #${consulta.id} registrada con éxito.',
          ),
          backgroundColor: AppTheme.exito,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _limpiar(limpiarBanner: false);
    } on ApiError catch (error) {
      if (!mounted) return;
      setState(() {
        _banner = (TipoBanner.error, error.mensajeDeBackend);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.mensajeDeBackend),
          backgroundColor: AppTheme.peligro,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final mensaje =
          'Ocurrió un error inesperado al registrar la consulta: $error';
      setState(() {
        _banner = (TipoBanner.error, mensaje);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mensaje),
          backgroundColor: AppTheme.peligro,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  Widget _buildEtiqueta(String texto, {FocusNode? focusNode}) {
    final contenido = Text(texto, style: AppTheme.etiquetaCampo);

    if (focusNode == null) return contenido;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => focusNode.requestFocus(),
        child: contenido,
      ),
    );
  }

  Widget _buildCampo({
    required String etiqueta,
    required FocusNode focusNode,
    required Widget campo,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppTheme.espacioSm,
      children: [
        _buildEtiqueta(etiqueta, focusNode: focusNode),
        campo,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final agenda = widget._agenda;
    if (agenda != null) {
      return ConsultaAgendaView(
        reserva: agenda.reserva,
        borrador: agenda.borrador,
        onVolver: agenda.onVolver,
        onOtorgarPase: agenda.onOtorgarPase,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final esMovil = constraints.maxWidth < AppTheme.anchoMovil;
        final paddingResponsivo = EdgeInsets.all(
          esMovil ? AppTheme.espacioMd : AppTheme.espacioLg,
        );

        return SingleChildScrollView(
          padding: paddingResponsivo,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.anchoFormularioAmplio,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppTheme.espacioLg,
                children: [
                  // Encabezado superior
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppTheme.espacioXs,
                    children: [
                      Text(
                        'MÉDICO · CONSULTA CLÍNICA',
                        style: AppTheme.migaCategoria,
                      ),
                      Text(
                        'Registrar datos de consulta médica',
                        style: AppTheme.tituloPagina,
                      ),
                      Text(
                        'Registra en la historia clínica del paciente los datos de la consulta realizada e indica diagnóstico, tratamiento y seguimiento.',
                        style: AppTheme.descripcionPagina,
                      ),
                    ],
                  ),

                  if (_banner case final banner?)
                    BannerMensaje(tipo: banner.$1, texto: banner.$2),

                  // Tarjeta principal
                  Tarjeta(
                    padding: paddingResponsivo,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppTheme.espacioLg,
                        children: [
                          // Cabecera interna: Título y separador
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: AppTheme.espacioMd,
                            children: [
                              Text(
                                'Datos de la consulta realizada',
                                style: AppTheme.tituloSeccion,
                              ),
                              Divider(),
                            ],
                          ),

                          // Cédula de identidad del paciente
                          _buildCampo(
                            etiqueta: 'Cédula de identidad del paciente *',
                            focusNode: _cedulaFocusNode,
                            campo: TextFormField(
                              controller: _cedulaController,
                              focusNode: _cedulaFocusNode,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                hintText: 'Si la cédula es 1.234.567-8, ingresa: 12345678',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Ingrese la cédula del paciente';
                                }
                                if (!RegExp(r'^[0-9.\-\s]+$')
                                    .hasMatch(val.trim())) {
                                  return 'Ingrese la cédula usando solo números, puntos o guion';
                                }
                                final soloDigitos = val.replaceAll(
                                  RegExp(r'[^0-9]'),
                                  '',
                                );
                                if (soloDigitos.length < 7 ||
                                    soloDigitos.length > 8) {
                                  return 'La cédula debe contener 7 u 8 dígitos numéricos';
                                }
                                return null;
                              },
                            ),
                          ),

                          // Identificador de la reserva
                          _buildCampo(
                            etiqueta: 'Identificador de la reserva *',
                            focusNode: _reservaFocusNode,
                            campo: TextFormField(
                              controller: _reservaController,
                              focusNode: _reservaFocusNode,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                hintText: 'Ej. 28',
                                prefixIcon: Icon(
                                  Icons.confirmation_number_outlined,
                                ),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Ingrese el identificador de la reserva';
                                }
                                final n = int.tryParse(val.trim());
                                if (n == null || n <= 0) {
                                  return 'Ingrese un identificador de reserva válido';
                                }
                                return null;
                              },
                            ),
                          ),

                          // Motivo de la consulta
                          _buildCampo(
                            etiqueta: 'Motivo de la consulta *',
                            focusNode: _motivoFocusNode,
                            campo: TextFormField(
                              controller: _motivoController,
                              focusNode: _motivoFocusNode,
                              minLines: 3,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Describa el motivo expresado por el paciente o causa de la atención...',
                              ),
                              validator: (val) =>
                                  val == null || val.trim().isEmpty
                                  ? 'Ingrese el motivo de la consulta'
                                  : null,
                            ),
                          ),

                          // Diagnóstico
                          _buildCampo(
                            etiqueta: 'Diagnóstico *',
                            focusNode: _diagnosticoFocusNode,
                            campo: TextFormField(
                              controller: _diagnosticoController,
                              focusNode: _diagnosticoFocusNode,
                              minLines: 3,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Diagnóstico clínico, hallazgos médicos o impresión diagnóstica...',
                              ),
                              validator: (val) =>
                                  val == null || val.trim().isEmpty
                                  ? 'Ingrese el diagnóstico'
                                  : null,
                            ),
                          ),

                          // Tratamiento indicado
                          _buildCampo(
                            etiqueta: 'Tratamiento indicado *',
                            focusNode: _tratamientoFocusNode,
                            campo: TextFormField(
                              controller: _tratamientoController,
                              focusNode: _tratamientoFocusNode,
                              minLines: 3,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Medicamentos, dosis, pautas terapéuticas o procedimientos a seguir...',
                              ),
                              validator: (val) =>
                                  val == null || val.trim().isEmpty
                                  ? 'Ingrese el tratamiento indicado'
                                  : null,
                            ),
                          ),

                          // Instrucciones de seguimiento
                          _buildCampo(
                            etiqueta: 'Instrucciones de seguimiento *',
                            focusNode: _seguimientoFocusNode,
                            campo: TextFormField(
                              controller: _seguimientoController,
                              focusNode: _seguimientoFocusNode,
                              minLines: 3,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Pautas de alarma, cuidados complementarios, fecha prevista de próximo control...',
                              ),
                              validator: (val) =>
                                  val == null || val.trim().isEmpty
                                  ? 'Ingrese las instrucciones de seguimiento'
                                  : null,
                            ),
                          ),

                          // Otros datos u observaciones (opcional)
                          _buildCampo(
                            etiqueta: 'Otros datos u observaciones (Opcional)',
                            focusNode: _otrosDatosFocusNode,
                            campo: TextFormField(
                              controller: _otrosDatosController,
                              focusNode: _otrosDatosFocusNode,
                              minLines: 2,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Observaciones complementarias, antecedentes relevantes...',
                              ),
                            ),
                          ),

                          // Separador antes de botones
                          const Divider(),

                          // Botones de acción (responsivos)
                          if (esMovil)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: AppTheme.espacioSm,
                              children: [
                                FilledButton.icon(
                                  onPressed: _guardando ? null : _confirmar,
                                  icon: _guardando
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppTheme.superficie,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.check_circle_outline,
                                          size: 18,
                                        ),
                                  label: Text(
                                    _guardando
                                        ? 'Registrando consulta...'
                                        : 'Confirmar y registrar consulta',
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _guardando
                                      ? null
                                      : () => _limpiar(),
                                  icon: const Icon(
                                    Icons.cleaning_services_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Limpiar'),
                                ),
                              ],
                            )
                          else
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              spacing: AppTheme.espacioMd,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _guardando
                                      ? null
                                      : () => _limpiar(),
                                  icon: const Icon(
                                    Icons.cleaning_services_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Limpiar'),
                                ),
                                FilledButton.icon(
                                  onPressed: _guardando ? null : _confirmar,
                                  icon: _guardando
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppTheme.superficie,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.check_circle_outline,
                                          size: 18,
                                        ),
                                  label: Text(
                                    _guardando
                                        ? 'Registrando consulta...'
                                        : 'Confirmar y registrar consulta',
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
