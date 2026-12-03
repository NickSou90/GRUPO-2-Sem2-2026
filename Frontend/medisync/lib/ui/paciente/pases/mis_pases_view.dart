import 'package:flutter/material.dart';

import '../../../data/repositories/pase_repo.dart';
import '../../../domain/models/pase_paciente.dart';
import '../../componentes/pagina_contenido.dart';
import '../../estilos/app_theme.dart';
import 'mis_pases_view_model.dart';
import '../../../l10n/idioma_app.dart';

/// «Mis pases» del paciente (web y móvil): los pases que le otorgaron sus
/// médicos, para qué especialidad son, hasta cuándo valen y si hoy le sirven
/// para reservar.
///
/// [movil] cambia solo el marco: en web va dentro de `PaginaContenido` con
/// su título; en móvil el título lo pone la cabecera del shell y la lista se
/// refresca deslizando hacia abajo.
class MisPasesView extends StatefulWidget {
  const MisPasesView({
    super.key,
    required this.repositorio,
    this.movil = false,
  });

  final PasesPacienteRepo repositorio;
  final bool movil;

  static String get titulo => textosActuales.pacMisPases;
  static String get descripcion => textosActuales.pacMisPasesExplicacion;
  static String get textoVacio => textosActuales.pacSinPases;

  @override
  State<MisPasesView> createState() => _MisPasesViewState();
}

class _MisPasesViewState extends State<MisPasesView> {
  late final MisPasesViewModel _modelo = MisPasesViewModel(widget.repositorio);

  @override
  void initState() {
    super.initState();
    _modelo.cargar();
  }

  @override
  void dispose() {
    _modelo.dispose();
    super.dispose();
  }

  Widget _contenido() {
    final pases = _modelo.pases;
    if (pases == null && _modelo.cargando) {
      return Padding(
        padding: EdgeInsets.all(AppTheme.espacioLg),
        child: Center(
          child: CircularProgressIndicator(semanticsLabel: textosActuales.pacCargandoPases),
        ),
      );
    }
    if (pases == null) {
      return _Caja(
        child: Column(
          children: [
            Text(
              _modelo.error ?? MisPasesViewModel.textoErrorGenerico,
              textAlign: TextAlign.center,
              style: AppTheme.estiloConPaleta(
                context,
                AppTheme.textoEstadoVacioMovil,
              ),
            ),
            const SizedBox(height: AppTheme.espacioSm),
            TextButton.icon(
              key: const Key('mis-pases-reintentar'),
              onPressed: _modelo.cargar,
              icon: const Icon(Icons.refresh),
              label: Text(textosActuales.comunReintentar),
            ),
          ],
        ),
      );
    }
    if (pases.isEmpty) {
      return _Caja(
        child: Text(
          MisPasesView.textoVacio,
          textAlign: TextAlign.center,
          style: AppTheme.estiloConPaleta(
            context,
            AppTheme.textoEstadoVacioMovil,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, pase) in pases.indexed) ...[
          if (i > 0) const SizedBox(height: AppTheme.espacioSm),
          TarjetaPase(key: ValueKey('pase-${pase.id}'), pase: pase),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _modelo,
      builder: (context, _) {
        if (!widget.movil) {
          return PaginaContenido(
            titulo: MisPasesView.titulo,
            descripcion: MisPasesView.descripcion,
            child: _contenido(),
          );
        }
        return RefreshIndicator(
          onRefresh: _modelo.cargar,
          child: ListView(
            primary: false,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppTheme.espacioMd,
              AppTheme.espacioMd,
              AppTheme.espacioMd,
              AppTheme.espacioLg,
            ),
            children: [_contenido()],
          ),
        );
      },
    );
  }
}

/// Tarjeta de un pase: especialidad, situación, vencimiento y médico.
class TarjetaPase extends StatelessWidget {
  const TarjetaPase({super.key, required this.pase});

  final PasePaciente pase;

  String get _textoVencimiento {
    final fecha = fechaCortaPase(pase.fechaVencimiento);
    return switch (pase.situacion) {
      SituacionPase.vencido => textosActuales.pacPaseVencio(fecha),
      SituacionPase.consumido => textosActuales.pacPaseUsado,
      SituacionPase.enUso => textosActuales.pacPaseEnUsoVence(fecha),
      SituacionPase.vigente => textosActuales.pacPaseVenceEl(fecha),
    };
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return _Caja(
      alinear: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.verified_outlined,
            color: pase.situacion == SituacionPase.vigente
                ? esquema.tertiary
                : AppTheme.paleta(context).textoSecundario,
          ),
          const SizedBox(width: AppTheme.espacioSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppTheme.espacioSm,
                  runSpacing: AppTheme.espacioXs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(pase.especialidad, style: AppTheme.textoAccionMovil),
                    InsigniaSituacionPase(situacion: pase.situacion),
                  ],
                ),
                const SizedBox(height: AppTheme.espacioXs),
                Text(
                  _textoVencimiento,
                  style: AppTheme.textoDescripcionAccionMovil,
                ),
                if (pase.medico case final medico?)
                  Text(
                    textosActuales.pacOtorgadoPor(medico),
                    style: AppTheme.textoDescripcionAccionMovil,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Insignia de la situación del pase (mismo formato que la de las reservas).
class InsigniaSituacionPase extends StatelessWidget {
  const InsigniaSituacionPase({super.key, required this.situacion});

  final SituacionPase situacion;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final (fondo, texto) = switch (situacion) {
      SituacionPase.vigente => (
        esquema.tertiaryContainer,
        esquema.onTertiaryContainer,
      ),
      SituacionPase.enUso => (
          AppTheme.paleta(context).primarioSuave,
          AppTheme.paleta(context).primario,
        ),
      SituacionPase.vencido => (
        esquema.errorContainer,
        esquema.onErrorContainer,
      ),
      SituacionPase.consumido => (
        AppTheme.paleta(context).fondoControl,
        AppTheme.paleta(context).textoSecundario,
      ),
    };
    return Container(
      padding: AppTheme.paddingInsigniaContador,
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
      ),
      child: Text(
        situacion.etiqueta,
        style: AppTheme.textoEtiquetaEstado.copyWith(color: texto),
      ),
    );
  }
}

/// «dd/mm/aaaa» para los vencimientos de pases.
String fechaCortaPase(DateTime fecha) =>
    '${fecha.day.toString().padLeft(2, '0')}/'
    '${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';

class _Caja extends StatelessWidget {
  const _Caja({required this.child, this.alinear = true});

  final Widget child;
  final bool alinear;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTheme.espacioMd),
    alignment: alinear ? Alignment.center : null,
    decoration: BoxDecoration(
      color: AppTheme.paleta(context).superficie,
      borderRadius: BorderRadius.circular(AppTheme.radio),
      border: Border.all(color: AppTheme.paleta(context).borde),
    ),
    child: child,
  );
}
