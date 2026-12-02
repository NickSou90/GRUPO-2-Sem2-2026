import 'package:flutter/material.dart';

import '../../../domain/models/pase_paciente.dart';
import '../../componentes/banner_mensaje.dart';
import '../../estilos/app_theme.dart';
import 'mis_pases_view.dart' show fechaCortaPase;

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
    final cuando = switch (dias) {
      0 => 'vence hoy',
      1 => 'vence mañana',
      _ => 'vence en $dias días',
    };
    return 'Tu pase de ${pase.especialidad} $cuando '
        '(${fechaCortaPase(pase.fechaVencimiento)}). Si lo necesitas, '
        'pide a tu médico que lo renueve.';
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
              label: const Text('Ver mis pases'),
            ),
          ),
      ],
    );
  }
}
