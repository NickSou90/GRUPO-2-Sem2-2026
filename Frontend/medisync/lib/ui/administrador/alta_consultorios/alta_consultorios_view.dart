import 'package:flutter/material.dart';

import '../../estilos/app_theme.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../componentes_admin/selector_csv.dart';
import '../navegacion/seccion_admin.dart';

enum _MetodoRegistroC { individual, masivo }

class AltaConsultoriosView extends StatefulWidget {
  const AltaConsultoriosView({super.key});

  @override
  State<AltaConsultoriosView> createState() => _AltaConsultoriosViewState();
}

class _AltaConsultoriosViewState extends State<AltaConsultoriosView> {
  final _formKey = GlobalKey<FormState>();
  final _numeroController = TextEditingController();
  final _pisoController = TextEditingController();
  _MetodoRegistroC _metodo = _MetodoRegistroC.individual;
  String? _archivoCsv;

  @override
  void dispose() {
    _numeroController.dispose();
    _pisoController.dispose();
    super.dispose();
  }

  void _limpiar() {
    setState(() {
      _numeroController.clear();
      _pisoController.clear();
      _archivoCsv = null;
    });
    _formKey.currentState?.reset();
  }

  void _confirmarAlta() {
    if (_metodo == _MetodoRegistroC.individual) {
      if (!_formKey.currentState!.validate()) return;
      final numero = _numeroController.text.trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Consultorio $numero registrado con éxito (pendiente de integración).',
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
            content: Text('Por favor, seleccioná un archivo CSV primero.'),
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
              _MetodoRegistroC.individual,
              Icons.add_circle_outline,
              'Alta individual',
            ),
          ),
          Expanded(
            child: _opcionMetodo(
              _MetodoRegistroC.masivo,
              Icons.description_outlined,
              'Carga masiva',
            ),
          ),
        ],
      ),
    );
  }

  Widget _opcionMetodo(_MetodoRegistroC metodo, IconData icono, String titulo) {
    final sel = _metodo == metodo;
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
          color: sel ? AppTheme.superficie : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          border: sel ? Border.all(color: AppTheme.borde) : null,
          boxShadow: sel ? AppTheme.sombraPestanaActiva : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icono,
                size: 18,
                color: sel ? AppTheme.primario : AppTheme.textoSecundario,
              ),
              const SizedBox(width: AppTheme.espacioSm),
              Text(
                titulo,
                style: sel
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
    const focusBorde = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppTheme.radioCampo)),
      borderSide: BorderSide(color: AppTheme.primario, width: 1.5),
    );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Número de consultorio
          RichText(
            text: const TextSpan(
              text: 'Número de consultorio ',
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
            controller: _numeroController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              hintText: 'Ej. 101',
              hintStyle: TextStyle(color: AppTheme.textoAtenuado, fontSize: 14),
              filled: true,
              fillColor: AppTheme.superficie,
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppTheme.espacioMd - 2,
                vertical: AppTheme.espacioSm + 4,
              ),
              border: bordeEstilo,
              enabledBorder: bordeEstilo,
              focusedBorder: focusBorde,
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'El número de consultorio es obligatorio';
              }
              if (int.tryParse(v.trim()) == null)
                return 'Ingresá un número válido';
              return null;
            },
          ),
          const SizedBox(height: AppTheme.espacioLg - 4),
          // Piso
          RichText(
            text: const TextSpan(
              text: 'Piso ',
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
            controller: _pisoController,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            decoration: const InputDecoration(
              hintText: 'Ej. 1',
              hintStyle: TextStyle(color: AppTheme.textoAtenuado, fontSize: 14),
              filled: true,
              fillColor: AppTheme.superficie,
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppTheme.espacioMd - 2,
                vertical: AppTheme.espacioSm + 4,
              ),
              border: bordeEstilo,
              enabledBorder: bordeEstilo,
              focusedBorder: focusBorde,
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty)
                return 'El piso es obligatorio';
              if (int.tryParse(v.trim()) == null) {
                return 'Ingresá un número entero (negativo para subsuelos)';
              }
              return null;
            },
          ),
          const SizedBox(height: AppTheme.espacioXs),
          const Text(
            'Usá 0 para planta baja y valores negativos para subsuelos.',
            style: AppTheme.textoAyudaCampo,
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
            'El archivo debe incluir las columnas: numero, piso',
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
        'Confirmar alta',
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
      seccion: SeccionAdmin.altaConsultorios,
      mostrarEncabezado: false,
      contenido: Center(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final esCompacto = constraints.maxWidth < 420;
            final paddingH = esCompacto
                ? AppTheme.espacioMd
                : AppTheme.espacioXl + 4;
            final paddingV = esCompacto
                ? AppTheme.espacioLg - 4
                : AppTheme.espacioXl + 4;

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
                  horizontal: paddingH,
                  vertical: paddingV,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Alta de Consultorios',
                      textAlign: TextAlign.center,
                      style: AppTheme.tituloTarjetaModal,
                    ),
                    const SizedBox(height: AppTheme.espacioXs + 2),
                    const Text(
                      'Registra nuevos consultorios indicando número y piso.',
                      textAlign: TextAlign.center,
                      style: AppTheme.subtituloTarjetaModal,
                    ),
                    const SizedBox(height: AppTheme.espacioLg),
                    _selectorMetodo(),
                    const SizedBox(height: AppTheme.espacioLg),
                    IndexedStack(
                      index: _metodo == _MetodoRegistroC.individual ? 0 : 1,
                      children: [_formularioIndividual(), _formularioMasivo()],
                    ),
                    const SizedBox(height: AppTheme.espacioLg),
                    _botonesAccion(esCompacto),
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
