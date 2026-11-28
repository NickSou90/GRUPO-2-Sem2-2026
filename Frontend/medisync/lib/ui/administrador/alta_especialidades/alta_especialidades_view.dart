import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/csv_import_repo.dart';
import '../../../data/repositories/especialidad_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../routing/ruta_app.dart';
import '../../componentes/banner_mensaje.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/formulario_carga_masiva.dart';
import '../componentes_admin/panel_ultimos_registros.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';

enum _MetodoRegistro { individual, masivo }

class AltaEspecialidadesView extends StatefulWidget {
  const AltaEspecialidadesView({
    super.key,
    this.repositorioCsv,
    this.repositorio,
    this.sesion,
  });

  final CsvImportRepository? repositorioCsv;
  final EspecialidadRepository? repositorio;
  final SesionActual? sesion;

  @override
  State<AltaEspecialidadesView> createState() => _AltaEspecialidadesViewState();
}

class _AltaEspecialidadesViewState extends State<AltaEspecialidadesView> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _csvFormKey = GlobalKey<FormularioCargaMasivaState>();

  late final CsvImportRepository _repositorioCsv =
      widget.repositorioCsv ?? crearCsvImportRepository(sesion: widget.sesion);
  late final EspecialidadRepository _repositorio =
      widget.repositorio ?? crearEspecialidadRepository(sesion: widget.sesion);
  _MetodoRegistro _metodo = _MetodoRegistro.individual;
  bool _requierePase = false;
  bool _guardando = false;

  /// Sube tras cada alta para que el panel de últimos registros recargue.
  int _versionUltimos = 0;
  (TipoBanner, String)? _banner;

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  void _limpiar({bool limpiarBanner = true}) {
    _csvFormKey.currentState?.limpiar();
    setState(() {
      _nombreController.clear();
      _descripcionController.clear();
      _requierePase = false;
      if (limpiarBanner) {
        _banner = null;
      }
    });
    _formKey.currentState?.reset();
  }

  Future<void> _confirmarAlta() async {
    if (_metodo == _MetodoRegistro.individual) {
      if (!_formKey.currentState!.validate()) {
        return;
      }
      setState(() {
        _guardando = true;
        _banner = null;
      });
      try {
        final nombre = _nombreController.text.trim();
        final descripcion = _descripcionController.text.trim();
        final creada = await _repositorio.darAlta(
          nombre: nombre,
          descripcion: descripcion,
          requierePase: _requierePase,
        );
        if (!mounted) return;
        setState(() {
          _versionUltimos++;
          _banner = (
            TipoBanner.exito,
            'Especialidad "${creada.nombre}" registrada con éxito.',
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Especialidad "${creada.nombre}" registrada con éxito.',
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
            'Ocurrió un error inesperado al registrar la especialidad: $error';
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
    } else {
      await _csvFormKey.currentState?.importar();
      if (mounted) setState(() => _versionUltimos++);
    }
  }

  Widget _selectorMetodo() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).fondoControl,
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
          color: seleccionado ? AppTheme.paleta(context).superficie : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          border: seleccionado ? Border.all(color: AppTheme.paleta(context).borde) : null,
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
                    ? AppTheme.paleta(context).primario
                    : AppTheme.paleta(context).textoSecundario,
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
    final bordeEstilo = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppTheme.radioCampo)),
      borderSide: BorderSide(color: AppTheme.paleta(context).borde),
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
            decoration:  InputDecoration(
              hintText: 'Ej. Neurología, Traumatología...',
              hintStyle: TextStyle(color: AppTheme.paleta(context).textoAtenuado, fontSize: 14),
              filled: true,
              fillColor: AppTheme.paleta(context).superficie,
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
                borderSide: BorderSide(color: AppTheme.paleta(context).primario, width: 1.5),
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
                child: Text('Descripción', style: AppTheme.etiquetaCampo),
              ),
              Text('Opcional', style: AppTheme.etiquetaOpcional),
            ],
          ),
          const SizedBox(height: AppTheme.espacioSm),
          TextFormField(
            controller: _descripcionController,
            minLines: 3,
            maxLines: 4,
            decoration:  InputDecoration(
              hintText:
                  'Breve detalle sobre el alcance de la especialidad médica...',
              hintStyle: TextStyle(color: AppTheme.paleta(context).textoAtenuado, fontSize: 14),
              filled: true,
              fillColor: AppTheme.paleta(context).superficie,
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
                borderSide: BorderSide(color: AppTheme.paleta(context).primario, width: 1.5),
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
              color: AppTheme.paleta(context).fondoCaja,
              borderRadius: BorderRadius.circular(AppTheme.radio),
              border: Border.all(color: AppTheme.paleta(context).borde),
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
                        'Indique si el paciente necesita una orden o derivación previa para solicitar turno.',
                        style: AppTheme.textoAyudaCampo,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTheme.espacioSm),
                Switch(
                  value: _requierePase,
                  activeThumbColor: AppTheme.paleta(context).primario,
                  inactiveThumbColor: AppTheme.paleta(context).superficie,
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
    return FormularioCargaMasiva(
      key: _csvFormKey,
      tipo: TipoImportacionCsv.especialidad,
      repositorio: _repositorioCsv,
      columnasEsperadas: 'nombre,descripcion,requierePase',
    );
  }

  Widget _botonesAccion(bool esCompacto) {
    final botonLimpiar = OutlinedButton(
      onPressed: _guardando ? null : () => _limpiar(),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.textoBotonSecundario,
        backgroundColor: AppTheme.paleta(context).superficie,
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
      onPressed: _guardando ? null : _confirmarAlta,
      icon: _guardando
          ?  SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.paleta(context).superficie,
              ),
            )
          : Icon(
              _metodo == _MetodoRegistro.individual
                  ? Icons.check
                  : Icons.upload_file,
              size: 18,
            ),
      label: Text(
        _guardando
            ? 'Guardando...'
            : (_metodo == _MetodoRegistro.individual
                  ? 'Confirmar Alta'
                  : 'Importar CSV'),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.paleta(context).primario,
        foregroundColor: AppTheme.paleta(context).superficie,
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
      contenido: DisposicionAlta(
        formulario: LayoutBuilder(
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
                  color: AppTheme.paleta(context).superficie,
                  borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
                  border: Border.all(color: AppTheme.paleta(context).borde),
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
                      'Alta de Especialidades Médicas',
                      textAlign: TextAlign.center,
                      style: AppTheme.tituloTarjetaModal,
                    ),
                    const SizedBox(height: AppTheme.espacioXs + 2),
                    const Text(
                      'Seleccione el método de registro para incorporar nuevas especialidades',
                      textAlign: TextAlign.center,
                      style: AppTheme.subtituloTarjetaModal,
                    ),
                    if (_banner case final banner?) ...[
                      const SizedBox(height: AppTheme.espacioLg),
                      BannerMensaje(tipo: banner.$1, texto: banner.$2),
                    ],
                    const SizedBox(height: AppTheme.espacioLg),
                    _selectorMetodo(),
                    const SizedBox(height: AppTheme.espacioLg),
                    IndexedStack(
                      alignment: Alignment.center,
                      index: _metodo == _MetodoRegistro.individual ? 0 : 1,
                      children: [_formularioIndividual(), _formularioMasivo()],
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
                          foregroundColor: AppTheme.paleta(context).primario,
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
        panel: PanelUltimosRegistros(
          titulo: 'Últimas especialidades registradas',
          textoVacio: 'Todavía no hay especialidades registradas.',
          version: _versionUltimos,
          onVerListado: () =>
              context.goNamed(RutaApp.adminListadoEspecialidades.name),
          cargar: () async {
            final especialidades = [...await _repositorio.listar()]
              ..sort((a, b) => b.id.compareTo(a.id));
            return [
              for (final e in especialidades)
                (
                  titulo: e.nombre,
                  detalle: e.descripcion,
                  etiqueta: e.requierePase ? 'Requiere pase previo' : null,
                ),
            ];
          },
        ),
      ),
    );
  }
}
