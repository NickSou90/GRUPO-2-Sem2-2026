import 'package:flutter/material.dart';

import '../../../domain/models/pase_paciente.dart';
import '../../componentes/banner_mensaje.dart';
import '../../estilos/app_theme.dart';
import 'mis_pases_view.dart' show fechaCortaPase;
import '../../../l10n/idioma_app.dart';

/// Aviso del inicio (web y móvil) por cada pase vigente que vence en los
/// próximos [diasAvisoVencimientoPase] días: «Su pase de Cardiología vence
/// en 5 días (23/11/2026)». Sin pases por vencer no ocupa lugar.
class AvisoPasesPorVencer extends StatelessWidget {
  const AvisoPasesPorVencer({
    super.key,
    required this.pases,
    this.hoy,
    this.onVerPases,
  });

  /// Pases del paciente; null (sin datos) → nada.
  final List<PasePaciente>? pases;

  /// Reloj para tests; null → hoy.
  final DateTime? hoy;

  /// Abre «Mis pases» desde el aviso.
  final VoidCallback? onVerPases;

  static const clave = Key('aviso-pases-por-vencer');

  static String texto(PasePaciente pase, DateTime hoy) {
    final dias = diasParaVencer(pase, hoy);
    return textosActuales.pacPasePorVencer(
      pase.especialidad,
      textosActuales.pacPaseVence(dias),
      fechaCortaPase(pase.fechaVencimiento),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ahora = hoy ?? DateTime.now();
    final porVencer = pasesPorVencer(pases, hoy: ahora);
    if (porVencer.isEmpty) return const SizedBox.shrink();
    final verPases = onVerPases;
    return Column(
      key: clave,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, pase) in porVencer.indexed) ...[
          if (i > 0) const SizedBox(height: AppTheme.espacioSm),
          BannerMensaje(
            tipo: TipoBanner.informacion,
            texto: texto(pase, ahora),
          ),
        ],
        if (verPases != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: verPases,
              icon: const Icon(Icons.verified_outlined, size: 18),
              label: Text(textosActuales.pacVerMisPases),
            ),
          ),
      ],
    );
  }
}
