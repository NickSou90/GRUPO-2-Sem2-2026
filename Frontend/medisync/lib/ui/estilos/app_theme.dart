import 'package:flutter/material.dart';

abstract final class AppTheme {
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
  static const peligroSuave = Color(0xFFFCE8E8); // fondo tenue de alertas de error (mockup .alert-danger)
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
  static const textoDetalleMeta = TextStyle(fontSize: 13, color: textoSecundario);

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
      dividerTheme: const DividerThemeData(color: borde, thickness: 1),
    );
  }
}
