import 'package:flutter/material.dart';

import '../../../domain/models/acceso_historia_clinica.dart';
import '../../../l10n/idioma_app.dart';
import '../../estilos/app_theme.dart';

/// Un acceso a una historia clínica: fecha y hora, quién lo hizo (con su
/// perfil), de qué paciente, qué abrió y si se le permitió. En pantallas
/// anchas va en una fila con columnas; en angostas se apila.
///
/// El paciente ve los suyos sin la columna de paciente ni el resultado (solo
/// recibe accesos permitidos).
class FilaAccesoHistoriaClinica extends StatelessWidget {
  const FilaAccesoHistoriaClinica({
    super.key,
    required this.acceso,
    this.mostrarPaciente = true,
    this.mostrarResultado = true,
  });

  final AccesoHistoriaClinica acceso;
  final bool mostrarPaciente;
  final bool mostrarResultado;

  /// Ancho a partir del cual la fila va en columnas.
  static const anchoEnColumnas = 720.0;

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    final secundario = TextStyle(color: paleta.textoSecundario, fontSize: 13);
    final fecha = Text(
      _fechaHora(acceso.fecha),
      style: TextStyle(color: paleta.textoSecundario),
    );
    final lector = Wrap(
      spacing: AppTheme.espacioSm,
      runSpacing: AppTheme.espacioXs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          acceso.lector,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        if (acceso.perfil case final perfil?)
          _Etiqueta(
            texto: perfil.texto,
            fondo: paleta.primarioSuave,
            color: paleta.primario,
          ),
      ],
    );
    final paciente = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(acceso.pacienteNombre ?? textosActuales.accesoPacienteDesconocido),
        if (acceso.pacienteCi case final ci?)
          Text(textosActuales.medCiDato(ci), style: secundario),
      ],
    );
    final recurso = Text(acceso.descripcionRecurso);
    final resultado = _Etiqueta(
      key: ValueKey('resultado-acceso-${acceso.id}'),
      texto: acceso.permitido
          ? textosActuales.accesoPermitido
          : textosActuales.accesoDenegado,
      fondo: (acceso.permitido ? AppTheme.exito : AppTheme.peligro).withValues(
        alpha: 0.14,
      ),
      color: AppTheme.colorConPaleta(
        context,
        acceso.permitido ? AppTheme.exito : AppTheme.peligro,
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.espacioSm + 2),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= anchoEnColumnas) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 140, child: fecha),
                Expanded(flex: 4, child: lector),
                if (mostrarPaciente) ...[
                  const SizedBox(width: AppTheme.espacioMd),
                  Expanded(flex: 4, child: paciente),
                ],
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(flex: 3, child: recurso),
                if (mostrarResultado) ...[
                  const SizedBox(width: AppTheme.espacioMd),
                  SizedBox(
                    width: 100,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: resultado,
                    ),
                  ),
                ],
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: fecha),
                  if (mostrarResultado) resultado,
                ],
              ),
              const SizedBox(height: AppTheme.espacioXs),
              lector,
              const SizedBox(height: AppTheme.espacioXs),
              Text(acceso.descripcionRecurso, style: secundario),
              if (mostrarPaciente) ...[
                const SizedBox(height: AppTheme.espacioXs),
                paciente,
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({
    super.key,
    required this.texto,
    required this.fondo,
    required this.color,
  });

  final String texto;
  final Color fondo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioSm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

String _dos(int valor) => valor.toString().padLeft(2, '0');

/// «04/12/2026 10:15».
String _fechaHora(DateTime fecha) =>
    '${_dos(fecha.day)}/${_dos(fecha.month)}/${fecha.year} '
    '${_dos(fecha.hour)}:${_dos(fecha.minute)}';
