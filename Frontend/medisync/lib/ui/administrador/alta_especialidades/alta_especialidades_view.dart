import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/ruta_app.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../componentes_admin/selector_csv.dart';
import '../navegacion/seccion_admin.dart';

enum _MetodoRegistro { individual, masivo }

class AltaEspecialidadesView extends StatefulWidget {
  const AltaEspecialidadesView({super.key});

  @override
  State<AltaEspecialidadesView> createState() => _AltaEspecialidadesViewState();
}

class _AltaEspecialidadesViewState extends State<AltaEspecialidadesView> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _descripcionController = TextEditingController();
  _MetodoRegistro _metodo = _MetodoRegistro.individual;
  bool _requierePase = false;
  String? _archivoCsv;

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  void _limpiar() {
    setState(() {
      _nombreController.clear();
      _descripcionController.clear();
      _requierePase = false;
      _archivoCsv = null;
    });
    _formKey.currentState?.reset();
  }

  void _confirmarAlta() {
    if (_metodo == _MetodoRegistro.individual) {
      if (!_formKey.currentState!.validate()) {
        return;
      }
      final nombre = _nombreController.text.trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Especialidad "$nombre" registrada con éxito (pendiente de integración).',
          ),
          backgroundColor: AppTheme.primario,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _limpiar();
    } else {
      if (_archivoCsv == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Por favor, selecciona un archivo CSV primero.'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Archivo "$_archivoCsv" cargado con éxito (pendiente de integración).',
          ),
          backgroundColor: AppTheme.primario,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _limpiar();
    }
  }

  Widget _selectorMetodo() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.fondoControl,
        borderRadius: BorderRadius.circular(AppTheme.radio),
      ),
      padding: const EdgeInsets.all(AppTheme.espacioXs),
      child: Row(
        children: [
          Expanded(
            child: _opcionMetodo(
              metodo: _MetodoRegistro.individual,
              icono: Icons.add_circle_outline,
              titulo: 'Alta Individual',
            ),
          ),
          Expanded(
            child: _opcionMetodo(
              metodo: _MetodoRegistro.masivo,
              icono: Icons.description_outlined,
              titulo: 'Carga Masiva',
            ),
          ),
        ],
      ),
    );
  }

  Widget _opcionMetodo({
    required _MetodoRegistro metodo,
    required IconData icono,
    required String titulo,
  }) {
    final seleccionado = _metodo == metodo;
    return InkWell(
      onTap: () => setState(() => _metodo = metodo),
      borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          vertical: AppTheme.espacioSm + 2,
          horizontal: AppTheme.espacioSm,
        ),
        decoration: BoxDecoration(
          color: seleccionado ? AppTheme.superficie : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          border: seleccionado ? Border.all(color: AppTheme.borde) : null,
          boxShadow: seleccionado ? AppTheme.sombraPestanaActiva : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icono,
                size: 18,
                color: seleccionado
                    ? AppTheme.primario
                    : AppTheme.textoSecundario,
              ),
              const SizedBox(width: AppTheme.espacioSm),
              Text(
                titulo,
                style: seleccionado
                    ? AppTheme.textoPestanaActiva
                    : AppTheme.textoPestanaInactiva,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formularioIndividual() {
    const bordeEstilo = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppTheme.radioCampo)),
      borderSide: BorderSide(color: AppTheme.borde),
    );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RichText(
            text: const TextSpan(
              text: 'Nombre de la especialidad ',
              style: AppTheme.etiquetaCampo,
              children: [
                TextSpan(
                  text: '*',
                  style: TextStyle(
                    color: AppTheme.peligro,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.espacioSm),
          TextFormField(
            controller: _nombreController,
            decoration: const InputDecoration(
              hintText: 'Ej. Neurología, Traumatología...',
              hintStyle: TextStyle(
                color: AppTheme.textoAtenuado,
                fontSize: 14,
              ),
              filled: true,
              fillColor: AppTheme.superficie,
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppTheme.espacioMd - 2,
                vertical: AppTheme.espacioSm + 4,
              ),
              border: bordeEstilo,
              enabledBorder: bordeEstilo,
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(AppTheme.radioCampo),
                ),
                borderSide: BorderSide(color: AppTheme.primario, width: 1.5),
              ),
            ),
            validator: (valor) {
              if (valor == null || valor.trim().isEmpty) {
                return 'El nombre de la especialidad es obligatorio';
              }
              return null;
            },
          ),
          const SizedBox(height: AppTheme.espacioLg - 4),
          Row(
            children: const [
              Expanded(
                child: Text(
                  'Descripción',
                  style: AppTheme.etiquetaCampo,
                ),
              ),
              Text(
                'Opcional',
                style: AppTheme.etiquetaOpcional,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioSm),
          TextFormField(
            controller: _descripcionController,
            minLines: 3,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText:
                  'Breve detalle sobre el alcance de la especialidad médica...',
              hintStyle: TextStyle(
                color: AppTheme.textoAtenuado,
                fontSize: 14,
              ),
              filled: true,
              fillColor: AppTheme.superficie,
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppTheme.espacioMd - 2,
                vertical: AppTheme.espacioSm + 4,
              ),
              border: bordeEstilo,
              enabledBorder: bordeEstilo,
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(AppTheme.radioCampo),
                ),
                borderSide: BorderSide(color: AppTheme.primario, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.espacioLg - 4),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.espacioMd - 2,
              vertical: AppTheme.espacioSm + 4,
            ),
            decoration: BoxDecoration(
              color: AppTheme.fondoCaja,
              borderRadius: BorderRadius.circular(AppTheme.radio),
              border: Border.all(color: AppTheme.borde),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        '¿Requiere pase previo?',
                        style: AppTheme.etiquetaCampo,
                      ),
                      SizedBox(height: AppTheme.espacioXs),
                      Text(
                        'Indica si el paciente necesita una orden o derivación previa para solicitar turno.',
                        style: AppTheme.textoAyudaCampo,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTheme.espacioSm),
                Switch(
                  value: _requierePase,
                  activeThumbColor: AppTheme.primario,
                  inactiveThumbColor: AppTheme.superficie,
                  inactiveTrackColor: AppTheme.trackInactivo,
                  onChanged: (valor) => setState(() => _requierePase = valor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _formularioMasivo() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioLg - 4),
      decoration: BoxDecoration(
        color: AppTheme.fondoCaja,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.upload_file_outlined,
            size: 44,
            color: AppTheme.primario,
          ),
          const SizedBox(height: AppTheme.espacioSm + 4),
          const Text(
            'Carga masiva mediante archivo CSV',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.texto,
            ),
          ),
          const SizedBox(height: AppTheme.espacioXs + 2),
          const Text(
            'El archivo debe incluir las columnas: nombre, descripción, requiere_pase',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppTheme.textoSecundario),
          ),
          const SizedBox(height: AppTheme.espacioMd),
          OutlinedButton.icon(
            onPressed: seleccionCsvDisponible
                ? () => seleccionarCsv((nombre) {
                    if (mounted) setState(() => _archivoCsv = nombre);
                  })
                : null,
            icon: const Icon(Icons.attach_file, size: 18),
            label: const Text('Seleccionar archivo CSV'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primario,
              side: const BorderSide(color: AppTheme.primario),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.espacioMd,
                vertical: AppTheme.espacioSm + 4,
              ),
            ),
          ),
          const SizedBox(height: AppTheme.espacioSm),
          Text(
            _archivoCsv ?? 'Ningún archivo seleccionado',
            style: TextStyle(
              fontSize: 13,
              color: _archivoCsv != null
                  ? AppTheme.exito
                  : AppTheme.textoSecundario,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (!seleccionCsvDisponible) ...[
            const SizedBox(height: AppTheme.espacioSm + 2),
            const Text(
              'La selección de archivos está disponible en la versión web.',
              style: TextStyle(fontSize: 12, color: AppTheme.textoSecundario),
            ),
          ],
        ],
      ),
    );
  }

  Widget _botonesAccion(bool esCompacto) {
    final botonLimpiar = OutlinedButton(
      onPressed: _limpiar,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.textoBotonSecundario,
        backgroundColor: AppTheme.superficie,
        side: const BorderSide(color: AppTheme.bordeBotonSecundario),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        ),
      ),
      child: const Text(
        'Limpiar',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );

    final botonConfirmar = FilledButton.icon(
      onPressed: _confirmarAlta,
      icon: const Icon(Icons.check, size: 18),
      label: const Text(
        'Confirmar Alta',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.primario,
        foregroundColor: AppTheme.superficie,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        ),
      ),
    );

    if (esCompacto) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          botonConfirmar,
          const SizedBox(height: AppTheme.espacioSm + 2),
          botonLimpiar,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: botonLimpiar),
        const SizedBox(width: AppTheme.espacioMd),
        Expanded(child: botonConfirmar),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SeccionAdminView(
      seccion: SeccionAdmin.altaEspecialidades,
      mostrarEncabezado: false,
      contenido: Center(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final esCompacto = constraints.maxWidth < 420;
            final paddingHorizontal =
                esCompacto ? AppTheme.espacioMd : AppTheme.espacioXl + 4;
            final paddingVertical =
                esCompacto ? AppTheme.espacioLg - 4 : AppTheme.espacioXl + 4;

            return ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.anchoTarjetaModal,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.superficie,
                  borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
                  border: Border.all(color: AppTheme.borde),
                  boxShadow: AppTheme.sombraTarjeta,
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: paddingHorizontal,
                  vertical: paddingVertical,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Alta de Especialidades Médicas',
                      textAlign: TextAlign.center,
                      style: AppTheme.tituloTarjetaModal,
                    ),
                    const SizedBox(height: AppTheme.espacioXs + 2),
                    const Text(
                      'Selecciona el método de registro para incorporar nuevas especialidades',
                      textAlign: TextAlign.center,
                      style: AppTheme.subtituloTarjetaModal,
                    ),
                    const SizedBox(height: AppTheme.espacioLg),
                    _selectorMetodo(),
                    const SizedBox(height: AppTheme.espacioLg),
                    IndexedStack(
                      index: _metodo == _MetodoRegistro.individual ? 0 : 1,
                      children: [
                        _formularioIndividual(),
                        _formularioMasivo(),
                      ],
                    ),
                    const SizedBox(height: AppTheme.espacioLg),
                    _botonesAccion(esCompacto),
                    const SizedBox(height: AppTheme.espacioMd),
                    Center(
                      child: TextButton(
                        onPressed: () {
                          context.goNamed(
                            RutaApp.adminListadoEspecialidades.name,
                          );
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.primario,
                        ),
                        child: const Text(
                          'Ver listado de especialidades',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
