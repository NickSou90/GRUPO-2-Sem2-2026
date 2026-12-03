import 'package:flutter/material.dart';

import '../../../data/repositories/historia_clinica_medico_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/antecedentes_paciente.dart';
import '../../componentes/avatar_usuario.dart';
import '../../estilos/app_theme.dart';
import '../componentes/lista_historia_clinica.dart';
import '../componentes/panel_antecedentes.dart';
import '../../../l10n/idioma_app.dart';

/// Historia clínica de un paciente para el médico (RF-14), abierta desde
/// «Mis turnos» o «Crear consulta»: todas sus consultas, también las de otros
/// médicos, de la más reciente a la más vieja, y a su izquierda las
/// enfermedades y alergias del paciente. Es solo de lectura.
class HistoriaClinicaPacienteView extends StatefulWidget {
  const HistoriaClinicaPacienteView({
    super.key,
    required this.pacienteId,
    required this.repositorio,
    required this.onVolver,
    this.nombrePaciente,
    this.cedulaPaciente,
    this.urlFotoPaciente,
  });

  /// Foto de perfil del paciente (URL firmada); null → sus iniciales.
  final String? urlFotoPaciente;

  final int pacienteId;
  final HistoriaClinicaMedicoRepository repositorio;
  final VoidCallback onVolver;
  final String? nombrePaciente;
  final String? cedulaPaciente;

  static String get titulo => textosActuales.pacHistoriaClinica;
  static String get textoVacio => ListaHistoriaClinica.textoVacio;

  @override
  State<HistoriaClinicaPacienteView> createState() =>
      _HistoriaClinicaPacienteViewState();
}

class _HistoriaClinicaPacienteViewState
    extends State<HistoriaClinicaPacienteView> {
  AntecedentesPaciente? _antecedentes;
  bool _cargandoAntecedentes = true;
  String? _errorAntecedentes;

  @override
  void initState() {
    super.initState();
    _cargarAntecedentes();
  }

  Future<void> _cargarAntecedentes() async {
    setState(() {
      _cargandoAntecedentes = true;
      _errorAntecedentes = null;
    });
    try {
      final antecedentes = await widget.repositorio.antecedentes(
        widget.pacienteId,
      );
      if (mounted) setState(() => _antecedentes = antecedentes);
    } on ApiError catch (error) {
      if (mounted) setState(() => _errorAntecedentes = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _errorAntecedentes = error.message);
    } finally {
      if (mounted) setState(() => _cargandoAntecedentes = false);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final padding = EdgeInsets.all(
        constraints.maxWidth < AppTheme.anchoMovil
            ? AppTheme.espacioMd
            : AppTheme.espacioLg,
      );
      final dosColumnas =
          constraints.maxWidth >= AppTheme.anchoHistoriaDosColumnas;
      final antecedentes = PanelAntecedentes(
        guardados: _antecedentes,
        cargando: _cargandoAntecedentes,
        error: _errorAntecedentes,
        onReintentar: _cargarAntecedentes,
      );
      final historia = ListaHistoriaClinica(
        pacienteId: widget.pacienteId,
        repositorio: widget.repositorio,
      );
      return SingleChildScrollView(
        padding: padding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth:
                  AppTheme.anchoFormularioAmplio +
                  AppTheme.anchoPanelAntecedentes +
                  AppTheme.espacioLg,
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
                    label: Text(textosActuales.comunVolver),
                  ),
                ),
                Row(
                  spacing: AppTheme.espacioMd,
                  children: [
                    // Foto del paciente (o sus iniciales) junto al nombre.
                    if (widget.nombrePaciente?.trim() case final nombre?
                        when nombre.isNotEmpty)
                      AvatarPersona(
                        key: const Key('avatar-paciente-historia'),
                        url: widget.urlFotoPaciente,
                        nombre: nombre,
                        radio: AppTheme.radioAvatarHistoriaPaciente,
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppTheme.espacioXs,
                        children: [
                          Text(
                            textosActuales.medEtiquetaHistoria,
                            style: AppTheme.migaCategoria,
                          ),
                          Text(
                            widget.nombrePaciente?.trim().isNotEmpty == true
                                ? widget.nombrePaciente!
                                : HistoriaClinicaPacienteView.titulo,
                            style: AppTheme.tituloPagina,
                          ),
                          Text(
                            [
                              if (widget.cedulaPaciente case final ci?
                                  when ci.isNotEmpty)
                                textosActuales.medCedulaDato(ci),
                              textosActuales.medTodasLasConsultas,
                            ].join(' · '),
                            style: AppTheme.descripcionPagina,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (dosColumnas)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppTheme.espacioLg,
                    children: [
                      SizedBox(
                        width: AppTheme.anchoPanelAntecedentes,
                        child: antecedentes,
                      ),
                      Expanded(child: historia),
                    ],
                  )
                else ...[
                  antecedentes,
                  historia,
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
