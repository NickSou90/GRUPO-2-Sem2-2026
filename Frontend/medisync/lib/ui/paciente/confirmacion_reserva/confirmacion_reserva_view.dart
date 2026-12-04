// Pantalla «¡Reserva Confirmada!» del paciente (CU 2.2, fase visual) — fiel
// al mock-up `Mock-Ups-mediSync/src/Paciente/Confirmacion_Reserva`: tarjeta
// blanca de 580px con círculo de éxito, título, subtítulo, badge de código,
// bloques de datos, nota de ventanilla (15 min por RN-06 — gana el backend,
// no los 30 del mock) y acciones «Nueva Reserva» / «Ir al Inicio».
//
// No usa repositorio: el paquete llega por `extra` de navegación
// (`DatosConfirmacionReserva`, armado por la V2 tras el 201). Con
// deep-link sin datos muestra el aviso y el botón de vuelta, sin crash.
// Nada de `ApiClient`/`TokenProvider` acá.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/ruta_app.dart';
import '../../componentes/banner_mensaje.dart';
import '../../estilos/app_theme.dart';
import '../reservar_orden/reservar_orden_view_model.dart';
import 'confirmacion_reserva_view_model.dart';
import '../../../l10n/idioma_app.dart';

class ConfirmacionReservaView extends StatelessWidget {
  const ConfirmacionReservaView({super.key, this.datos});

  /// Paquete `DatosConfirmacionReserva` del `extra` de navegación; null en
  /// la apertura sin datos.
  final DatosConfirmacionReserva? datos;

  void _nuevaReserva(BuildContext context) {
    // El ticket se apiló sobre el formulario: `pop` vuelve con estado
    // fresco (el shell reconstruye la vista). Sin historial previo
    // (deep-link), navega directo al formulario.
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(RutaApp.pacienteReservarOrden.name);
    }
  }

  void _irAlInicio(BuildContext context) =>
      context.goNamed(RutaApp.paciente.name);

  @override
  Widget build(BuildContext context) {
    final modelo = ConfirmacionReservaViewModel(datos);
    final pantallasAngostas = MediaQuery.sizeOf(context).width < 420;
    final paddingTarjeta =
        pantallasAngostas ? AppTheme.espacioMd : AppTheme.espacioXl;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppTheme.anchoTarjetaModal,
          ),
          child: Material(
            color: AppTheme.paleta(context).superficie,
            borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
                border: Border.all(color: AppTheme.paleta(context).borde),
                boxShadow: AppTheme.sombraTarjeta,
              ),
              padding: EdgeInsets.all(paddingTarjeta),
              child: datos == null
                  ? _avisoSinDatos(context, modelo)
                  : _ticket(context, modelo, pantallasAngostas),
            ),
          ),
        ),
      ),
    );
  }

  // -- Aviso de apertura sin datos (deep-link) ---------------------------

  Widget _avisoSinDatos(BuildContext context, ConfirmacionReservaViewModel modelo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BannerMensaje(
          tipo: TipoBanner.informacion,
          texto: textosActuales.pacSinDatosReserva,
        ),
        const SizedBox(height: AppTheme.espacioMd),
        OutlinedButton(
          onPressed: () => _nuevaReserva(context),
          child: Text(textosActuales.comunVolver),
        ),
      ],
    );
  }

  // -- Ticket del mock-up -------------------------------------------------

  Widget _ticket(
    BuildContext context,
    ConfirmacionReservaViewModel modelo,
    bool pantallasAngostas,
  ) {
    final datos = modelo.datos!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Encabezado: círculo de éxito + títulos + badge del código.
        Column(
          children: [
            ContenedorExito(icono: Icons.check),
            const SizedBox(height: AppTheme.espacioMd),
            Text(
              textosActuales.pacReservaConfirmada,
              style: AppTheme.tituloTarjetaModal,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.espacioXs),
            Text(
              textosActuales.pacReservaConfirmadaDetalle,
              style: AppTheme.subtituloTarjetaModal,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.espacioSm),
            InsigniaCodigo(texto: modelo.textoCodigo!),
          ],
        ),
        const SizedBox(height: AppTheme.espacioLg),
        // Bloque: Datos del Paciente (oculto cuando el repo no lo provee).
        if (datos.datosPaciente != null) ...[
          BloqueDatos(
            icono: Icons.person_outline,
            titulo: textosActuales.pacDatosPaciente,
            pantallasAngostas: pantallasAngostas,
            campos: [
              CampoInfo(textosActuales.comunNombreCompleto, datos.datosPaciente!.nombre),
              CampoInfo(textosActuales.comunCedula, datos.datosPaciente!.cedula),
              CampoInfo(
                textosActuales.pacCorreoContacto,
                datos.datosPaciente!.correo,
                anchoCompleto: true,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioMd),
        ],
        // Bloque: Detalles de la Reserva.
        BloqueDatos(
          icono: Icons.event_available_outlined,
          titulo: textosActuales.pacDetallesReserva,
          pantallasAngostas: pantallasAngostas,
          campos: [
            CampoInfo(
              textosActuales.comunEspecialidad,
              datos.nombreEspecialidad ??
                  ConfirmacionReservaViewModel.textoNoResuelto,
            ),
            CampoInfo(
              textosActuales.rolMedico,
              datos.nombreMedico ??
                  ConfirmacionReservaViewModel.textoNoResuelto,
            ),
            CampoInfo(
              textosActuales.pacDiaYHora,
              modelo.textoDiaHora!,
              destacado: true,
            ),
            CampoInfo(
              textosActuales.comunEstado,
              modelo.textoEstado!,
              // El badge del mock viaja como valor; el valor como pill de
              // éxito con texto blanco.
              pill: true,
            ),
            CampoInfo(
              textosActuales.comunConsultorio,
              datos.nombreConsultorio ??
                  ConfirmacionReservaViewModel.textoNoResuelto,
            ),
            CampoInfo(
              textosActuales.pacNumeroAtencion,
              modelo.textoNumero!,
            ),
          ],
        ),
        const SizedBox(height: AppTheme.espacioMd),
        // Nota informativa (RN-06: 15 minutos, gana el backend).
        ContenedorNota(texto: textosActuales.pacGuardaIdentificador),
        const SizedBox(height: AppTheme.espacioLg),
        // Acciones: apiladas en pantallas angostas.
        if (pantallasAngostas) ...[
          OutlinedButton.icon(
            onPressed: () => _nuevaReserva(context),
            icon: const Icon(Icons.add_circle_outline),
            label: Text(textosActuales.pacNuevaReserva),
          ),
          const SizedBox(height: AppTheme.espacioSm),
          FilledButton.icon(
            onPressed: () => _irAlInicio(context),
            icon: const Icon(Icons.home_outlined),
            label: Text(textosActuales.comunIrAlInicio),
          ),
        ] else
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _nuevaReserva(context),
                  icon: const Icon(Icons.add_circle_outline),
                  label: Text(textosActuales.pacNuevaReserva),
                ),
              ),
              const SizedBox(width: AppTheme.espacioSm),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _irAlInicio(context),
                  icon: const Icon(Icons.home_outlined),
                  label: Text(textosActuales.comunIrAlInicio),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

// -- Piezas visuales del mock ------------------------------------------------

/// Círculo de éxito del encabezado (mock `icon-success-circle`, 72px:
/// fondo suave + ícono de marca).
class ContenedorExito extends StatelessWidget {
  const ContenedorExito({super.key, required this.icono});

  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).primarioSuave,
        shape: BoxShape.circle,
      ),
      child: Icon(icono, size: 44, color: AppTheme.paleta(context).primario),
    );
  }
}

/// Badge del código del ticket: pill sutil con texto primario (misma
/// familia visual del badge de la V2; el mock usa verde sutil — decisión
/// documentada: tokens de la paleta azul del sistema).
class InsigniaCodigo extends StatelessWidget {
  const InsigniaCodigo({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioLg,
        vertical: AppTheme.espacioSm,
      ),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).primarioSuave,
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.confirmation_number_outlined,
              size: 16, color: AppTheme.paleta(context).primario),
          const SizedBox(width: AppTheme.espacioXs),
          Flexible(
            child: Text(
              texto,
              style: AppTheme.textoInsignia.copyWith(color: AppTheme.paleta(context).primario),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cinta de la nota informativa de ventanilla (alert de info del mock):
/// fondo de caja + borde con ícono de información.
class ContenedorNota extends StatelessWidget {
  const ContenedorNota({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).fondoCaja,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outlined,
            size: 20,
            color: AppTheme.colorConPaleta(context, AppTheme.informacion),
          ),
          const SizedBox(width: AppTheme.espacioSm),
          Expanded(
            child: Text(
              texto,
              style: AppTheme.textoAyudaCampo,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bloque de datos con título e ícono (person / calendar del mock).
class BloqueDatos extends StatelessWidget {
  const BloqueDatos({
    super.key,
    required this.icono,
    required this.titulo,
    required this.campos,
    required this.pantallasAngostas,
  });

  final IconData icono;
  final String titulo;
  final List<CampoInfo> campos;
  final bool pantallasAngostas;

  @override
  Widget build(BuildContext context) {
    // Grid del mock: en pantallas con ancho se forman filas de dos campos
    // (col-sm-6), con los de `anchoCompleto` en fila propia; en angostas,
    // todo apilado.
    final filas = <List<CampoInfo>>[];
    if (pantallasAngostas) {
      for (final campo in campos) {
        filas.add([campo]);
      }
    } else {
      var pendientes = <CampoInfo>[...campos];
      while (pendientes.isNotEmpty) {
        final primero = pendientes.removeAt(0);
        if (primero.anchoCompleto || pendientes.isEmpty) {
          filas.add([primero]);
        } else {
          filas.add([primero, pendientes.removeAt(0)]);
        }
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icono, size: 18, color: AppTheme.paleta(context).primario),
            const SizedBox(width: AppTheme.espacioSm),
            // Flexible: el título largo nunca desborda en pantallas angostas.
            Expanded(child: Text(titulo, style: AppTheme.tituloSeccion)),
          ],
        ),
        const SizedBox(height: AppTheme.espacioSm),
        for (final fila in filas) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final campo in fila)
                Expanded(
                  child: CeldaInfo(campo: campo),
                ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioSm),
        ],
      ],
    );
  }
}

/// Par label/valor de los bloques del ticket.
class CampoInfo {
  const CampoInfo(
    this.etiqueta,
    this.valor, {
    this.anchoCompleto = false,
    this.destacado = false,
    this.pill = false,
  });

  final String etiqueta;
  final String valor;
  /// Ocupa su propia fila (columna `col-12` del mock).
  final bool anchoCompleto;
  /// Valor en `primario` semi-negrita (el mock lo realza).
  final bool destacado;
  /// El valor viaja como pill de éxito (estado «Confirmada»).
  final bool pill;
}

class CeldaInfo extends StatelessWidget {
  const CeldaInfo({super.key, required this.campo});

  final CampoInfo campo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppTheme.espacioSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(campo.etiqueta, style: AppTheme.textoAyudaCampo),
          const SizedBox(height: 2),
          if (campo.pill)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.espacioSm,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: AppTheme.colorConPaleta(context, AppTheme.exito),
                borderRadius:
                    BorderRadius.circular(AppTheme.radioInsignia),
              ),
              child: Text(
                campo.valor,
                style: AppTheme.textoInsignia.copyWith(
                  color: AppTheme.paleta(context).superficie,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            Text(
              campo.valor,
              style: campo.destacado
                  ? AppTheme.estiloConPaleta(
                      context,
                      AppTheme.textoDetalleProximo,
                    )
                  : AppTheme.textoBoton.copyWith(color: AppTheme.paleta(context).texto),
            ),
        ],
      ),
    );
  }
}
