import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const transparente = Colors.transparent;
  // Valores compartidos, tomados de src/styles.css del mockup.
  static const fondo = Color(0xFFF5F8FB);
  static const superficie = Color(0xFFFFFFFF);
  static const borde = Color(0xFFDCE5EF);
  static const texto = Color(0xFF19314F);
  static const textoSecundario = Color(0xFF607797);
  static const primario = Color(0xFF1764BE);
  static const primarioSuave = Color(0xFFEDF3FB);
  static const informacion = Color(0xFF007B8C);
  static const exito = Color(0xFF198754);
  static const peligro = Color(0xFFDC2626);
  static const fondoControl = Color(0xFFF1F5F9);
  static const fondoCaja = Color(0xFFF8FAFC);
  static const textoAtenuado = Color(0xFF94A3B8);
  static const bordeBotonSecundario = Color(0xFFCBD5E1);
  static const textoBotonSecundario = Color(0xFF334155);
  static const peligroSuave = Color(
    0xFFFCE8E8,
  ); // fondo tenue de alertas de error (mockup .alert-danger)
  static const trackInactivo = Color(0xFFCBD5E1);
  // Campos de solo lectura (no editables): sombreado gris
  static const fondoCampoBloqueado = Color(0xFFE9EEF3);
  static const bordeCampoBloqueado = Color(0xFFD5DEE8);

  static const espacioXs = 4.0;
  static const espacioSm = 8.0;
  static const espacioMd = 16.0;
  static const espacioLg = 24.0;
  static const espacioXl = 32.0;
  static const radio = 10.0;
  static const radioCampo = 8.0;
  static const radioInsignia = 16.0;
  static const radioTarjeta = 16.0;
  static const anchoContenido = 1168.0;
  static const anchoFormulario = 420.0;
  static const anchoFormularioAmplio = 820.0;
  static const anchoTarjetaModal = 580.0;
  static const anchoNavegacionExtendida = 800.0;
  static const anchoMovil = 600.0;
  static const altoListaSeleccion = 240.0;

  // Carrusel de imágenes de las novedades: el alto sigue la proporción de
  // cada foto, con un tope para que una foto vertical no ocupe toda la página.
  static const altoMaximoImagenNovedad = 720.0;

  /// Proporción (ancho / alto) mientras la foto carga, y la de los videos.
  static const proporcionMedioNovedad = 16 / 9;
  static const intervaloCarrusel = Duration(seconds: 10);
  static const duracionTransicionCarrusel = Duration(milliseconds: 400);
  static const fondoFlechaCarrusel = Color(0xE6FFFFFF);
  static const ladoPuntoCarrusel = 8.0;

  /// Debajo de este ancho, las filas de una tarjeta se apilan (AGENTS.md §5).
  static const anchoTarjetaCompacta = 420.0;
  static const ladoBotonAccionNovedad = 36.0;
  static const ladoMiniaturaNovedad = 48.0;
  static const anchoAgendaDosPaneles = 760.0;
  static const altoPanelAgenda = 560.0;
  static const grosorBordeSeleccion = 2.0;
  static const ladoIconoModulo = 52.0;

  // Sombras reutilizables
  static const sombraTarjeta = [
    BoxShadow(color: Color(0x0A000000), blurRadius: 16, offset: Offset(0, 4)),
  ];

  static const sombraPestanaActiva = [
    BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 1)),
  ];

  // Estilos de texto reutilizables
  static const textoErrorFormulario = TextStyle(fontSize: 14, color: peligro);
  static const migaCategoria = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: primario,
    letterSpacing: 0.5,
  );

  static const tituloPagina = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: texto,
    letterSpacing: -0.5,
  );

  static const tituloTarjetaModal = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: texto,
    letterSpacing: -0.5,
  );

  static const subtituloTarjetaModal = TextStyle(
    fontSize: 14,
    color: textoSecundario,
    height: 1.4,
  );

  static const descripcionPagina = TextStyle(
    fontSize: 14,
    color: textoSecundario,
    height: 1.5,
  );

  static const tituloSeccion = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: texto,
  );

  static const tituloModuloDestacado = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: superficie,
  );

  static const descripcionModuloDestacado = TextStyle(
    fontSize: 14,
    color: superficie,
    height: 1.5,
  );

  static const etiquetaCampo = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: texto,
  );

  static const etiquetaOpcional = TextStyle(fontSize: 12, color: textoAtenuado);

  static const textoAyudaCampo = TextStyle(
    fontSize: 12,
    color: textoSecundario,
    height: 1.3,
  );

  /// Valor de un campo de solo lectura (sobre [fondoCampoBloqueado]).
  static const textoCampoBloqueado = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: textoSecundario,
  );

  static const textoErrorCampo = TextStyle(fontSize: 12, color: peligro);
  static const indicadorObligatorio = TextStyle(color: peligro);

  static const tituloCargaMasiva = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: texto,
  );

  static const nombreArchivoCarga = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: textoSecundario,
  );

  static const textoPestanaActiva = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: primario,
  );

  static const textoPestanaInactiva = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: textoSecundario,
  );

  static const textoNavegacion = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: primario,
  );

  static const textoInsignia = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: primario,
  );

  static const textoBoton = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  // Tokens del CU 2.2 «Reservar Orden V2» (mock-up de Paciente).
  /// Ancho mínimo de la tarjeta de médico (mock `grid minmax(272px, 1fr)`).
  static const anchoMinimoTarjetaMedico = 272.0;

  /// Línea «Próximo disponible: …» de la tarjeta de médico (plan §9:
  /// `primario` semi-negrita).
  static const textoDetalleProximo = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: primario,
  );

  /// Meta de la tarjeta de médico (consultorios y horarios del mock-up V2).
  static const textoDetalleMeta = TextStyle(
    fontSize: 13,
    color: textoSecundario,
  );

  static ThemeData get claro {
    final colores = ColorScheme.fromSeed(seedColor: primario).copyWith(
      primary: primario,
      onPrimary: superficie,
      primaryContainer: primarioSuave,
      onPrimaryContainer: texto,
      secondary: informacion,
      surface: superficie,
      onSurface: texto,
      onSurfaceVariant: textoSecundario,
      outline: borde,
      outlineVariant: borde,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: colores);
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radio),
    );
    final formaCampo = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radioCampo),
    );
    final bordeCampo = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radioCampo),
      borderSide: const BorderSide(color: borde),
    );

    return base.copyWith(
      scaffoldBackgroundColor: fondo,
      textTheme: base.textTheme.copyWith(
        headlineLarge: const TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: texto,
          letterSpacing: -0.8,
        ),
        headlineMedium: tituloPagina,
        titleLarge: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: texto,
        ),
        titleMedium: tituloSeccion,
        bodyLarge: const TextStyle(fontSize: 16, color: texto, height: 1.6),
        bodyMedium: const TextStyle(
          fontSize: 14,
          color: textoSecundario,
          height: 1.6,
        ),
        labelLarge: etiquetaCampo,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: superficie,
        foregroundColor: texto,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: superficie,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: forma.copyWith(side: const BorderSide(color: borde)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primario,
          foregroundColor: superficie,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: espacioLg,
            vertical: espacioMd,
          ),
          shape: formaCampo,
          textStyle: textoBoton,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textoSecundario,
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: borde),
          padding: const EdgeInsets.symmetric(
            horizontal: espacioMd,
            vertical: espacioMd,
          ),
          shape: formaCampo,
          textStyle: textoBoton,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: forma,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: superficie,
        hintStyle: const TextStyle(
          color: textoSecundario,
          fontSize: 14,
          fontWeight: FontWeight.normal,
        ),
        border: bordeCampo,
        enabledBorder: bordeCampo,
        focusedBorder: bordeCampo.copyWith(
          borderSide: const BorderSide(color: primario, width: 2),
        ),
        errorBorder: bordeCampo.copyWith(
          borderSide: BorderSide(color: colores.error),
        ),
        focusedErrorBorder: bordeCampo.copyWith(
          borderSide: BorderSide(color: colores.error, width: 2),
        ),
        contentPadding: const EdgeInsets.all(espacioMd),
      ),
      // Menús emergentes (p.ej. el selector de especialidad móvil): misma
      // apariencia plana y bordeada que los campos del design system.
      popupMenuTheme: PopupMenuThemeData(
        color: superficie,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioCampo),
          side: const BorderSide(color: borde),
        ),
      ),
      dividerTheme: const DividerThemeData(color: borde, thickness: 1),
    );
  }

  // ─── Tokens del shell móvil (plan-movil-0, F2) ───────────────────────────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  // Frame: ancho máximo del teléfono, umbral de bordes laterales y grosor.
  static const anchoFrameMovil = 430.0;
  static const anchoUmbralFrameMovil = 480.0;
  static const grosorBordeFrame = 1.0;
  static const anchoTarjetaAuthMovil = 414.0;

  // Objetivos táctiles y alturas fijas: tocar ≥48px, atajo principal 72px
  // y tab bar inferior de 64px.
  static const altoTapMinimo = 48.0;
  static const altoAccionPrincipal = 72.0;
  static const altoTabBar = 64.0;

  // Tiles de ícono: 52px (atajo principal) / 44px (accesos del grid,
  // 0.75rem de gap con el texto) y su variante compacta de tile de fecha.
  static const tamanoTileIcono = 52.0;
  static const tamanoTileIconoChico = 44.0;
  static const anchoTileFecha = 58.0;
  static const radioIcono = 12.0; // --medisync-icon-radius
  static const fondoIcono = Color(0xFFE8F8FA); // --medisync-icon-bg
  static const espacioAcceso = 12.0; // gap tile ↔ texto (0.75rem)
  static const paddingAccesoHorizontal = 14.0; // 0.875rem
  static const paddingAccesoVertical = 12.0; // 0.75rem
  static const paddingCabeceraVertical = 14.0;
  static const separacionEyebrowCabecera = 14.0;
  static const separacionSubtituloCabecera = 4.0;
  static const tamanoLogoMovil = 26.0;
  static const tamanoLogoTarjetaAuth = 80.0;

  // Tamaños de íconos (equivalencias rem del mockup).
  static const iconoTamanoTile = 22.4; // 1.4rem
  static const iconoTamanoTileChico = 20.0; // 1.25rem
  static const iconoTamanoTab = 20.0; // 1.25rem
  static const iconoTamanoLugar = 16.0;

  // Tipografía del shell móvil (equivalencias rem del mockup).
  static const textoMarcaMovil = TextStyle(
    fontSize: 15.2, // 0.95rem
    fontWeight: FontWeight.w700,
    color: primario,
    letterSpacing: -0.15,
  );

  static const textoEyebrowMovil = TextStyle(
    fontSize: 11.2, // 0.7rem
    fontWeight: FontWeight.w600,
    color: textoSecundario,
    letterSpacing: 1.1,
  );

  static const saludoMovil = TextStyle(
    fontSize: 22.0, // 1.375rem
    fontWeight: FontWeight.w700,
    color: texto,
    letterSpacing: -0.4,
  );

  static const tituloPaginaMovil = TextStyle(
    fontSize: 20.0, // 1.25rem
    fontWeight: FontWeight.w700,
    color: texto,
    letterSpacing: -0.4,
  );

  static const subtituloCabeceraMovil = TextStyle(
    fontSize: 14.4, // 0.9rem
    color: textoSecundario,
  );

  static const textoAccionMovil = TextStyle(
    fontSize: 15.2, // 0.95rem
    fontWeight: FontWeight.w600,
    color: texto,
  );

  static const textoAccionPrincipalMovil = TextStyle(
    fontSize: 16.8, // 1.05rem
    fontWeight: FontWeight.w600,
    color: texto,
  );

  static const textoDescripcionAccionMovil = TextStyle(
    fontSize: 12.5, // 0.78rem
    color: textoSecundario,
    height: 1.4,
  );

  static const textoTabMovilActiva = TextStyle(
    fontSize: 11.5, // 0.72rem
    fontWeight: FontWeight.w700,
    color: primario,
  );

  static const textoTabMovilInactiva = TextStyle(
    fontSize: 11.5, // 0.72rem
    fontWeight: FontWeight.w500,
    color: textoSecundario,
  );

  static const textoMesTileFecha = TextStyle(
    fontSize: 10.4, // 0.65rem
    fontWeight: FontWeight.w700,
    color: primario,
    letterSpacing: 0.6,
  );

  static const textoDiaTileFecha = TextStyle(
    fontSize: 21.6, // 1.35rem
    fontWeight: FontWeight.w700,
    color: primario,
    height: 1.1,
  );

  static const textoInsigniaConsulta = TextStyle(
    fontSize: 11.2, // 0.7rem
    fontWeight: FontWeight.w700,
    color: exito,
    letterSpacing: 0.55,
  );

  static const textoEspecialidadConsulta = TextStyle(
    fontSize: 16.0, // 1rem
    fontWeight: FontWeight.w600,
    color: texto,
  );

  static const textoFechaLargaConsulta = TextStyle(
    fontSize: 13.1, // 0.82rem
    color: textoSecundario,
  );

  static const textoLugarConsulta = TextStyle(
    fontSize: 12.5, // 0.78rem
    color: textoSecundario,
  );

  static const textoEtiquetaInformacion = TextStyle(
    fontSize: 13.6, // 0.85rem
    color: textoSecundario,
  );

  static const textoValorInformacion = TextStyle(
    fontSize: 15.2, // 0.95rem
    fontWeight: FontWeight.w600,
    color: texto,
  );

  static const textoAccesoMovil = TextStyle(
    fontSize: 12.5, // 0.78rem (.msmov-desktop-link)
    color: textoSecundario,
  );

  // ─── Tokens del portal móvil (plan-movil-0 §5.4, F1 Inicio) ──────────────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  // Separación entre secciones del contenido (`gap: 1.25rem` de .msmov-content).
  static const espacioEntreSeccionesMovil = 20.0;

  // Título de sección del portal (`.section-title`, 1.125rem semi-negrita).
  static const tituloSeccionMovil = TextStyle(
    fontSize: 18.0,
    fontWeight: FontWeight.w600,
    color: texto,
    height: 1.4,
  );

  // Novedades compactas del portal (.inicio-novedad).
  static const textoFechaNovedadMovil = TextStyle(
    fontSize: 12.0, // 0.75rem
    color: textoSecundario,
  );

  static const textoTituloNovedadMovil = TextStyle(
    fontSize: 14.72, // 0.92rem
    fontWeight: FontWeight.w600,
    color: texto,
    height: 1.35,
  );

  // Enlace del portal (.link-register + .text-sm, 0.9rem seminegrita azul).
  static const textoEnlacePrimarioMovil = TextStyle(
    fontSize: 14.4,
    fontWeight: FontWeight.w600,
    color: primario,
  );

  // Estado vacío de consultas (.inicio-vacio, 0.9rem centrado).
  static const textoEstadoVacioMovil = TextStyle(
    fontSize: 14.4, // 0.9rem
    color: textoSecundario,
  );

  // ─── Tokens de la confirmación de reserva (plan-movil-2, M4) ────────────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.
  // (Renombrado a `exitoSuaveConfirmacion` en el merge con registro-sesión:
  // el token `exitoSuave` quedó para el cartel de éxito del registro.)

  // Fondo tenue del check verde y del badge «Confirmada»
  // (--medisync-success-bg del mockup, .icon-success-circle).
  static const exitoSuaveConfirmacion = Color(0xFFEDF8F0);

  // Título «¡Reserva Confirmada!» (.confirmacion-titulo, 1.375rem w700).
  static const tituloConfirmacionMovil = TextStyle(
    fontSize: 22.0, // 1.375rem
    fontWeight: FontWeight.w700,
    color: texto,
    letterSpacing: -0.44, // -0.02em del mockup
  );

  // ─── Tokens del wizard «Reservar Orden» (plan-movil-2, review fixes) ────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  /// Línea «Próximo disponible: …» de la tarjeta de médico
  /// (.medico-next del mockup, 0.83rem w500; color = primario).
  static const textoProximoDisponible = TextStyle(
    fontSize: 13.3, // 0.83rem
    fontWeight: FontWeight.w500,
    color: primario,
  );

  /// Texto de los chips de hora (.btn-hora del mockup, 0.875rem w500).
  /// El COLOR lo aplica el componente según estado con `copyWith`
  /// (activo → superficie, inactivo → texto).
  static const textoChipHora = TextStyle(
    fontSize: 14, // 0.875rem
    fontWeight: FontWeight.w500,
  );

  // ─── Registro móvil (plan-movil-1, M2) ───────────────────────────────────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  // Fondo tenue del cartel de éxito de la auth card (bootstrap
  // `.alert-success` del mockup, F1 Registrarse).
  static const exitoSuave = Color(0xFFD1E7DD);

  // ─── Tokens de Historia Clínica móvil (plan-movil-3, F1) ──────────────────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  // Alerta info de "nueva consulta registrada" (alert-info de Bootstrap).
  static const fondoAlertInformacion = Color(0xFFCFF4FC);
  static const bordeAlertInformacion = Color(0xFFB6EFFB);
  static const textoAlertInformacion = Color(0xFF055C65);

  static const textoTitularAlertInformacion = TextStyle(
    fontSize: 15.2, // 0.95rem
    fontWeight: FontWeight.w700,
    color: textoAlertInformacion,
  );

  static const textoMensajeAlertInformacion = TextStyle(
    fontSize: 14.4, // 0.9rem (.text-sm del mockup; hereda el color del alert)
    color: textoAlertInformacion,
    height: 1.4,
  );

  // Badge verde "Realizada" (bg-success-subtle del mockup); el texto del
  // badge usa el token textoInsigniaConsulta (exito) del plan móvil 0.
  static const fondoInsigniaExito = Color(0xFFD1E7DD);

  // Badge contador "N consultas" (bg-primary-subtle + text-primary).
  static const textoInsigniaContador = TextStyle(
    fontSize: 13.6, // 0.85rem
    fontWeight: FontWeight.w600,
    color: primario,
  );

  // Título del listado (h6 fw-bold del mockup, 1rem) y su hint (.hint-text).
  static const tituloSeccionConsultasMovil = TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.w700,
    color: texto,
  );

  static const textoHintMovil = TextStyle(
    fontSize: 13.1, // 0.82rem
    color: textoSecundario,
  );

  // Estado vacío del historial: fuerte semibold + ícono grande (fs-3).
  static const textoEstadoVacioFuerte = TextStyle(
    fontSize: 16.0, // 1rem
    fontWeight: FontWeight.w600,
    color: texto,
  );

  static const tamanoIconoEstadoVacio = 28.0;

  // Colapsable "Ver detalles clínicos" (.consulta-switch, 0.85rem w600) con
  // chevron de 0.2s (sin sombras, criterio del mockup).
  static const textoSwitchDetalles = TextStyle(
    fontSize: 13.6,
    fontWeight: FontWeight.w600,
    color: primario,
  );

  static const duracionChevronDetalle = Duration(milliseconds: 200);

  // Ítems del detalle (.consulta-detalle-*): etiqueta primaria uppercase y
  // texto multilínea (equivalente de white-space: pre-line).
  static const textoDetalleClinicoEtiqueta = TextStyle(
    fontSize: 11.5, // 0.72rem
    fontWeight: FontWeight.w700,
    color: primario,
    letterSpacing: 0.6, // 0.05em
  );

  static const textoDetalleClinicoValor = TextStyle(
    fontSize: 14.1, // 0.88rem
    color: texto,
    height: 1.55,
  );

  static const iconoTamanoDetalleClinico = 14.0;

  // Espaciados del listado: gap .consultas-lista (0.875rem) y gap de datos
  // .consulta-datos (0.625rem).
  static const espacioListaConsultas = 14.0;
  static const espacioEntreDatos = 10.0;

  // Banner de error del estado error() de la máquina de estados.
  static const textoBannerPeligroMovil = TextStyle(
    fontSize: 14.0,
    color: peligro,
    height: 1.4,
  );

  // ─── Tokens del historial de reservas WEB (RF-10, plan web M2) ───────────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  /// Ancho máximo de la tarjeta blanca del historial web (mockup de
  /// Historia Clínica: `max-width: 760px` sobre la sección central).
  static const anchoTarjetaReservas = 760.0;

  /// Gap del grid de detalles de la tarjeta de reserva (mockup
  /// `.consulta-detalles-grid`: `gap: 0.75rem`).
  static const espacioDetallesReserva = 12.0;

  /// Padding de cada item del grid de detalles (mockup
  /// `.consulta-detalle-item`: caja con fondo tenue y su propio ritmo).
  static const radioItemDetalleReserva = 8.0;

  /// Texto del badge de estado de una reserva («Confirmada»/«Cancelada»/
  /// «Emitida»). El COLOR lo aplica la tarjeta según estado con `copyWith`
  /// (mismo patrón de `textoChipHora`), siempre con tokens de la casa.
  static const textoEtiquetaEstado = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );

  /// Copys PILL del selector de pestañas del historial web
  /// (la etiqueta del enum vive con la vista; acá solo el ritmo visual:
  /// las pills reusan `textoPestanaActiva/Inactiva` + `fondoControl`).
  static const paddingPillReserva = EdgeInsets.symmetric(
    horizontal: espacioMd,
    vertical: espacioSm + 2,
  );

  /// Título del badge contador del heading («N reservas»/«N consultas» del
  /// mockup, `bg-primary-subtle` sobre tint del primario).
  static const paddingInsigniaContador = EdgeInsets.symmetric(
    horizontal: espacioMd,
    vertical: espacioSm,
  );

  // ─── Tokens del botón «Cancelar» gris-presentacional (RF-09, plan §4.2) ─
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  /// Texto del botón «Cancelar» cuando la reserva NO es cancelable
  /// (look deshabilitado PRESENTACIONAL: el gris NO traga el tap).
  static const textoDeshabilitado = Color(0xFF94A3B8);

  /// Borde del botón «Cancelar» en su look deshabilitado (RF-09); mismo
  /// gris institucional del borde del botón secundario.
  static const bordeDeshabilitado = Color(0xFFCBD5E1);

  // ─── Tokens de la acción flotante «Crear nueva reserva» (plan móvil 10,
  // ─── ETA 3) ──────────────────────────────────────────────────────────────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.
  // Los COLORES del FAB son los tokens existentes de la casa:
  // `primario` (fondo) y `superficie` (icono + label).

  /// Elevación del FAB extendido (menor que la default de Material 3 para
  /// no pelear con la sombra institucional `sombraTarjeta` del frame).
  static const elevacionAccionFlotante = 4.0;

  /// Radio de curvatura del FAB extendido: el mismo language visual de las
  /// tarjetas del frame móvil (`radioTarjeta`).
  static const radioAccionFlotante = 16.0;

  /// Padding horizontal/vertical del FAB extendido (ritmo del mockup:
  /// cómodo sin invadir el contenido de la pestaña en 320px).
  static const paddingAccionFlotante = EdgeInsets.symmetric(
    horizontal: espacioLg,
    vertical: espacioMd,
  );

  /// Label del FAB extendido («Crear nueva reserva»): 0.9rem w600 sobre el
  /// primario — el color lo toma de `foregroundColor` (token `superficie`),
  /// acá solo peso/tamaño como el resto de la tipografía del shell.
  static const textoAccionFlotante = TextStyle(
    fontSize: 14.4, // 0.9rem
    fontWeight: FontWeight.w600,
  );

  // ─── Tokens de la foto de perfil (Mi perfil, todos los roles) ─────────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  /// Radio del avatar grande de «Mi perfil» (diámetro 96px).
  static const radioAvatarPerfil = 48.0;

  /// Grosor del anillo blanco que separa el avatar del fondo de la tarjeta.
  static const grosorAnilloAvatar = 3.0;

  /// Lado del botón circular con la cámara, sobre el borde del avatar.
  static const ladoBotonCamaraAvatar = 36.0;
  static const iconoTamanoCamaraAvatar = 18.0;

  /// Velo sobre la foto mientras se sube o elimina (texto principal al 50%).
  static const veloAvatarOcupado = Color(0x8019314F);

  /// Iniciales del avatar cuando no hay foto.
  static const textoInicialesAvatar = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    color: primario,
  );

  /// Confirmación breve bajo los botones de la foto («Se actualizó»).
  static const textoExitoCampo = TextStyle(fontSize: 12, color: exito);

  /// Radio del avatar del usuario en las barras de navegación (36px).
  static const radioAvatarBarra = 18.0;

  /// Ancho máximo del nombre del usuario en las barras (se recorta con
  /// «…»); mismos valores que ya usaba la barra del administrador.
  static const anchoMaximoNombreBarra = 180.0;
  static const anchoMaximoNombreBarraAngosta = 82.0;

  /// Radio del avatar en las filas de los listados (40px) y en las filas
  /// compactas (chips, selectores; 28px).
  static const radioAvatarLista = 20.0;

  /// Ancho mínimo de una lista para mostrar la foto junto al nombre; por
  /// debajo (teléfonos de 320px) se prioriza el nombre completo.
  static const anchoMinimoConFotoLista = 300.0;
  static const radioAvatarListaChico = 14.0;

  /// Iniciales del avatar de las barras (el tamaño se ajusta al radio).
  static const textoInicialesBarra = TextStyle(
    fontWeight: FontWeight.w700,
    color: primario,
  );
}
