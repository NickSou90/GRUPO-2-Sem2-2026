import 'package:flutter/material.dart';

import '../../../domain/models/catalogos.dart';
import '../../../domain/models/agenda.dart';
import '../componentes/contexto_consulta.dart';
import '../turnos/agenda_medica.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';

enum _TipoPase {
  derivacion(
    'Derivación a otra especialidad',
    'Permite continuar la atención en otra área clínica.',
    Icons.north_east,
  ),
  renovacion(
    'Renovación de especialidad',
    'Renueva el pase para continuar la atención en una especialidad.',
    Icons.autorenew,
  );

  const _TipoPase(this.titulo, this.descripcion, this.icono);

  final String titulo;
  final String descripcion;
  final IconData icono;
}

class OtorgarPaseView extends StatefulWidget {
  const OtorgarPaseView({
    super.key,
    required this.reserva,
    required this.borrador,
    required this.onVolver,
    this.especialidades = const [],
  });

  final ReservaOrden reserva;
  final BorradorConsulta borrador;
  final VoidCallback onVolver;

  final List<Especialidad> especialidades;

  @override
  State<OtorgarPaseView> createState() => _OtorgarPaseViewState();
}

class _OtorgarPaseViewState extends State<OtorgarPaseView> {
  final _formKey = GlobalKey<FormState>();
  final _claveEspecialidad = GlobalKey<FormFieldState<Especialidad>>();
  final _claveTipo = GlobalKey<FormFieldState<_TipoPase>>();
  final _busquedaController = TextEditingController();

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  void _limpiar() {
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    _formKey.currentState?.reset();
    _claveEspecialidad.currentState?.didChange(null);
    _claveTipo.currentState?.didChange(null);
    _busquedaController.clear();
    setState(() {});
  }

  Especialidad? get _especialidadInicial {
    for (final especialidad in widget.especialidades) {
      if (especialidad.id == widget.borrador.especialidadPaseId) {
        return especialidad;
      }
    }
    return null;
  }

  _TipoPase? get _tipoInicial {
    for (final tipo in _TipoPase.values) {
      if (tipo.name == widget.borrador.tipoPase) return tipo;
    }
    return null;
  }

  void _conservar() {
    widget.borrador.especialidadPaseId =
        _claveEspecialidad.currentState?.value?.id;
    widget.borrador.tipoPase = _claveTipo.currentState?.value?.name;
    setState(() => widget.borrador.paseValidado = false);
  }

  void _otorgar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => widget.borrador.paseValidado = true);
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
                    label: const Text('Volver a la consulta'),
                  ),
                ),
                ContextoConsulta(reserva: widget.reserva),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppTheme.espacioXs,
                  children: [
                    Text('MÉDICO · PASES', style: AppTheme.migaCategoria),
                    Text('Otorgar pase', style: AppTheme.tituloPagina),
                    Text(
                      'Indicá la especialidad y el tipo de pase para el paciente de esta consulta.',
                      style: AppTheme.descripcionPagina,
                    ),
                  ],
                ),
                const Text(
                  'El pase queda asociado a esta consulta. Los datos se conservan solo durante esta sesión y todavía no se guardan.',
                  style: AppTheme.textoAyudaCampo,
                ),
                if (widget.borrador.paseValidado)
                  const Text(
                    'Pase preparado para esta consulta.',
                    style: AppTheme.etiquetaCampo,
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
                          'Datos del pase',
                          style: AppTheme.tituloSeccion,
                        ),
                        const Divider(),
                        _selectorEspecialidad(),
                        _selectorTipo(),
                        const Divider(),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final limpiar = OutlinedButton.icon(
                              onPressed: _limpiar,
                              icon: const Icon(
                                Icons.cleaning_services_outlined,
                              ),
                              label: const Text('Limpiar'),
                            );
                            final otorgar = FilledButton.icon(
                              onPressed: widget.borrador.paseValidado
                                  ? null
                                  : _otorgar,
                              icon: const Icon(Icons.check_circle_outline),
                              label: const Text('Otorgar pase'),
                            );
                            if (constraints.maxWidth <
                                AppTheme.anchoFormulario) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: AppTheme.espacioSm,
                                children: [otorgar, limpiar],
                              );
                            }
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              spacing: AppTheme.espacioMd,
                              children: [limpiar, otorgar],
                            );
                          },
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

  Widget _selectorTipo() => _CampoPase(
    etiqueta: 'Tipo de pase',
    child: FormField<_TipoPase>(
      key: _claveTipo,
      initialValue: _tipoInicial,
      validator: (valor) =>
          valor == null ? 'Seleccioná el tipo de pase.' : null,
      builder: (campo) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTheme.espacioSm,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final opciones = [
                for (final tipo in _TipoPase.values)
                  _OpcionTipoPase(
                    tipo: tipo,
                    seleccionada: campo.value == tipo,
                    onSeleccionar: () => campo.didChange(tipo),
                  ),
              ];
              if (constraints.maxWidth < AppTheme.anchoMovil) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppTheme.espacioSm,
                  children: opciones,
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppTheme.espacioSm,
                  children: [
                    for (final opcion in opciones) Expanded(child: opcion),
                  ],
                ),
              );
            },
          ),
          if (campo.hasError)
            Text(campo.errorText!, style: AppTheme.textoErrorCampo),
        ],
      ),
    ),
  );

  Widget _selectorEspecialidad() => _CampoPase(
    etiqueta: 'Especialidad',
    child: FormField<Especialidad>(
      key: _claveEspecialidad,
      initialValue: _especialidadInicial,
      validator: (valor) =>
          valor == null ? 'Seleccioná una especialidad.' : null,
      builder: (campo) {
        final busqueda = _busquedaController.text.trim().toLowerCase();
        final resultados = widget.especialidades
            .where(
              (especialidad) =>
                  especialidad.nombre.toLowerCase().contains(busqueda),
            )
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppTheme.espacioSm,
          children: [
            TextField(
              controller: _busquedaController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Buscar especialidad',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            Material(
              clipBehavior: Clip.antiAlias,
              color: AppTheme.fondoCaja,
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: AppTheme.borde),
                borderRadius: BorderRadius.circular(AppTheme.radioCampo),
              ),
              child: resultados.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(AppTheme.espacioMd),
                      child: Text(
                        widget.especialidades.isEmpty
                            ? 'No hay especialidades disponibles.'
                            : 'No hay especialidades que coincidan con la búsqueda.',
                        style: AppTheme.textoAyudaCampo,
                      ),
                    )
                  : ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxHeight: AppTheme.altoListaSeleccion,
                      ),
                      child: ListView.builder(
                        shrinkWrap: true,
                        primary: false,
                        padding: EdgeInsets.zero,
                        itemCount: resultados.length,
                        itemBuilder: (context, index) {
                          final especialidad = resultados[index];
                          final seleccionada =
                              campo.value?.id == especialidad.id;
                          return ListTile(
                            selected: seleccionada,
                            selectedTileColor: AppTheme.primarioSuave,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.espacioMd,
                            ),
                            title: Text(
                              especialidad.nombre,
                              style: AppTheme.etiquetaCampo,
                            ),
                            trailing: seleccionada
                                ? const Icon(
                                    Icons.check_circle,
                                    color: AppTheme.primario,
                                  )
                                : null,
                            onTap: () => campo.didChange(especialidad),
                          );
                        },
                      ),
                    ),
            ),
            if (campo.value != null)
              Text(
                'Seleccionada: ${campo.value!.nombre}',
                style: AppTheme.textoAyudaCampo,
              ),
            if (campo.hasError)
              Text(campo.errorText!, style: AppTheme.textoErrorCampo),
          ],
        );
      },
    ),
  );
}

class _CampoPase extends StatelessWidget {
  const _CampoPase({required this.etiqueta, required this.child});

  final String etiqueta;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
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
      child,
    ],
  );
}

class _OpcionTipoPase extends StatelessWidget {
  const _OpcionTipoPase({
    required this.tipo,
    required this.seleccionada,
    required this.onSeleccionar,
  });

  final _TipoPase tipo;
  final bool seleccionada;
  final VoidCallback onSeleccionar;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: seleccionada,
    inMutuallyExclusiveGroup: true,
    child: Material(
      color: seleccionada ? AppTheme.primarioSuave : AppTheme.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radio),
        side: BorderSide(
          color: seleccionada ? AppTheme.primario : AppTheme.borde,
          width: AppTheme.grosorBordeSeleccion,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSeleccionar,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.espacioMd),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppTheme.espacioSm,
            children: [
              Icon(tipo.icono, color: AppTheme.primario),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppTheme.espacioXs,
                  children: [
                    Text(tipo.titulo, style: AppTheme.etiquetaCampo),
                    Text(tipo.descripcion, style: AppTheme.textoAyudaCampo),
                  ],
                ),
              ),
              Icon(
                seleccionada
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: seleccionada
                    ? AppTheme.primario
                    : AppTheme.textoAtenuado,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
