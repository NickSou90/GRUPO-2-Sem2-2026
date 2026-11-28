import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/consultorio_repo.dart';
import '../../../data/repositories/csv_import_repo.dart';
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

class AltaConsultoriosView extends StatefulWidget {
  const AltaConsultoriosView({
    super.key,
    this.repositorioCsv,
    this.repositorio,
    this.sesion,
  });

  final CsvImportRepository? repositorioCsv;
  final ConsultorioRepository? repositorio;
  final SesionActual? sesion;

  @override
  State<AltaConsultoriosView> createState() => _AltaConsultoriosViewState();
}

class _AltaConsultoriosViewState extends State<AltaConsultoriosView> {
  final _formKey = GlobalKey<FormState>();
  final _numeroController = TextEditingController();
  final _pisoController = TextEditingController();
  final _ubicacionController = TextEditingController();
  final _csvFormKey = GlobalKey<FormularioCargaMasivaState>();

  late final CsvImportRepository _repositorioCsv =
      widget.repositorioCsv ?? crearCsvImportRepository(sesion: widget.sesion);
  late final ConsultorioRepository _repositorio =
      widget.repositorio ?? crearConsultorioRepository(sesion: widget.sesion);

  _MetodoRegistro _metodo = _MetodoRegistro.individual;
  bool _guardando = false;

  /// Sube tras cada alta para que el panel de últimos registros recargue.
  int _versionUltimos = 0;
  (TipoBanner, String)? _banner;

  @override
  void dispose() {
    _numeroController.dispose();
    _pisoController.dispose();
    _ubicacionController.dispose();
    super.dispose();
  }

  void _limpiar({bool limpiarBanner = true}) {
    _csvFormKey.currentState?.limpiar();
    setState(() {
      _numeroController.clear();
      _pisoController.clear();
      _ubicacionController.clear();
      if (limpiarBanner) {
        _banner = null;
      }
    });
    _formKey.currentState?.reset();
  }

  Future<void> _confirmarAlta() async {
    if (_metodo == _MetodoRegistro.individual) {
      if (!_formKey.currentState!.validate()) return;
      setState(() {
        _guardando = true;
        _banner = null;
      });
      try {
        final numero = int.parse(_numeroController.text.trim());
        final piso = int.parse(_pisoController.text.trim());
        final ubicacion = _ubicacionController.text.trim().isEmpty
            ? null
            : _ubicacionController.text.trim();

        final consultorio = await _repositorio.darAlta(
          numero: numero,
          piso: piso,
          ubicacion: ubicacion,
        );

        if (!mounted) return;
        setState(() {
          _versionUltimos++;
          _banner = (
            TipoBanner.exito,
            'Consultorio ${consultorio.numero} (Piso ${consultorio.piso}) registrado con éxito.',
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Consultorio ${consultorio.numero} (Piso ${consultorio.piso}) registrado con éxito.',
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
            'Ocurrió un error inesperado al registrar el consultorio: $error';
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
          color: sel ? AppTheme.paleta(context).superficie : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          border: sel ? Border.all(color: AppTheme.paleta(context).borde) : null,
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
                color: sel ? AppTheme.paleta(context).primario : AppTheme.paleta(context).textoSecundario,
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
    final bordeEstilo = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppTheme.radioCampo)),
      borderSide: BorderSide(color: AppTheme.paleta(context).borde),
    );
    final focusBorde = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppTheme.radioCampo)),
      borderSide: BorderSide(color: AppTheme.paleta(context).primario, width: 1.5),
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
            decoration:  InputDecoration(
              hintText: 'Ej. 101',
              hintStyle: TextStyle(color: AppTheme.paleta(context).textoAtenuado, fontSize: 14),
              filled: true,
              fillColor: AppTheme.paleta(context).superficie,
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
              final n = int.tryParse(v.trim());
              if (n == null || n <= 0) {
                return 'Ingrese un número entero positivo';
              }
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
            decoration:  InputDecoration(
              hintText: 'Ej. 1',
              hintStyle: TextStyle(color: AppTheme.paleta(context).textoAtenuado, fontSize: 14),
              filled: true,
              fillColor: AppTheme.paleta(context).superficie,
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
                return 'El piso es obligatorio';
              }
              final p = int.tryParse(v.trim());
              if (p == null || p < 0) {
                return 'Ingrese un número mayor o igual a 0';
              }
              return null;
            },
          ),
          const SizedBox(height: AppTheme.espacioXs),
          const Text(
            'Use 0 para planta baja.',
            style: AppTheme.textoAyudaCampo,
          ),
          const SizedBox(height: AppTheme.espacioLg - 4),
          // Ubicación
          Row(
            children: const [
              Expanded(
                child: Text(
                  'Ubicación o referencia',
                  style: AppTheme.etiquetaCampo,
                ),
              ),
              Text('Opcional', style: AppTheme.etiquetaOpcional),
            ],
          ),
          const SizedBox(height: AppTheme.espacioSm),
          TextFormField(
            controller: _ubicacionController,
            decoration:  InputDecoration(
              hintText: 'Ej. Ala Norte, Sector B...',
              hintStyle: TextStyle(color: AppTheme.paleta(context).textoAtenuado, fontSize: 14),
              filled: true,
              fillColor: AppTheme.paleta(context).superficie,
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppTheme.espacioMd - 2,
                vertical: AppTheme.espacioSm + 4,
              ),
              border: bordeEstilo,
              enabledBorder: bordeEstilo,
              focusedBorder: focusBorde,
            ),
          ),
        ],
      ),
    );
  }

  Widget _formularioMasivo() {
    return FormularioCargaMasiva(
      key: _csvFormKey,
      tipo: TipoImportacionCsv.consultorio,
      repositorio: _repositorioCsv,
      columnasEsperadas: 'numero,piso',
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
                  ? 'Confirmar alta'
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
      seccion: SeccionAdmin.altaConsultorios,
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
                      'Alta de Consultorios',
                      textAlign: TextAlign.center,
                      style: AppTheme.tituloTarjetaModal,
                    ),
                    const SizedBox(height: AppTheme.espacioXs + 2),
                    const Text(
                      'Registre nuevos consultorios indicando número y piso.',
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
                            RutaApp.adminListadoConsultorios.name,
                          );
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.paleta(context).primario,
                        ),
                        child: const Text(
                          'Ver listado de consultorios',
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
          titulo: 'Últimos consultorios registrados',
          textoVacio: 'Todavía no hay consultorios registrados.',
          version: _versionUltimos,
          onVerListado: () =>
              context.goNamed(RutaApp.adminListadoConsultorios.name),
          cargar: () async {
            final consultorios = [...await _repositorio.listar()]
              ..sort((a, b) => b.id.compareTo(a.id));
            return [
              for (final c in consultorios)
                (
                  titulo: tituloConsultorio(c.numero, c.piso),
                  detalle: c.ubicacion,
                  etiqueta: null,
                ),
            ];
          },
        ),
      ),
    );
  }
}
