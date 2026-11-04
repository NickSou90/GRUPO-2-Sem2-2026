import 'package:flutter/material.dart';

import '../../../domain/models/catalogos.dart';
import '../../componentes/campo_formulario.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../navegacion/seccion_admin.dart';
import 'seccion_admin_view.dart';
import 'selector_csv.dart';

class AltaAdmin extends StatefulWidget {
  const AltaAdmin({
    super.key,
    required this.seccion,
    this.especialidades = const [],
  });

  final SeccionAdmin seccion;
  final List<Especialidad> especialidades;

  @override
  State<AltaAdmin> createState() => _AltaAdminState();
}

class _AltaAdminState extends State<AltaAdmin> {
  bool _masiva = false;
  String? _archivo;
  bool _requierePase = false;
  Perfil? _perfil;

  Widget _campo(String etiqueta, {TextInputType? tipo}) => Padding(
    padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
    child: CampoFormulario(etiqueta: etiqueta, keyboardType: tipo),
  );

  Widget _individual() => Form(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.seccion == SeccionAdmin.altaConsultorios) ...[
          _campo('Número', tipo: TextInputType.number),
          _campo(
            'Piso',
            tipo: const TextInputType.numberWithOptions(signed: true),
          ),
        ] else if (widget.seccion == SeccionAdmin.altaEspecialidades) ...[
          _campo('Nombre'),
          _campo('Descripción'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Requiere pase médico previo'),
            value: _requierePase,
            onChanged: (valor) => setState(() => _requierePase = valor),
          ),
        ] else ...[
          if (widget.seccion == SeccionAdmin.altaUsuarios) ...[
            DropdownButtonFormField<Perfil>(
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Tipo de usuario'),
              items: [
                for (final perfil in Perfil.values.where(
                  (item) => item != Perfil.paciente,
                ))
                  DropdownMenuItem(value: perfil, child: Text(perfil.texto)),
              ],
              onChanged: (valor) => setState(() => _perfil = valor),
            ),
            const SizedBox(height: AppTheme.espacioMd),
          ],
          _campo('Cédula'),
          _campo('Nombre'),
          _campo('Apellido'),
          _campo('Correo electrónico', tipo: TextInputType.emailAddress),
          if (_perfil == Perfil.medico)
            DropdownButtonFormField<int>(
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Especialidad médica',
              ),
              items: [
                for (final especialidad in widget.especialidades)
                  DropdownMenuItem(
                    value: especialidad.id,
                    child: Text(especialidad.nombre),
                  ),
              ],
              onChanged: widget.especialidades.isEmpty ? null : (_) {},
              hint: Text(
                widget.especialidades.isEmpty
                    ? 'No hay especialidades disponibles'
                    : 'Seleccioná una especialidad',
              ),
            ),
        ],
        const SizedBox(height: AppTheme.espacioMd),
        const Text(
          'El guardado está pendiente de integración. Los datos de este formulario no se enviarán.',
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => SeccionAdminView(
    seccion: widget.seccion,
    contenido: Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppTheme.espacioSm,
            runSpacing: AppTheme.espacioSm,
            children: [
              ChoiceChip(
                label: const Text('Carga individual'),
                selected: !_masiva,
                onSelected: (_) => setState(() => _masiva = false),
              ),
              ChoiceChip(
                label: const Text('Carga masiva'),
                selected: _masiva,
                onSelected: (_) => setState(() => _masiva = true),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioLg),
          IndexedStack(
            index: _masiva ? 1 : 0,
            alignment: Alignment.topLeft,
            children: [
              _individual(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OutlinedButton.icon(
                    onPressed: seleccionCsvDisponible
                        ? () => seleccionarCsv((nombre) {
                            if (mounted) setState(() => _archivo = nombre);
                          })
                        : null,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Seleccionar archivo CSV'),
                  ),
                  const SizedBox(height: AppTheme.espacioMd),
                  Text(_archivo ?? 'Ningún archivo seleccionado'),
                  const SizedBox(height: AppTheme.espacioSm),
                  const Text(
                    'Solo se selecciona el archivo. La importación está pendiente de implementación.',
                  ),
                  if (!seleccionCsvDisponible)
                    const Text(
                      'La selección de archivos está disponible en la versión web.',
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
