import 'package:flutter/material.dart';

import '../../../../data/repositories/consultas_repo.dart';
import '../../../../data/repositories/consultas_repo_mock.dart';
import '../../../estilos/app_theme.dart';
import 'componentes/alerta_nueva_consulta.dart';
import 'componentes/estado_vacio_consultas.dart';
import 'componentes/tarjeta_consulta_historia.dart';
import 'historia_clinica_movil_view_model.dart';

/// Pantalla de Historia Clínica del paciente en móvil (RF-12/RF-13, F1):
/// alerta info de notificación no leída (campana, una sola vez por sesión),
/// encabezado "Consultas realizadas" con hint "De la más reciente a la más
/// antigua" y badge contador "N consultas", tarjetas de consulta (ícono por
/// especialidad + badge verde "Realizada" + Fecha/Hora + Médico) con
/// colapsable de detalles, y estado vacío del mockup cuando no hay.
///
/// Datos: repositorio por constructor con mock default (punto único de
/// swap §5) — el routing monta `HistoriaClinicaMovilView()` y este archivo
/// no cambia en la fase de conexión.
class HistoriaClinicaMovilView extends StatefulWidget {
  const HistoriaClinicaMovilView({super.key, this.repositorio});

  /// Fuente de consultas del paciente; null → mock demo (§5).
  final ConsultasRepo? repositorio;

  @override
  State<HistoriaClinicaMovilView> createState() =>
      _HistoriaClinicaMovilViewState();
}

class _HistoriaClinicaMovilViewState extends State<HistoriaClinicaMovilView> {
  late final HistoriaClinicaMovilViewModel _modelo;

  @override
  void initState() {
    super.initState();
    _modelo = HistoriaClinicaMovilViewModel(
      // ÚNICO punto de swap (§5): la fase de conexión cambia el mock por el
      // repo HTTP sin tocar esta vista.
      repositorio: widget.repositorio ?? ConsultasRepoMock(),
    );
    _modelo.addListener(_refrescar);
    _modelo.cargar();
  }

  @override
  void dispose() {
    _modelo.removeListener(_refrescar);
    _modelo.dispose();
    super.dispose();
  }

  void _refrescar() => setState(() {});

  @override
  Widget build(BuildContext context) {
    if (_modelo.cargando
        && _modelo.consultas.isEmpty
        && _modelo.error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        primary: false,
        // .msmov-content: padding 1rem y separación 1.25rem entre secciones
        // (igual que el portal del plan móvil 0).
        padding: const EdgeInsets.fromLTRB(
          AppTheme.espacioMd,
          AppTheme.espacioMd,
          AppTheme.espacioMd,
          AppTheme.espacioLg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Contrato error/lista (revisión del plan 3): el banner se
            // muestra ENCIMA del contenido y NO lo reemplaza — la alerta,
            // el listado y el estado vacío siguen debajo con lo que haya.
            if (_modelo.error case final error?) ...[
              _BannerError(mensaje: error, onReintentar: _modelo.reintentar),
              const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
            ],
            // .alert-info (una sola vez por sesión, bandera en el mock).
            if (_modelo.mensajeAlerta case final mensaje?) ...[
              AlertaNuevaConsulta(mensaje: mensaje),
              const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
            ],
            _encabezadoConsultas(),
            const SizedBox(height: AppTheme.espacioMd),
            if (_modelo.consultas case final consultas when consultas.isNotEmpty)
              for (final (indice, consulta) in consultas.indexed)
                Padding(
                  padding: EdgeInsets.only(
                    bottom:
                        indice == consultas.length - 1
                            ? 0
                            : AppTheme.espacioListaConsultas,
                  ),
                  child: TarjetaConsultaHistoria(consulta: consulta),
                )
            else
              const EstadoVacioConsultas(),
          ],
        ),
      ),
    );
  }

  /// Encabezado del listado (.consultas-heading): título + hint a la
  /// izquierda y badge contador "N consultas" a la derecha.
  Widget _encabezadoConsultas() {
    final cantidad = _modelo.consultas.length;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Consultas realizadas',
                style: AppTheme.tituloSeccionConsultasMovil,
              ),
              const SizedBox(height: 4),
              Text(
                'De la más reciente a la más antigua',
                style: AppTheme.textoHintMovil,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppTheme.espacioSm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.espacioMd,
            vertical: AppTheme.espacioXs + 2,
          ),
          decoration: BoxDecoration(
            color: AppTheme.primarioSuave,
            borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
          ),
          child: Text(
            '$cantidad ${cantidad == 1 ? 'consulta' : 'consultas'}',
            maxLines: 1,
            style: AppTheme.textoInsigniaContador,
          ),
        ),
      ],
    );
  }
}

/// Banner del estado error(banner) (§5): caja `peligroSuave` con texto
/// `peligro` y acción "Reintentar". Sin sombras ni colores hardcodeados.
class _BannerError extends StatelessWidget {
  const _BannerError({required this.mensaje, required this.onReintentar});

  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: AppTheme.peligroSuave,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.peligro),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.error_outline,
                size: AppTheme.iconoTamanoTab,
                color: AppTheme.peligro,
              ),
              const SizedBox(width: AppTheme.espacioAcceso),
              Expanded(
                child: Text(mensaje, style: AppTheme.textoBannerPeligroMovil),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioSm),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onReintentar,
              icon: const Icon(Icons.refresh, size: AppTheme.iconoTamanoTab),
              label: const Text('Reintentar'),
            ),
          ),
        ],
      ),
    );
  }
}
