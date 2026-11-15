import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/ruta_app.dart';
import '../../componentes/avatar_usuario.dart';
import '../../componentes/pagina_contenido.dart';
import '../../componentes/tarjeta.dart';
import '../../compartidas/novedades/lista_novedades.dart';
import '../../compartidas/novedades/novedades_view_model.dart';
import '../../estilos/app_theme.dart';
import '../movil/inicio/inicio_paciente_movil_view_model.dart';
import '../movil/reservar_orden/componentes/fechas_es.dart';
import '../reservas/componentes/insignia_estado_reserva.dart';

/// Portal de ESCRITORIO del paciente (RF-06 + fase web RF-10/M5): tarjeta
/// «Próxima consulta» hidratada con el MISMO `InicioPacienteMovilViewModel`
/// del portal móvil (D8 del plan web: misma semántica de segmentación —
/// primera de las próximas = RESERVADO ∧ fecha ≥ hoy, ASC; `ApiError`
/// degrada a estado vacío sin bloquear el portal). La tarjeta consume
/// `VistaReserva` (nombres por contexto, código `MS-<id>`): el modelo
/// legacy `ReservaOrden` quedó retirado. CTA «Ver todas mis reservas»
/// → la pestaña «Reservas» (RF-10 web, misma ruta `/paciente/
/// reservas-vigentes` con su etiqueta nueva — D1). SOLO estilos de
/// `AppTheme` (regla 2 de AGENTS.md).
///
/// D10-portal (mismo espíritu que D10 de la pestaña): el VM de la tarjeta
/// llega INYECTADO y COMPARTIDO del shell (`crearRutasPaciente` lo arma
/// con el repo `reservas` y el paciente de la sesión — RN-08). La vista no
/// lo construye ni compone su fuente: `initState` solo llama `montar()`
/// (primera-carga-única) — volver al portal remonta la tarjeta con SUS
/// datos, badge y CTA intactos y CERO llamadas nuevas. La vista NO hace
/// `dispose` del VM: su vida es la del router, como `modeloReservas`.
class InicioPacienteView extends StatefulWidget {
  /// Clave del CTA «Ver todas mis reservas» (widget test M5).
  static const claveCta = Key('inicio-paciente-cta-reservas');

  const InicioPacienteView({
    super.key,
    required this.modelo,
    this.novedades,
  });

  /// VM COMPARTIDO del shell (D10-portal): única instancia de
  /// `InicioPacienteMovilViewModel` con vida del router; la vista SOLO lo
  /// monta (`montar()`) y lo escucha.
  final InicioPacienteMovilViewModel modelo;

  /// Modelo compartido de novedades; null → solo semillas demo.
  final NovedadesViewModel? novedades;

  @override
  State<InicioPacienteView> createState() => _InicioPacienteViewState();
}

class _InicioPacienteViewState extends State<InicioPacienteView> {
  late final InicioPacienteMovilViewModel _modelo = widget.modelo;

  @override
  void initState() {
    super.initState();
    // D10-portal: la entrada del montaje del VM compartido. Si el VM nunca
    // consultó dispara la carga (una consulta); si ya consultó una vez
    // (datos, vacío o ApiError asimilado) NO opera: la tarjeta quedó
    // servida en el shell (0 llamadas en el remontaje).
    _modelo.montar();
  }

  Widget _consulta(BuildContext context) {
    return ListenableBuilder(
      listenable: _modelo,
      builder: (context, _) {
        final consulta = _modelo.proximaConsulta;
        return Tarjeta(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // El ícono y el título conservan el layout de siempre; el
                  // badge del estado entra a su lado derecha (mockup).
                  Icon(
                    Icons.event_outlined,
                    size: 40,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: AppTheme.espacioMd),
                  Expanded(
                    child: Text(
                      'Próxima consulta',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (consulta != null)
                    InsigniaEstadoReserva(estado: consulta.reserva.estado),
                ],
              ),
              const SizedBox(height: AppTheme.espacioMd),
              // Máquina de 3 estados del cuerpo de la tarjeta (RF-10 web):
              // 1) `cargando` de la lectura del historial → indicador de
              //    carga inline (spinner chico + copy de contexto) en vez
              //    del falso «vacío» de arranque; sin estilo hardcodeado
              //    (regla 2 de AGENTS.md: solo `Theme`/`AppTheme`).
              // 2) carga terminada sin consulta (también cuando la lectura
              //    degrada por ApiError — D8) → vacío de siempre.
              // 3) hay consulta → filas de datos + badge (heading) + CTA.
              if (_modelo.cargando)
                Row(
                  children: [
                    SizedBox(
                      width: AppTheme.iconoTamanoLugar,
                      height: AppTheme.iconoTamanoLugar,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: AppTheme.espacioSm),
                    const Flexible(
                      child: Text(
                        'Buscando tu próxima consulta…',
                        style: AppTheme.textoDetalleMeta,
                      ),
                    ),
                  ],
                )
              else if (consulta == null)
                // Vacío de SIEMPRE (también cuando la carga degrada por
                // ApiError — el portal no se bloquea).
                const Text('No hay próximas consultas disponibles.')
              else ...[
                Row(
                  children: [
                    AvatarPersona(
                      key: const Key('avatar-medico-proxima-consulta'),
                      url: consulta.urlFotoMedico,
                      nombre: consulta.medico,
                      radio: AppTheme.radioAvatarListaChico,
                    ),
                    const SizedBox(width: AppTheme.espacioSm),
                    Expanded(child: Text('Médico: ${consulta.medico}')),
                  ],
                ),
                Text('Especialidad: ${consulta.especialidad}'),
                Text('Fecha: ${_fechaLargaConHora(consulta.reserva.fecha)}'),
                Text('Consultorio: ${consulta.consultorio}'),
                Text('Código: ${consulta.codigo}'),
                Center(
                  child: TextButton(
                    key: InicioPacienteView.claveCta,
                    onPressed: () => context.goNamed(
                      RutaApp.pacienteReservasVigentes.name,
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primario,
                    ),
                    child: const Text(
                      'Ver todas mis reservas',
                      style: AppTheme.textoEnlacePrimarioMovil,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Fecha larga es-UY de `fechas_es` (no el `day/month/year` crudo) + hora
  /// cuando el transporte la trae («Miércoles 5 de noviembre de 2026,
  /// 09:30») — igual criterio de degradación a medianoche que
  /// `TarjetaReserva`.
  String _fechaLargaConHora(DateTime fecha) {
    final conHora = fecha.hour != 0 || fecha.minute != 0;
    return conHora
        ? diaYHora(fecha)
        : '${nombreDiaSemana(fecha)} ${fechaLarga(fecha)}';
  }

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: 'Inicio de paciente',
    descripcion: 'Tu espacio de atención y novedades institucionales.',
    child: LayoutBuilder(
      builder: (context, constraints) {
        final seccionNovedades = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Novedades institucionales',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            ListaNovedades(modelo: widget.novedades),
          ],
        );
        if (constraints.maxWidth < 760) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _consulta(context),
              const SizedBox(height: AppTheme.espacioLg),
              seccionNovedades,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _consulta(context)),
            const SizedBox(width: AppTheme.espacioLg),
            Expanded(child: seccionNovedades),
          ],
        );
      },
    ),
  );
}
