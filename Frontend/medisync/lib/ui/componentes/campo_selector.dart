import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';

/// Par valor/texto de una opción de [CampoSelector].
class OpcionSelector<T> {
  const OpcionSelector(this.valor, this.texto, {this.icono, this.contenido});

  final T valor;
  final String texto;

  /// Widget opcional a la izquierda del texto (p. ej. la foto del médico).
  final Widget? icono;

  /// Reemplaza al texto plano cuando la opción necesita formato propio
  /// (p. ej. la marca de pase de las especialidades). [texto] sigue siendo
  /// su nombre.
  final Widget? contenido;
}

/// Select con el estilo del proyecto — wrapper fino de
/// `DropdownButtonFormField` con la misma decoración de campo que el
/// `CampoFormulario` (tema de inputs: radio del proyecto, borde, fondo).
///
/// API mínima:
/// - [etiqueta]: texto del label.
/// - [items]: opciones como pares valor/texto (`OpcionSelector`).
/// - [valor]: valor inicial del campo; `null` muestra el placeholder
///   [textoVacio] (equivalente al `<option value="">` del mock-up). El
///   estado del campo es interno (semántica `FormField`): para limpiarlo
///   desde la vista, se usa [claveCampo] con una
///   `GlobalKey<FormFieldState<T>>` y su `reset()` — ver «Alta de turno».
/// - [onChanged]: `null` deshabilita el campo (cascada del mock-up).
/// - [ayuda]: texto de ayuda bajo el campo (`helperText`).
/// - [validator]: mensajes cortos por campo («Selecciona el día», etc.);
///   se define en la vista, no aquí.
/// - [textoVacio]: placeholder visible sin selección (p. ej. médico
///   deshabilitado: «Seleccione una especialidad primero»).
///
/// `key` identifica al wrapper completo (finds en los widget tests);
/// [claveCampo] es la clave del `FormField` interno: registra el estado del
/// campo para leer `value` y llamar `reset()` desde la vista y el Form.
class CampoSelector<T> extends StatelessWidget {
  const CampoSelector({
    super.key,
    required this.etiqueta,
    required this.items,
    this.claveCampo,
    this.valor,
    this.onChanged,
    this.textoVacio,
    this.ayuda,
    this.validator,
  });

  final String etiqueta;
  final List<OpcionSelector<T>> items;

  /// Clave del `FormField` interno (`GlobalKey<FormFieldState<T>>`).
  final Key? claveCampo;
  final T? valor;
  final ValueChanged<T?>? onChanged;
  final String? textoVacio;
  final String? ayuda;
  final FormFieldValidator<T?>? validator;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      key: claveCampo,
      initialValue: valor,
      items: [
        for (final opcion in items)
          DropdownMenuItem<T>(
            value: opcion.valor,
            child: opcion.contenido != null
                ? opcion.contenido!
                : opcion.icono == null
                ? Text(opcion.texto, overflow: TextOverflow.ellipsis)
                : Row(
                    children: [
                      opcion.icono!,
                      const SizedBox(width: AppTheme.espacioSm),
                      Expanded(
                        child: Text(
                          opcion.texto,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
          ),
      ],
      onChanged: onChanged,
      hint: textoVacio == null ? null : Text(textoVacio!),
      decoration: InputDecoration(labelText: etiqueta, helperText: ayuda),
      isExpanded: true,
      validator: validator,
    );
  }
}
