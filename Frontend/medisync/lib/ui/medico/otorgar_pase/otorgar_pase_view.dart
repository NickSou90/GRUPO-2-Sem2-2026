import 'package:flutter/material.dart';

import '../../../domain/models/catalogos.dart';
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
  const OtorgarPaseView({super.key, this.especialidades = const []});

  final List<Especialidad> especialidades;

  @override
  State<OtorgarPaseView> createState() => _OtorgarPaseViewState();
}

class _OtorgarPaseViewState extends State<OtorgarPaseView> {
  final _formKey = GlobalKey<FormState>();
  final _cedulaController = TextEditingController();
  final _busquedaController = TextEditingController();

  @override
  void dispose() {
    _cedulaController.dispose();
    _busquedaController.dispose();
    super.dispose();
  }

  void _limpiar() {
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    _formKey.currentState?.reset();
    _cedulaController.clear();
    _busquedaController.clear();
    setState(() {});
  }

  void _otorgar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Datos del pase validados. No se guardaron cambios.'),
        ),
      );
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
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppTheme.espacioXs,
                  children: [
                    Text('MÉDICO · PASES', style: AppTheme.migaCategoria),
                    Text('Otorgar pase', style: AppTheme.tituloPagina),
                    Text(
                      'Indicá el paciente, la especialidad y el tipo de pase para continuar su atención.',
                      style: AppTheme.descripcionPagina,
                    ),
                  ],
                ),
                Tarjeta(
                  padding: padding,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppTheme.espacioLg,
                      children: [
                        const Text(
                          'Datos del pase',
                          style: AppTheme.tituloSeccion,
                        ),
                        const Divider(),
                        _CampoPase(
                          etiqueta: 'Cédula de identidad del paciente',
                          child: TextFormField(
                            controller: _cedulaController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              hintText: 'Ingresá la cédula sin puntos ni guion',
                              hintMaxLines: 2,
                              helperText: 'Si la cédula es 1.234.567-8, ingresá 12345678.',
                              helperMaxLines: 2,
                              errorMaxLines: 2,
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                            validator: (valor) {
                              if (valor == null || valor.trim().isEmpty) {
                                return 'Ingresá la cédula del paciente.';
                              }
                              if (!RegExp(r'^\d+$').hasMatch(valor.trim())) {
                                return 'Ingresá la cédula usando solo números.';
                              }
                              return null;
                            },
                          ),
                        ),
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
                              onPressed: _otorgar,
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
