import 'package:flutter/material.dart';

class CampoFormulario extends StatelessWidget {
  const CampoFormulario({
    super.key,
    required this.etiqueta,
    this.controller,
    this.valorInicial,
    this.ayuda,
    this.icono,
    this.sufijo,
    this.validator,
    this.onChanged,
    this.onSaved,
    this.onFieldSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.ocultarTexto = false,
    this.habilitado = true,
  }) : assert(controller == null || valorInicial == null);

  final String etiqueta;
  final TextEditingController? controller;
  final String? valorInicial;
  final String? ayuda;
  final IconData? icono;

  /// Control al final del campo (p. ej. mostrar u ocultar la contraseña).
  final Widget? sufijo;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final FormFieldSetter<String>? onSaved;
  final ValueChanged<String>? onFieldSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool ocultarTexto;
  final bool habilitado;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      initialValue: valorInicial,
      decoration: InputDecoration(
        labelText: etiqueta,
        helperText: ayuda,
        prefixIcon: icono == null ? null : Icon(icono),
        suffixIcon: sufijo,
      ),
      validator: validator,
      onChanged: onChanged,
      onSaved: onSaved,
      onFieldSubmitted: onFieldSubmitted,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      obscureText: ocultarTexto,
      autocorrect: !ocultarTexto,
      enableSuggestions: !ocultarTexto,
      enabled: habilitado,
    );
  }
}
