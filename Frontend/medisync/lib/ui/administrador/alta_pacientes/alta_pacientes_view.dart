import 'package:flutter/material.dart';

import '../../../data/repositories/csv_import_repo.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/catalogos.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/formulario_carga_masiva.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';

enum _MetodoRegistro { individual, masivo }

class AltaPacientesView extends StatefulWidget {
  const AltaPacientesView({super.key, this.repositorioCsv, this.sesion});

  final CsvImportRepository? repositorioCsv;

  /// Sesión iniciada del app (CU 1.1): fuente del token del repo HTTP.
  /// `null` en tests aislados (inyectan su repo por constructor).
  final SesionActual? sesion;

  @override
  State<AltaPacientesView> createState() => _AltaPacientesViewState();
}

class _AltaPacientesViewState extends State<AltaPacientesView> {
  final _formKey = GlobalKey<FormState>();
  final _cedulaController = TextEditingController();
  final _nombreController = TextEditingController();
  final _apellidoController = TextEditingController();
  final _emailController = TextEditingController();
  final _csvFormKey = GlobalKey<FormularioCargaMasivaState>();
  late final CsvImportRepository _repositorioCsv =
      widget.repositorioCsv ?? crearCsvImportRepository(sesion: widget.sesion);
  _MetodoRegistro _metodo = _MetodoRegistro.individual;

  // Pacientes incorporados en sesión (simulado hasta integración)
  final List<Usuario> _pacientes = [];

  @override
  void dispose() {
    _cedulaController.dispose();
    _nombreController.dispose();
    _apellidoController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _limpiar() {
    _csvFormKey.currentState?.limpiar();
    setState(() {
      _cedulaController.clear();
      _nombreController.clear();
      _apellidoController.clear();
      _emailController.clear();
    });
    _formKey.currentState?.reset();
  }

  Future<void> _confirmarAlta() async {
    if (_metodo == _MetodoRegistro.individual) {
      if (!_formKey.currentState!.validate()) return;
      setState(() {
        _pacientes.add(
          Usuario(
            id: _pacientes.length + 1,
            cedula: _cedulaController.text.trim(),
            nombre: _nombreController.text.trim(),
            apellido: _apellidoController.text.trim(),
            email: _emailController.text.trim(),
            perfil: Perfil.paciente,
          ),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Paciente "${_nombreController.text.trim()} ${_apellidoController.text.trim()}" '
            'incorporado al padrón (pendiente de integración).',
          ),
          backgroundColor: AppTheme.primario,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _limpiar();
    } else {
      await _csvFormKey.currentState?.importar();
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
              _MetodoRegistro.individual,
              Icons.add_circle_outline,
              'Alta individual',
            ),
          ),
          Expanded(
            child: _opcionMetodo(
              _MetodoRegistro.masivo,
              Icons.description_outlined,
              'Carga masiva',
            ),
          ),
        ],
      ),
    );
  }

  Widget _opcionMetodo(_MetodoRegistro metodo, IconData icono, String titulo) {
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
          const Text(
            'Los campos marcados con * son obligatorios.',
            style: AppTheme.textoAyudaCampo,
          ),
          const SizedBox(height: AppTheme.espacioMd),
          // Cédula
          RichText(
            text: const TextSpan(
              text: 'Cédula ',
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
            controller: _cedulaController,
            keyboardType: TextInputType.text,
            decoration: const InputDecoration(
              hintText: 'Si la cédula es 1.234.567-8, ingresa: 12345678',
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
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'La cédula es obligatoria'
                : null,
          ),
          const SizedBox(height: AppTheme.espacioXs),
          const Text(
            'Completá incluido el dígito verificador. Podés usar puntos y guion.',
            style: AppTheme.textoAyudaCampo,
          ),
          const SizedBox(height: AppTheme.espacioMd),
          // Nombre + Apellido en fila
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RichText(
                      text: const TextSpan(
                        text: 'Nombre ',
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
                        hintText: 'Nombre',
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
                        focusedBorder: focusBorde,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Obligatorio'
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.espacioMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RichText(
                      text: const TextSpan(
                        text: 'Apellido ',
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
                      controller: _apellidoController,
                      decoration: const InputDecoration(
                        hintText: 'Apellido',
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
                        focusedBorder: focusBorde,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Obligatorio'
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioMd),
          // Correo electrónico
          RichText(
            text: const TextSpan(
              text: 'Correo electrónico ',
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
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              hintText: 'nombre@dominio.com',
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
                return 'El correo es obligatorio';
              }
              if (!v.contains('@')) return 'Ingresá un correo válido';
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _formularioMasivo() {
    return FormularioCargaMasiva(
      key: _csvFormKey,
      tipo: TipoImportacionCsv.paciente,
      repositorio: _repositorioCsv,
      columnasEsperadas: 'cedula,nombre,apellido,email',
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
      icon: Icon(
        _metodo == _MetodoRegistro.individual ? Icons.check : Icons.upload_file,
        size: 18,
      ),
      label: Text(
        _metodo == _MetodoRegistro.individual
            ? 'Confirmar alta'
            : 'Importar CSV',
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

  Widget _seccionPacientesIncorporados() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.superficie,
        borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
        border: Border.all(color: AppTheme.borde),
        boxShadow: AppTheme.sombraTarjeta,
      ),
      padding: const EdgeInsets.all(AppTheme.espacioLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: const Text(
                    'Pacientes incorporados al padrón',
                    style: AppTheme.tituloSeccion,
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.espacioSm),
              Text(
                '${_pacientes.length}',
                style: AppTheme.etiquetaCampo.copyWith(
                  color: AppTheme.primario,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioMd),
          if (_pacientes.isEmpty)
            const Text(
              'No hay pacientes incorporados todavía.',
              style: AppTheme.textoAyudaCampo,
            )
          else
            for (final p in _pacientes)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.espacioSm),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${p.nombre} ${p.apellido}',
                    style: AppTheme.etiquetaCampo,
                  ),
                  subtitle: Text(p.cedula, style: AppTheme.textoAyudaCampo),
                  trailing: Text(
                    p.email,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textoSecundario,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SeccionAdminView(
      seccion: SeccionAdmin.altaPacientes,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppTheme.superficie,
                      borderRadius: BorderRadius.circular(
                        AppTheme.radioTarjeta,
                      ),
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
                          'Alta de Pacientes',
                          textAlign: TextAlign.center,
                          style: AppTheme.tituloTarjetaModal,
                        ),
                        const SizedBox(height: AppTheme.espacioXs + 2),
                        const Text(
                          'Incorpora pacientes al padrón de la institución',
                          textAlign: TextAlign.center,
                          style: AppTheme.subtituloTarjetaModal,
                        ),
                        const SizedBox(height: AppTheme.espacioLg),
                        _selectorMetodo(),
                        const SizedBox(height: AppTheme.espacioLg),
                        IndexedStack(
                          alignment: Alignment.center,
                          index: _metodo == _MetodoRegistro.individual ? 0 : 1,
                          children: [
                            _formularioIndividual(),
                            _formularioMasivo(),
                          ],
                        ),
                        const SizedBox(height: AppTheme.espacioLg),
                        _botonesAccion(esCompacto),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTheme.espacioMd),
                  _seccionPacientesIncorporados(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
