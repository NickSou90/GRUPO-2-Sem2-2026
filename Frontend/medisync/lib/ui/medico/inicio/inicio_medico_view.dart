import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../componentes/pagina_contenido.dart';
import '../../estilos/app_theme.dart';
import '../componentes/navbar_medico.dart';

class InicioMedicoView extends StatelessWidget {
  const InicioMedicoView({super.key});

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: 'Inicio de médico',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioMd,
      children: [
        const Text(
          'MÓDULOS Y FUNCIONES DISPONIBLES',
          style: AppTheme.migaCategoria,
        ),
        for (final seccion in SeccionMedico.values.where(
          (s) => s != SeccionMedico.inicio,
        ))
          _AccesoMedico(seccion: seccion),
      ],
    ),
  );
}

class _AccesoMedico extends StatelessWidget {
  const _AccesoMedico({required this.seccion});

  final SeccionMedico seccion;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final destacada = seccion == SeccionMedico.turnos;
      final padding = EdgeInsets.all(
        constraints.maxWidth < AppTheme.anchoFormulario
            ? AppTheme.espacioMd
            : AppTheme.espacioLg,
      );
      final contenido = Row(
        children: [
          Container(
            width: AppTheme.ladoIconoModulo,
            height: AppTheme.ladoIconoModulo,
            decoration: BoxDecoration(
              color: destacada ? AppTheme.superficie : AppTheme.primarioSuave,
              borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
            ),
            child: Icon(seccion.icono, color: AppTheme.primario),
          ),
          const SizedBox(width: AppTheme.espacioMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppTheme.espacioXs,
              children: [
                Text(
                  seccion.texto,
                  style: destacada
                      ? AppTheme.tituloModuloDestacado
                      : AppTheme.tituloSeccion,
                ),
                Text(
                  seccion.descripcion,
                  style: destacada
                      ? AppTheme.descripcionModuloDestacado
                      : AppTheme.descripcionPagina,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTheme.espacioSm),
          Icon(
            Icons.chevron_right,
            color: destacada ? AppTheme.superficie : AppTheme.textoSecundario,
          ),
        ],
      );
      final clave = ValueKey('acceso-medico-${seccion.name}');
      void abrir() => context.goNamed(seccion.ruta.name);
      if (destacada) {
        return FilledButton(
          key: clave,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primario,
            foregroundColor: AppTheme.superficie,
            padding: padding,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
            ),
          ),
          onPressed: abrir,
          child: contenido,
        );
      }
      return Semantics(
        button: true,
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          color: AppTheme.superficie,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
            side: const BorderSide(color: AppTheme.borde),
          ),
          child: InkWell(
            key: clave,
            onTap: abrir,
            child: Padding(padding: padding, child: contenido),
          ),
        ),
      );
    },
  );
}
