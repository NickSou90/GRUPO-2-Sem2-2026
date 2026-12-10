import 'package:flutter/material.dart';

@immutable
class PaletaInicio extends ThemeExtension<PaletaInicio> {
  const PaletaInicio({
    required this.fondo,
    required this.superficie,
    required this.superficieElevada,
    required this.borde,
    required this.texto,
    required this.textoSecundario,
    required this.primario,
    required this.primarioSuave,
    required this.fondoControl,
    required this.fondoCaja,
    required this.textoAtenuado,
    required this.acentoPublico,
    required this.acentoPublicoOscuro,
    required this.acentoPublicoBrillante,
    required this.acentoPublicoSuave,
    required this.fondoHero,
    required this.puntoFondo,
    required this.fondoVidrio,
    required this.bordeVidrio,
  });

  static const clara = PaletaInicio(
    fondo: Color(0xFFF5F8FB),
    superficie: Color(0xFFFFFFFF),
    superficieElevada: Color(0xFFFFFFFF),
    borde: Color(0xFFDCE5EF),
    texto: Color(0xFF19314F),
    textoSecundario: Color(0xFF607797),
    primario: Color(0xFF1764BE),
    primarioSuave: Color(0xFFEDF3FB),
    fondoControl: Color(0xFFF1F5F9),
    fondoCaja: Color(0xFFF8FAFC),
    textoAtenuado: Color(0xFF94A3B8),
    acentoPublico: Color(0xFF2FA39A),
    acentoPublicoOscuro: Color(0xFF1B7F78),
    acentoPublicoBrillante: Color(0xFF0B9488),
    acentoPublicoSuave: Color(0xFFE3F4F4),
    fondoHero: Color(0xFF1E3A5F),
    puntoFondo: Color(0xFFD5DFEA),
    fondoVidrio: Color(0xD9FFFFFF),
    bordeVidrio: Color(0xCCFFFFFF),
  );

  static const oscura = PaletaInicio(
    fondo: Color(0xFF0D1522),
    superficie: Color(0xFF141F30),
    superficieElevada: Color(0xFF1A293D),
    borde: Color(0xFF2D3C50),
    texto: Color(0xFFEAF1F8),
    textoSecundario: Color(0xFFB1BED0),
    primario: Color(0xFF8AB4F8),
    primarioSuave: Color(0xFF20334D),
    fondoControl: Color(0xFF1B2A3C),
    fondoCaja: Color(0xFF111D2D),
    textoAtenuado: Color(0xFF8EA0B5),
    acentoPublico: Color(0xFF56C8BF),
    acentoPublicoOscuro: Color(0xFF73D9CF),
    acentoPublicoBrillante: Color(0xFF73D9CF),
    acentoPublicoSuave: Color(0xFF1C3A3C),
    fondoHero: Color(0xFF101B2B),
    puntoFondo: Color(0xFF29394D),
    fondoVidrio: Color(0xE61A293D),
    bordeVidrio: Color(0x805B7189),
  );

  final Color fondo;
  final Color superficie;
  final Color superficieElevada;
  final Color borde;
  final Color texto;
  final Color textoSecundario;
  final Color primario;
  final Color primarioSuave;
  final Color fondoControl;
  final Color fondoCaja;
  final Color textoAtenuado;
  final Color acentoPublico;
  final Color acentoPublicoOscuro;
  final Color acentoPublicoBrillante;
  final Color acentoPublicoSuave;
  final Color fondoHero;
  final Color puntoFondo;
  final Color fondoVidrio;
  final Color bordeVidrio;

  @override
  PaletaInicio copyWith({
    Color? fondo,
    Color? superficie,
    Color? superficieElevada,
    Color? borde,
    Color? texto,
    Color? textoSecundario,
    Color? primario,
    Color? primarioSuave,
    Color? fondoControl,
    Color? fondoCaja,
    Color? textoAtenuado,
    Color? acentoPublico,
    Color? acentoPublicoOscuro,
    Color? acentoPublicoBrillante,
    Color? acentoPublicoSuave,
    Color? fondoHero,
    Color? puntoFondo,
    Color? fondoVidrio,
    Color? bordeVidrio,
  }) => PaletaInicio(
    fondo: fondo ?? this.fondo,
    superficie: superficie ?? this.superficie,
    superficieElevada: superficieElevada ?? this.superficieElevada,
    borde: borde ?? this.borde,
    texto: texto ?? this.texto,
    textoSecundario: textoSecundario ?? this.textoSecundario,
    primario: primario ?? this.primario,
    primarioSuave: primarioSuave ?? this.primarioSuave,
    fondoControl: fondoControl ?? this.fondoControl,
    fondoCaja: fondoCaja ?? this.fondoCaja,
    textoAtenuado: textoAtenuado ?? this.textoAtenuado,
    acentoPublico: acentoPublico ?? this.acentoPublico,
    acentoPublicoOscuro: acentoPublicoOscuro ?? this.acentoPublicoOscuro,
    acentoPublicoBrillante:
        acentoPublicoBrillante ?? this.acentoPublicoBrillante,
    acentoPublicoSuave: acentoPublicoSuave ?? this.acentoPublicoSuave,
    fondoHero: fondoHero ?? this.fondoHero,
    puntoFondo: puntoFondo ?? this.puntoFondo,
    fondoVidrio: fondoVidrio ?? this.fondoVidrio,
    bordeVidrio: bordeVidrio ?? this.bordeVidrio,
  );

  @override
  PaletaInicio lerp(covariant PaletaInicio? other, double t) {
    if (other == null) return this;
    return PaletaInicio(
      fondo: Color.lerp(fondo, other.fondo, t)!,
      superficie: Color.lerp(superficie, other.superficie, t)!,
      superficieElevada:
          Color.lerp(superficieElevada, other.superficieElevada, t)!,
      borde: Color.lerp(borde, other.borde, t)!,
      texto: Color.lerp(texto, other.texto, t)!,
      textoSecundario: Color.lerp(textoSecundario, other.textoSecundario, t)!,
      primario: Color.lerp(primario, other.primario, t)!,
      primarioSuave: Color.lerp(primarioSuave, other.primarioSuave, t)!,
      fondoControl: Color.lerp(fondoControl, other.fondoControl, t)!,
      fondoCaja: Color.lerp(fondoCaja, other.fondoCaja, t)!,
      textoAtenuado: Color.lerp(textoAtenuado, other.textoAtenuado, t)!,
      acentoPublico: Color.lerp(acentoPublico, other.acentoPublico, t)!,
      acentoPublicoOscuro:
          Color.lerp(acentoPublicoOscuro, other.acentoPublicoOscuro, t)!,
      acentoPublicoBrillante:
          Color.lerp(acentoPublicoBrillante, other.acentoPublicoBrillante, t)!,
      acentoPublicoSuave:
          Color.lerp(acentoPublicoSuave, other.acentoPublicoSuave, t)!,
      fondoHero: Color.lerp(fondoHero, other.fondoHero, t)!,
      puntoFondo: Color.lerp(puntoFondo, other.puntoFondo, t)!,
      fondoVidrio: Color.lerp(fondoVidrio, other.fondoVidrio, t)!,
      bordeVidrio: Color.lerp(bordeVidrio, other.bordeVidrio, t)!,
    );
  }
}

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

  /// Ancho de la navegación lateral del área de la cuenta (Mi perfil,
  /// Preferencias, Seguridad).
  static const anchoMenuCuenta = 248.0;

  /// Opciones de esa navegación: alto, recuadro del ícono y grosor de la
  /// marca de la opción actual.
  static const altoOpcionMenuCuenta = 48.0;
  static const ladoIconoMenuCuenta = 32.0;
  static const anchoMarcaMenuCuenta = 3.0;

  /// Desde este ancho la navegación de la cuenta va a la izquierda; por
  /// debajo (y en móvil) pasa arriba, en una fila desplazable.
  static const anchoUmbralMenuCuentaLateral = 840.0;
  static const anchoFormulario = 420.0;

  /// Ancho máximo del formulario de cambio de contraseña en «Seguridad».
  static const anchoFormularioPassword = 520.0;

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

  /// Debajo de este ancho, las filas de una tarjeta se apilan.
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
    letterSpacing: -0.5,
  );

  static const tituloTarjetaModal = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );

  static const subtituloTarjetaModal = TextStyle(
    fontSize: 14,
    height: 1.4,
  );

  static const descripcionPagina = TextStyle(
    fontSize: 14,
    height: 1.5,
  );

  static const tituloSeccion = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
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
  );

  static const etiquetaOpcional = TextStyle(fontSize: 12);

  static const textoAyudaCampo = TextStyle(
    fontSize: 12,
    height: 1.3,
  );

  /// Valor de un campo de solo lectura (sobre [fondoCampoBloqueado]).
  static const textoCampoBloqueado = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  static const textoErrorCampo = TextStyle(fontSize: 12, color: peligro);
  static const indicadorObligatorio = TextStyle(color: peligro);

  static const tituloCargaMasiva = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  static const nombreArchivoCarga = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
  );

  static const textoPestanaActiva = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: primario,
  );

  static const textoPestanaInactiva = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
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
  );

  // Calendario de disponibilidad de «Reservar Orden» (paciente web).
  /// Alto de cada celda de día del calendario.
  static const altoCeldaCalendario = 40.0;

  /// Fondo del día CON disponibilidad (verde tenue) y su texto.
  static const fondoDiaDisponible = Color(0xFFD1E7DD);
  static const textoDiaDisponible = exito;

  /// Día elegido: verde sólido con texto claro.
  static const fondoDiaElegido = exito;

  /// Día SIN disponibilidad (gris, no seleccionable).
  static const fondoDiaSinDisponibilidad = fondoControl;
  static const textoDiaSinDisponibilidad = textoAtenuado;

  /// Día de atención con TODOS los turnos ya reservados (rojo, no
  /// seleccionable).
  static const fondoDiaCompleto = peligroSuave;
  static const textoDiaCompleto = peligro;

  /// Número de día del calendario (el color lo define el estado del día).
  static const textoDiaCalendario = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  /// Iniciales de los días de la semana sobre la grilla.
  static const textoSemanaCalendario = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );

  static ThemeData get claro {
    final colores = ColorScheme.fromSeed(seedColor: primario).copyWith(
      primary: primario,
      onPrimary: superficie,
      primaryContainer: primarioSuave,
      onPrimaryContainer: texto,
      secondary: informacion,
      onSecondary: superficie,
      secondaryContainer: fondoAlertInformacion,
      onSecondaryContainer: textoAlertInformacion,
      tertiary: exito,
      onTertiary: superficie,
      tertiaryContainer: exitoSuave,
      onTertiaryContainer: texto,
      error: peligro,
      onError: superficie,
      errorContainer: peligroSuave,
      onErrorContainer: Color(0xFF7F1D1D),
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
        // `titleMedium` CON color explícito (simetría con el tema oscuro,
        // que define `paleta.texto`): el DropdownButton renderiza el valor
        // seleccionado y los ítems del menú con DefaultTextStyle(titleMedium)
        // — un TextStyle sin color pinta BLANCO (fallback del TextSpan) y
        // en claro quedaba invisible sobre el campo (fix texto selectores
        // móvil: filtros de listados, selección de idioma, perfil…).
        titleMedium: tituloSeccion.copyWith(color: texto),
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
      extensions: const <ThemeExtension<dynamic>>[PaletaInicio.clara],
    );
  }

  static PaletaInicio paleta(BuildContext context) =>
      Theme.of(context).extension<PaletaInicio>() ?? PaletaInicio.clara;

  /// Remapea los colores fijos de los estilos existentes en modo oscuro.
  static Color colorConPaleta(BuildContext context, Color color) {
    if (Theme.of(context).brightness != Brightness.dark) return color;
    final colores = paleta(context);
    if (color == texto) return colores.texto;
    if (color == textoSecundario) return colores.textoSecundario;
    if (color == textoBotonSecundario) return colores.texto;
    if (color == primario) return colores.primario;
    if (color == textoAtenuado) return colores.textoAtenuado;
    if (color == peligro) return Theme.of(context).colorScheme.error;
    if (color == exito) return Theme.of(context).colorScheme.tertiary;
    if (color == informacion) return colores.acentoPublicoBrillante;
    if (color == publicoTealOscuro) return colores.acentoPublicoBrillante;
    if (color == verdeAzuladoModuloAdmin) {
      return colores.acentoPublicoBrillante;
    }
    return color;
  }

  static TextStyle estiloConPaleta(BuildContext context, TextStyle estilo) {
    final color = estilo.color;
    if (color == null) return estilo;
    final colorAdaptado = colorConPaleta(context, color);
    return colorAdaptado == color ? estilo : estilo.copyWith(color: colorAdaptado);
  }

  static ThemeData temaInicio({required bool oscuro, bool publico = false}) {
    if (!oscuro) return publico ? AppTheme.publico : AppTheme.claro;

    final paleta = PaletaInicio.oscura;
    final base = _temaOscuro;
    if (!publico) return base;

    final esquema = base.colorScheme.copyWith(
      primary: paleta.acentoPublicoOscuro,
      onPrimary: paleta.fondo,
      primaryContainer: paleta.acentoPublicoSuave,
      onPrimaryContainer: paleta.texto,
      secondary: paleta.acentoPublico,
    );
    return base.copyWith(
      colorScheme: esquema,
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioCampo),
          borderSide: BorderSide(color: paleta.acentoPublicoOscuro, width: 2),
        ),
        floatingLabelStyle: TextStyle(
          color: paleta.acentoPublicoBrillante,
          fontWeight: FontWeight.w600,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: paleta.acentoPublicoOscuro,
          foregroundColor: paleta.fondo,
        ).merge(base.filledButtonTheme.style),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: paleta.acentoPublicoOscuro,
        ).merge(base.textButtonTheme.style),
      ),
    );
  }

  static ThemeData get _temaOscuro {
    final paleta = PaletaInicio.oscura;
    final colores = ColorScheme.fromSeed(
      seedColor: paleta.primario,
      brightness: Brightness.dark,
    ).copyWith(
      primary: paleta.primario,
      onPrimary: Color(0xFF0D1522),
      primaryContainer: paleta.primarioSuave,
      onPrimaryContainer: paleta.texto,
      secondary: paleta.acentoPublico,
      onSecondary: paleta.fondo,
      secondaryContainer: paleta.acentoPublicoSuave,
      onSecondaryContainer: paleta.texto,
      tertiary: const Color(0xFF6DDAA0),
      onTertiary: const Color(0xFF00391D),
      tertiaryContainer: const Color(0xFF1F4434),
      onTertiaryContainer: const Color(0xFFA6F3C1),
      error: const Color(0xFFFFB4AB),
      onError: const Color(0xFF690005),
      errorContainer: const Color(0xFF93000A),
      onErrorContainer: const Color(0xFFFFDAD6),
      surface: paleta.superficie,
      onSurface: paleta.texto,
      onSurfaceVariant: paleta.textoSecundario,
      outline: paleta.borde,
      outlineVariant: paleta.borde,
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
      borderSide: BorderSide(color: paleta.borde),
    );
    return base.copyWith(
      scaffoldBackgroundColor: paleta.fondo,
      textTheme: base.textTheme.copyWith(
        headlineLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: paleta.texto,
          letterSpacing: -0.8,
        ),
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: paleta.texto,
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: paleta.texto,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: paleta.texto,
        ),
        bodyLarge: TextStyle(fontSize: 16, color: paleta.texto, height: 1.6),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: paleta.textoSecundario,
          height: 1.6,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: paleta.texto,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: paleta.superficie,
        foregroundColor: paleta.texto,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: paleta.superficie,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: forma.copyWith(side: BorderSide(color: paleta.borde)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: paleta.superficieElevada,
        hintStyle: TextStyle(color: paleta.textoSecundario, fontSize: 14),
        border: bordeCampo,
        enabledBorder: bordeCampo,
        focusedBorder: bordeCampo.copyWith(
          borderSide: BorderSide(color: paleta.primario, width: 2),
        ),
        contentPadding: const EdgeInsets.all(espacioMd),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: paleta.primario,
          foregroundColor: const Color(0xFF0D1522),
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
          foregroundColor: paleta.textoSecundario,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: paleta.borde),
          padding: const EdgeInsets.symmetric(
            horizontal: espacioMd,
            vertical: espacioMd,
          ),
          shape: formaCampo,
          textStyle: textoBoton,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48), shape: forma),
      ),
      dialogTheme: DialogThemeData(backgroundColor: paleta.superficie),
      popupMenuTheme: PopupMenuThemeData(
        color: paleta.superficie,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioCampo),
          side: BorderSide(color: paleta.borde),
        ),
      ),
      dividerTheme: DividerThemeData(color: paleta.borde, thickness: 1),
      extensions: const <ThemeExtension<dynamic>>[PaletaInicio.oscura],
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

  // ─── Tokens de la pantalla pública (rama mejoraInterfaz) ────────────────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  /// Paleta de la parte pública (inicio, novedades y contacto), tomada del
  /// mockup: teal para acentos y enlaces y azul marino para el bloque del
  /// hero y la píldora «Contacto». El resto de la app sigue con [primario].
  static const publicoTeal = Color(0xFF2FA39A);

  /// Teal para textos y enlaces (más oscuro, legible sobre blanco).
  static const publicoTealOscuro = Color(0xFF1B7F78);
  static const publicoTealSuave = Color(0xFFE4F5F3);

  /// Teal saturado para los enlaces de la tarjeta de login de vidrio: se
  /// destaca sobre el fondo translúcido.
  static const publicoTealVivo = Color(0xFF0B9488);
  static const publicoAzulMarino = Color(0xFF1E3A5F);

  /// Extremo azul del fundido del botón «Ingresar».
  static const publicoAzulDegradado = Color(0xFF2A6FA8);
  static const degradadoBotonPublico = LinearGradient(
    colors: [publicoTeal, publicoAzulDegradado],
  );

  /// Tarjeta de login «de vidrio»: blanco translúcido sobre el hero, con el
  /// fondo desenfocado detrás y un fundido de más opaco (arriba a la
  /// izquierda) a más transparente (abajo a la derecha), como en el mockup.
  static const degradadoTarjetaVidrio = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xD9FFFFFF), Color(0x80FFFFFF)],
  );
  static const bordeTarjetaVidrio = Color(0xCCFFFFFF);
  static const desenfoqueTarjetaVidrio = 18.0;

  /// Campos de la tarjeta de login de vidrio: etiquetas, textos de ayuda e
  /// íconos en el texto oscuro (en vez del secundario) y la etiqueta en
  /// teal vivo al escribir, para que se lean bien sobre el fondo translúcido.
  static ThemeData camposVidrio(ThemeData base) {
    final paleta = base.extension<PaletaInicio>() ?? PaletaInicio.clara;
    return base.copyWith(
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        labelStyle: TextStyle(color: paleta.texto, fontSize: 15),
        hintStyle: TextStyle(color: paleta.texto, fontSize: 14),
        floatingLabelStyle: TextStyle(
          color: paleta.acentoPublicoBrillante,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: paleta.texto,
        suffixIconColor: paleta.texto,
      ),
    );
  }

  /// Pie «¿Todavía no tiene cuenta? Registrate» del login. La altura de
  /// línea es fija para que la frase y el enlace queden parejos.
  static const textoPieRegistro = TextStyle(
    fontSize: 14,
    color: textoSecundario,
    height: 1.4,
  );

  /// Tema de la parte pública: el de la app con los acentos en teal (foco
  /// de los campos, botones, enlaces e indicadores de carga).
  static ThemeData get publico {
    final base = claro;
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: publicoTealOscuro,
        primaryContainer: publicoTealSuave,
        secondary: publicoTeal,
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioCampo),
          borderSide: const BorderSide(color: publicoTealOscuro, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(backgroundColor: publicoTealOscuro)
            .merge(base.filledButtonTheme.style),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: publicoTealOscuro)
            .merge(base.textButtonTheme.style),
      ),
    );
  }

  /// Ancho de diseño de la pantalla pública: en pantallas más anchas se
  /// amplía entera (hasta [escalaMaximaPublica]) para conservar las
  /// proporciones del mockup en cualquier resolución. Es 1180 / 0,6: todo se
  /// ve un 40% más chico que ampliando desde 1180 (a pedido del equipo).
  static const anchoDisenoPublico = 1180.0 / 0.6;
  static const escalaMaximaPublica = 3.0;

  /// Contenido de la pantalla pública (barra, hero y novedades comparten los
  /// mismos bordes): ocupa [proporcionContenidoPublico] de la ventana, sin
  /// bajar de [anchoMinimoContenidoPublico] (salvo que la ventana sea más
  /// angosta) ni pasar de [anchoMaximoContenidoPublico].
  static const proporcionContenidoPublico = 0.82;
  static const anchoMinimoContenidoPublico = 1000.0;
  static const anchoMaximoContenidoPublico = 1600.0;

  /// Ancho del contenido de la pantalla pública para una ventana de [ancho].
  static double anchoContenidoPublico(double ancho) {
    final proporcional = ancho * proporcionContenidoPublico;
    final deseado = proporcional < anchoMinimoContenidoPublico
        ? anchoMinimoContenidoPublico
        : proporcional;
    final limitado = deseado > anchoMaximoContenidoPublico
        ? anchoMaximoContenidoPublico
        : deseado;
    return limitado > ancho ? ancho : limitado;
  }

  /// Desde este ancho el hero muestra texto y login en dos columnas.
  static const anchoHeroDosColumnas = 1000.0;

  /// Ancho de la tarjeta de login embebida en el hero (dos columnas).
  static const anchoTarjetaLoginHero = 420.0;

  /// Ancho máximo del bloque de texto del hero (el título queda en dos
  /// líneas, como en el mockup) y separación mínima con la tarjeta de login
  /// (deja aire entre el texto y el bloque azul).
  static const anchoMaximoPresentacionHero = 640.0;
  static const separacionMinimaHeroLogin = 120.0;

  /// Bloque decorativo del hero (detrás de la tarjeta de login): color,
  /// dónde empieza (proporción del ancho de la ventana), cuánto asoma como
  /// mínimo a la izquierda de la tarjeta y radio de su esquina inferior
  /// izquierda.
  static const fondoDecorativoHero = publicoAzulMarino;
  static const inicioDecorativoHero = 0.6;
  static const asomaDecorativoHero = 72.0;
  static const radioDecorativoHero = 240.0;

  /// Radio de las píldoras (chips descriptivos y botón de la barra pública).
  static const radioPildora = 999.0;

  /// Barra pública: logo a la izquierda y enlaces + píldora «Contacto»
  /// agrupados a la derecha, dentro de [anchoContenido] (proporciones del
  /// mockup: misma letra en enlaces y píldora y separaciones parejas).
  static const altoBarraPublica = 72.0;
  static const anchoLogoBarraPublica = 96.0;

  /// Padding horizontal de cada enlace: entre dos textos queda el doble.
  static const paddingEnlaceBarraPublica = 12.0;
  static const paddingPildoraBarraPublica = 20.0;
  static const altoPildoraBarraPublica = 40.0;

  static const textoNavegacionPublica = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: texto,
  );

  static const textoNavegacionPublicaActiva = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: primario,
  );

  static const textoPildoraBarraPublica = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  /// Sombra de la tarjeta de login flotante sobre el hero.
  static const sombraTarjetaElevada = [
    BoxShadow(color: Color(0x24000000), blurRadius: 32, offset: Offset(0, 12)),
  ];

  static const tituloHero = TextStyle(
    fontSize: 46,
    fontWeight: FontWeight.w800,
    color: texto,
    height: 1.15,
    letterSpacing: -1,
  );

  static const tituloHeroCompacto = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: texto,
    height: 1.2,
    letterSpacing: -0.6,
  );

  /// Chips descriptivos del hero (no interactivos).
  static const textoChipHero = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: texto,
  );
  static const iconoTamanoChipHero = 16.0;

  /// Antetítulo de una sección de la pantalla pública.
  static const antetituloSeccion = TextStyle(
    fontSize: 14,
    color: textoSecundario,
  );

  /// Grilla de novedades: anchos desde los que pasa a 2 y 3 columnas.
  static const anchoGrillaDosColumnas = 520.0;
  static const anchoGrillaTresColumnas = 760.0;
  static const anchoGrillaCuatroColumnas = 1100.0;

  static const textoFechaNovedad = TextStyle(
    fontSize: 12,
    color: textoSecundario,
  );

  static const tituloTarjetaNovedad = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: texto,
    height: 1.3,
  );

  static const duracionDesplazamientoSeccion = Duration(milliseconds: 400);

  // ─── Tokens de la pantalla pública «Contacto» (rama mejoraInterfaz) ─────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  /// Desde este ancho los datos de contacto se muestran en tres columnas;
  /// por debajo se apilan.
  static const anchoInfoContactoTresColumnas = 640.0;

  /// Ancho máximo del formulario de contacto (centrado bajo los datos).
  static const anchoFormularioContacto = 720.0;

  /// Líneas visibles del campo «Comentario o mensaje».
  static const lineasMensajeContacto = 5;

  static const iconoTamanoInfoContacto = 32.0;

  /// Rótulo de cada dato de contacto («DIRECCIÓN», «TELÉFONOS», «MAIL»).
  static const rotuloInfoContacto = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: texto,
    letterSpacing: 0.4,
  );

  static const valorInfoContacto = TextStyle(
    fontSize: 14,
    color: textoSecundario,
    height: 1.4,
  );

  static const tituloContacto = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    color: texto,
    height: 1.2,
    letterSpacing: -0.6,
  );

  static const tituloContactoCompacto = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: texto,
    height: 1.2,
    letterSpacing: -0.4,
  );

  // ─── Tokens del panel del administrador (rama mejoraInterfaz) ───────────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  /// Barra del administrador: rótulo superior centrado + fila con logo,
  /// navegación y cuenta.
  /// Ampliación de los paneles del administrador y del funcionario: era
  /// 1,25 y se alejó al 90% (a pedido del equipo). En pantallas angostas no
  /// se amplía, para no achicar el espacio útil por debajo de [anchoMovil].
  static const escalaAdmin = 1.25 * 0.9;

  static const altoBarraAdmin = 96.0;
  static const altoRotuloBarraAdmin = 28.0;
  static const anchoLogoBarraAdmin = 120.0;
  static const anchoLogoBarraAdminCompacta = 72.0;

  /// Ondas decorativas de la barra (celeste institucional muy tenue).
  static const ondaBarraAdmin = Color(0xFFE3EEF9);
  static const ondaBarraAdminSuave = Color(0xFFF0F6FC);

  static const rotuloBarraAdmin = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: texto,
    letterSpacing: 0.6,
  );

  static const textoNavegacionAdmin = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: texto,
  );

  /// Fondo del panel: grilla de puntos y logo de marca de agua.
  static const puntoFondoAdmin = Color(0xFFD5DFEA);
  static const separacionPuntosFondoAdmin = 22.0;
  static const radioPuntoFondoAdmin = 1.4;
  static const opacidadMarcaAguaAdmin = 0.06;
  static const ladoMarcaAguaAdmin = 420.0;

  /// Indicadores del inicio del administrador.
  static const ladoIconoIndicadorAdmin = 40.0;
  static const radioIndicadorAdmin = 12.0;
  static const anchoIndicadoresCuatroColumnas = 760.0;

  static const etiquetaIndicadorAdmin = TextStyle(fontSize: 13, color: texto);

  static const valorIndicadorAdmin = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: texto,
    height: 1.1,
  );

  /// Tarjetas de módulos del inicio del administrador.
  static const ladoIconoModuloAdmin = 64.0;
  static const iconoTamanoModuloAdmin = 30.0;
  static const altoTarjetaModuloAdmin = 176.0;
  static const anchoModulosDosColumnas = 560.0;
  static const anchoModulosTresColumnas = 860.0;

  /// Colores de los círculos de los módulos (azul, verde azulado y azul
  /// marino, como en el mockup).
  static const azulModuloAdmin = Color(0xFF3B82D6);
  static const verdeAzuladoModuloAdmin = Color(0xFF2A9D9F);
  static const azulMarinoModuloAdmin = Color(0xFF0F3B66);
  static const verdeAzuladoSuave = Color(0xFFE3F4F4);

  static const tituloModuloAdmin = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: texto,
    height: 1.25,
  );

  static const descripcionModuloAdmin = TextStyle(
    fontSize: 14,
    color: textoSecundario,
    height: 1.4,
  );

  static const accesoModuloAdmin = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: texto,
  );

  /// Ancho máximo del contenido del inicio del administrador.
  static const anchoInicioAdmin = 1040.0;

  static const tituloInicioAdmin = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w700,
    color: texto,
    letterSpacing: -0.4,
  );

  // ─── Panel «Últimos registrados» de las altas del administrador ─────────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  /// Ancho del panel lateral; si no entra al lado del formulario, va debajo.
  static const anchoPanelUltimosRegistros = 300.0;

  /// Cantidad de registros que muestra el panel.
  static const cantidadUltimosRegistros = 3;

  static const tituloPanelUltimosRegistros = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: texto,
    height: 1.25,
  );

  static const textoItemUltimoRegistro = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: texto,
  );

  static const etiquetaUltimoRegistro = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: verdeAzuladoModuloAdmin,
  );

  static const enlacePanelUltimosRegistros = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: texto,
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

  /// Flecha «Volver arriba» de las páginas largas: aparece tras bajar esta
  /// distancia y sube con esta duración.
  static const desplazamientoBotonSubir = 400.0;
  static const duracionVolverArriba = Duration(milliseconds: 300);

  // ─── Registro de auditoría del administrador ───────────────────────────
  /// Avatar del autor en la cabecera de su grupo (48px).
  static const radioAvatarAuditoria = 24.0;

  /// Columna fija de la hora de cada acción.
  static const anchoHoraAuditoria = 60.0;

  /// Ancho desde el que cada acción va en una sola fila (acción | objeto |
  /// campos modificados); por debajo se apila.
  static const anchoFilaAuditoria = 720.0;

  static const textoDiaAuditoria = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: texto,
  );
  static const textoAutorAuditoria = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: texto,
  );
  static const textoDatoAutorAuditoria = TextStyle(
    fontSize: 15,
    color: textoSecundario,
  );
  static const textoHoraAuditoria = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: primario,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const textoAccionAuditoria = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: texto,
  );
  static const textoObjetoAuditoria = TextStyle(
    fontSize: 15,
    color: textoSecundario,
  );
  static const textoCambioAuditoria = TextStyle(fontSize: 14, color: texto);
  static const textoInsigniaAuditoria = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: primario,
  );

  /// Iniciales del avatar de las barras (el tamaño se ajusta al radio).
  static const textoInicialesBarra = TextStyle(
    fontWeight: FontWeight.w700,
    color: primario,
  );

  // ─── Campana de notificaciones de la barra de los paneles ───────────────
  // Agregados SOLO al final de la clase: no renombran ni duplican nada.

  /// Ícono de la campana y bolita azul de «hay notificaciones sin leer»
  /// (con un anillo blanco para separarla del ícono).
  static const iconoTamanoCampana = 26.0;

  /// Lado del botón de la campana (compacto: la barra tiene poco lugar).
  static const ladoBotonCampana = 40.0;
  static const ladoIndicadorNoLeidas = 10.0;
  static const grosorAnilloIndicadorNoLeidas = 2.0;

  /// Panel desplegable de la campana.
  static const anchoPanelNotificaciones = 360.0;
  static const altoMaximoPanelNotificaciones = 420.0;

  /// Fondo de las notificaciones que todavía no se habían visto al abrir.
  static const fondoNotificacionNoLeida = primarioSuave;

  static const tituloPanelNotificaciones = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: texto,
  );

  static const tituloNotificacion = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: texto,
  );

  static const mensajeNotificacion = TextStyle(
    fontSize: 13,
    color: textoSecundario,
    height: 1.35,
  );

  static const fechaNotificacion = TextStyle(
    fontSize: 12,
    color: textoAtenuado,
  );

  /// Botón ✕ para borrar una notificación de la bandeja.
  static const iconoTamanoBorrarNotificacion = 18.0;

  /// Aviso de que no se pudo borrar una notificación.
  static const textoErrorNotificacion = TextStyle(fontSize: 13, color: peligro);

  // ─── Pases en el selector de especialidad (RN-02) ────────────────────────

  /// Ámbar oscuro: la especialidad exige pase y el paciente no tiene uno
  /// que le sirva (advierte sin alarmar como el rojo de error).
  static const colorRequierePase = Color(0xFFB45309);

  /// Marca « · requiere pase» de la opción (cursiva, ámbar).
  static const textoMarcaRequierePase = TextStyle(
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w500,
    color: colorRequierePase,
  );

  /// Marca « · tiene pase» de la opción (cursiva, verde de éxito).
  static const textoMarcaTienePase = TextStyle(
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w600,
    color: exito,
  );

  /// Ícono delante de las opciones que exigen pase.
  static const iconoTamanoMarcaPase = 18.0;

  /// Día del calendario con cupo pero sin pase válido para esa fecha
  /// (morado: distinto del rojo «sin cupos» y del gris «sin turno»).
  static const fondoDiaSinPase = Color(0xFFEDE9FE);
  static const textoDiaSinPase = Color(0xFF6D28D9);

  // ─── Enfermedades y alergias del paciente (médico) ─────────────────────

  /// Columna de enfermedades y alergias, a la izquierda de la historia
  /// clínica y del formulario de la consulta.
  static const anchoPanelAntecedentes = 280.0;

  /// Columna de la historia clínica a la derecha del formulario de la
  /// consulta (sin expandir; expandida ocupa más que el formulario).
  static const anchoPanelHistoriaConsulta = 380.0;

  /// Ancho desde el que la consulta va en tres columnas con desplazamiento
  /// propio (enfermedades y alergias | formulario | historia); por debajo se
  /// apila todo en una sola columna.
  static const anchoConsultaTresColumnas = 1100.0;

  /// Ancho desde el que la historia clínica muestra las enfermedades y
  /// alergias a su izquierda; por debajo van arriba.
  static const anchoHistoriaDosColumnas = 840.0;

  /// Foto del paciente junto a su nombre en la historia clínica (64px).
  static const radioAvatarHistoriaPaciente = 32.0;

  /// Encabezado fijo de la consulta: lugar reservado para «Volver a Crear
  /// Consulta» a cada lado de los datos (así quedan centrados en la franja),
  /// y ancho desde el que todo va en una sola línea.
  static const anchoBotonVolverConsulta = 240.0;
  static const anchoEncabezadoConsultaEnLinea = 900.0;

  /// Enfermedad o alergia agregada que todavía no se guardó (se guarda al
  /// confirmar la consulta).
  static const textoAntecedentePendiente = TextStyle(
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w600,
    color: primario,
  );

  /// Enfermedad o alergia que se quita al confirmar la consulta (tachada).
  static const textoAntecedenteQuitado = TextStyle(
    decoration: TextDecoration.lineThrough,
    color: textoSecundario,
  );
}
