import 'package:flutter/material.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';

import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';

class RegistrarConsultaMedicaView extends StatefulWidget {
  const RegistrarConsultaMedicaView({super.key});

  @override
  State<RegistrarConsultaMedicaView> createState() =>
      _RegistrarConsultaMedicaViewState();
}

class _RegistrarConsultaMedicaViewState
    extends State<RegistrarConsultaMedicaView> {
  final _formKey = GlobalKey<FormState>();

  final _cedulaController = TextEditingController();
  final _motivoController = TextEditingController();
  final _diagnosticoController = TextEditingController();
  final _tratamientoController = TextEditingController();
  final _seguimientoController = TextEditingController();

  final _cedulaFocusNode = FocusNode();
  final _motivoFocusNode = FocusNode();
  final _diagnosticoFocusNode = FocusNode();
  final _tratamientoFocusNode = FocusNode();
  final _seguimientoFocusNode = FocusNode();

  @override
  void dispose() {
    _cedulaController.dispose();
    _motivoController.dispose();
    _diagnosticoController.dispose();
    _tratamientoController.dispose();
    _seguimientoController.dispose();

    _cedulaFocusNode.dispose();
    _motivoFocusNode.dispose();
    _diagnosticoFocusNode.dispose();
    _tratamientoFocusNode.dispose();
    _seguimientoFocusNode.dispose();
    super.dispose();
  }

  void _limpiar() {
    _formKey.currentState?.reset();
    _cedulaController.clear();
    _motivoController.clear();
    _diagnosticoController.clear();
    _tratamientoController.clear();
    _seguimientoController.clear();
  }

  void _confirmar() {
    if (_formKey.currentState?.validate() ?? false) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Consulta registrada con éxito')),
      );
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
    return Scaffold(
      appBar: const NavbarMedico(
        seccionActual: SeccionMedico.registrarConsulta,
      ),
      body: SafeArea(
        child: LayoutBuilder(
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
                                  validator: (val) =>
                                      val == null || val.trim().isEmpty
                                      ? 'Ingrese la cédula del paciente'
                                      : null,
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

                              // Separador antes de botones
                              const Divider(),

                              // Botones de acción (responsivos)
                              if (esMovil)
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: AppTheme.espacioSm,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: _confirmar,
                                      icon: const Icon(
                                        Icons.check_circle_outline,
                                        size: 18,
                                      ),
                                      label: const Text(
                                        'Confirmar y registrar consulta',
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: _limpiar,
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
                                      onPressed: _limpiar,
                                      icon: const Icon(
                                        Icons.cleaning_services_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Limpiar'),
                                    ),
                                    FilledButton.icon(
                                      onPressed: _confirmar,
                                      icon: const Icon(
                                        Icons.check_circle_outline,
                                        size: 18,
                                      ),
                                      label: const Text(
                                        'Confirmar y registrar consulta',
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
        ),
      ),
    );
  }
}
