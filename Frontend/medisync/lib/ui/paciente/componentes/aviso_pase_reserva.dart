import 'package:flutter/material.dart';

import '../../../domain/models/pase_paciente.dart';
import '../../componentes/banner_mensaje.dart';
import '../../estilos/app_theme.dart';
import '../pases/mis_pases_view.dart' show fechaCortaPase;

/// Aviso del wizard de reserva (web y móvil) sobre el pase de la
/// especialidad elegida: si no lo requiere, si el paciente tiene uno que
/// sirve (y hasta cuándo) o por qué no va a poder reservar (RN-02).
///
/// No bloquea la confirmación: el backend sigue siendo el que decide (409
/// «La especialidad requiere un pase habilitado y vigente.»).
class AvisoPaseReserva extends StatelessWidget {
  const AvisoPaseReserva({super.key, required this.aviso, this.onVerPases});

  final AvisoPase aviso;

  /// Abre «Mis pases»; el botón solo aparece si la especialidad exige pase.
  final VoidCallback? onVerPases;

  static const clave = Key('aviso-pase-reserva');
  static const claveVerPases = Key('aviso-pase-ver-mis-pases');
  static const textoVerPases = 'Ver mis pases';

  static const textoNoRequiere = 'Esta especialidad no requiere pase.';
  static const textoRequiereSinDatos =
      'Esta especialidad requiere un pase vigente otorgado por su médico.';
  static const textoSinPase =
      'Esta especialidad requiere un pase vigente y usted no tiene uno. '
      'Solicítelo a su médico para poder reservar.';
  static const textoEnUso =
      'Esta especialidad requiere pase y el suyo ya lo usa otra reserva '
      'activa. Si cancela esa reserva, el pase vuelve a quedar disponible.';

  static String textoTienePase(DateTime vence) =>
      'Esta especialidad requiere pase. Tiene uno vigente hasta el '
      '${fechaCortaPase(vence)}.';

  static String textoVenceAntes(DateTime vence) =>
      'Esta especialidad requiere pase y el suyo vence el '
      '${fechaCortaPase(vence)}, antes del día elegido. Elija un día hasta '
      'esa fecha.';

  @override
  Widget build(BuildContext context) {
    final pase = aviso.pase;
    final (tipo, texto) = switch (aviso.estado) {
      EstadoPaseReserva.noRequiere => (TipoBanner.informacion, textoNoRequiere),
      EstadoPaseReserva.requiereSinDatos => (
        TipoBanner.informacion,
        textoRequiereSinDatos,
      ),
      EstadoPaseReserva.tienePase => (
        TipoBanner.exito,
        textoTienePase(pase!.fechaVencimiento),
      ),
      EstadoPaseReserva.venceAntes => (
        TipoBanner.error,
        textoVenceAntes(pase!.fechaVencimiento),
      ),
      EstadoPaseReserva.enUso => (TipoBanner.error, textoEnUso),
      EstadoPaseReserva.sinPase => (TipoBanner.error, textoSinPase),
    };
    final verPases = onVerPases;
    return Column(
      key: clave,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BannerMensaje(tipo: tipo, texto: texto),
        if (verPases != null && aviso.estado != EstadoPaseReserva.noRequiere)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: claveVerPases,
              onPressed: verPases,
              icon: const Icon(Icons.verified_outlined, size: 18),
              label: const Text(textoVerPases),
            ),
          ),
      ],
    );
  }
}

/// ¿El aviso deja seguro que la reserva va a rebotar? (sin pase, en uso o
/// vencido antes del día elegido). Con eso el wizard deshabilita
/// «Confirmar»; sin datos de pases nunca bloquea.
bool avisoBloqueaReserva(AvisoPase? aviso) => switch (aviso?.estado) {
  EstadoPaseReserva.sinPase ||
  EstadoPaseReserva.enUso ||
  EstadoPaseReserva.venceAntes => true,
  _ => false,
};

/// Para el calendario: qué días con cupo no tienen pase válido (se pintan de
/// morado). null si la especialidad no exige pase o no hay datos de pases.
bool Function(DateTime fecha)? diasSinPaseValido({
  required bool requierePase,
  required int especialidadId,
  required List<PasePaciente>? pases,
}) {
  if (!requierePase || pases == null) return null;
  return (fecha) => !pases.any(
    (pase) => pase.especialidadId == especialidadId && pase.sirvePara(fecha),
  );
}

/// Orden del selector: primero las que se pueden reservar hoy (no exigen
/// pase o el paciente tiene uno vigente), después las bloqueadas. Estable:
/// dentro de cada grupo respeta el orden original.
List<T> ordenarPorPase<T>(
  List<T> opciones, {
  required bool Function(T opcion) requierePase,
  required bool Function(T opcion) tienePase,
}) {
  bool reservable(T opcion) => !requierePase(opcion) || tienePase(opcion);
  return [
    ...opciones.where(reservable),
    ...opciones.where((opcion) => !reservable(opcion)),
  ];
}

/// Opción de especialidad en el selector del wizard (web y móvil), RN-02:
/// - no exige pase → solo el nombre;
/// - exige pase y el paciente no tiene uno que le sirva hoy → candado y
///   « · requiere pase» en cursiva ámbar;
/// - exige pase y el paciente tiene uno vigente → insignia verde y
///   « · tiene pase» en cursiva verde.
class EtiquetaEspecialidadReserva extends StatelessWidget {
  const EtiquetaEspecialidadReserva({
    super.key,
    required this.nombre,
    required this.requierePase,
    this.tienePase = false,
    this.estilo,
  });

  final String nombre;
  final bool requierePase;
  final bool tienePase;

  /// Estilo del nombre (el de la lista donde se muestra).
  final TextStyle? estilo;

  static const marcaRequierePase = ' · requiere pase';
  static const marcaTienePase = ' · tiene pase';

  @override
  Widget build(BuildContext context) {
    final texto = Text.rich(
      TextSpan(
        text: nombre,
        style: estilo,
        children: [
          if (requierePase)
            TextSpan(
              text: tienePase ? marcaTienePase : marcaRequierePase,
              style: tienePase
                  ? AppTheme.textoMarcaTienePase
                  : AppTheme.textoMarcaRequierePase,
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    if (!requierePase) return texto;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          tienePase ? Icons.verified : Icons.lock_outline,
          size: AppTheme.iconoTamanoMarcaPase,
          color: tienePase
              ? AppTheme.colorConPaleta(context, AppTheme.exito)
              : AppTheme.colorRequierePase,
        ),
        const SizedBox(width: AppTheme.espacioSm),
        Flexible(child: texto),
      ],
    );
  }
}

/// ¿El paciente tiene hoy un pase que le sirva para [especialidadId]?
/// `false` también cuando los pases no se pudieron leer ([pases] null).
bool tienePaseVigentePara(List<PasePaciente>? pases, int especialidadId) =>
    evaluarPaseParaReserva(
      requierePase: true,
      especialidadId: especialidadId,
      pases: pases,
      fecha: DateTime.now(),
    ).estado ==
    EstadoPaseReserva.tienePase;
