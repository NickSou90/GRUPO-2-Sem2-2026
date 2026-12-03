package com.grupo2_sem2_2026.medisync.global;

import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ArchivoInvalidoException;
import com.grupo2_sem2_2026.medisync.exception.CancelacionFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.CapacidadTurnoAgotadaException;
import com.grupo2_sem2_2026.medisync.exception.CanalNoPermitidoException;
import com.grupo2_sem2_2026.medisync.exception.AnuncioInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaYaRealizadaException;
import com.grupo2_sem2_2026.medisync.exception.ConsultorioDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.CorreoFueraDeDominioException;
import com.grupo2_sem2_2026.medisync.exception.CodigoDosPasosInvalidoException;
import com.grupo2_sem2_2026.medisync.exception.CredencialesInvalidasException;
import com.grupo2_sem2_2026.medisync.exception.CuentaDadaDeBajaException;
import com.grupo2_sem2_2026.medisync.exception.CuentaNoActivadaException;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.DemasiadosMensajesException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadDuplicadaException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioStorageException;
import com.grupo2_sem2_2026.medisync.exception.NotificacionInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.OrdenFechaInvalidaException;
import com.grupo2_sem2_2026.medisync.exception.OrdenInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PacienteDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PacienteNoEnPadronException;
import com.grupo2_sem2_2026.medisync.exception.PaseFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.PaseRequeridoException;
import com.grupo2_sem2_2026.medisync.exception.PasswordActualIncorrectaException;
import com.grupo2_sem2_2026.medisync.exception.PresentacionFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.ReservaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoCancelableException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoPermitidaException;
import com.grupo2_sem2_2026.medisync.exception.SolapamientoTurnoException;
import com.grupo2_sem2_2026.medisync.exception.TokenExpiradoException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.TurnoNoSuspendidoException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.VigenciaPaseInvalidaException;
import jakarta.servlet.http.HttpServletRequest;
import java.net.URI;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.HttpRequestMethodNotSupportedException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.servlet.resource.NoResourceFoundException;

/**
 * Manejo transversal de errores (día 0): toda excepción de negocio del
 * paquete {@code exception/} se convierte en un {@code ProblemDetail}
 * RFC 7807 con mensaje en español (RNF-09) — nunca un 500 genérico con
 * stack trace en el response. La forma de la respuesta (type/title/detail/
 * instance, logging) y las decisiones de mapeo por familia están
 * documentadas en el {@code package-info} de este paquete.
 */
@RestControllerAdvice
public class GlobalExceptionHandler {

    private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

    private static final String PREFIJO_TYPE = "https://medisync.com/errors/";
    private static final String DETALLE_ERROR_INTERNO = "Error interno del servidor.";

    /**
     * 409 Conflicto de negocio: duplicadas, estados ya existentes y reglas
     * de negocio que impiden la operación (plan §2.2; extensiones del mismo
     * criterio: CuentaYaRegistrada, ConsultaYaRealizada, PaseRequerido).
     */
    @ExceptionHandler({
        CancelacionFueraDePlazoException.class,
        CapacidadTurnoAgotadaException.class,
        CanalNoPermitidoException.class,
        ConsultaYaRealizadaException.class,
        ConsultorioDuplicadoException.class,
        CuentaYaRegistradaException.class,
        EspecialidadDuplicadaException.class,
        PacienteDuplicadoException.class,
        PaseFueraDePlazoException.class,
        PaseRequeridoException.class,
        PresentacionFueraDePlazoException.class,
        ReservaNoCancelableException.class,
        ReservaNoPermitidaException.class,
        SolapamientoTurnoException.class,
        TurnoNoSuspendidoException.class,
        UsuarioDuplicadoException.class})
    public ProblemDetail conflictoDeNegocio(Exception e, HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        return problema(HttpStatus.CONFLICT, "Conflicto de negocio", e, request);
    }

    /**
     * 404 Recurso no encontrado: los {@code *InexistenteException} del
     * dominio y la {@code NoResourceFoundException} de Spring MVC (ruta
     * inexistente), para que el catch-all no la convierta en 500.
     */
    @ExceptionHandler({
        AnuncioInexistenteException.class,
        ConsultaInexistenteException.class,
        EspecialidadInexistenteException.class,
        NoResourceFoundException.class,
        NotificacionInexistenteException.class,
        OrdenInexistenteException.class,
        PacienteInexistenteException.class,
        ReservaInexistenteException.class,
        TurnoInexistenteException.class,
        UsuarioInexistenteException.class})
    public ProblemDetail recursoNoEncontrado(Exception e, HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        return problema(HttpStatus.NOT_FOUND, "Recurso no encontrado", e, request);
    }

    /** 400 Solicitud inválida: datos de entrada inválidos o incompletos (negocio). */
    @ExceptionHandler({
        ArchivoInvalidoException.class,
        CorreoFueraDeDominioException.class,
        DatosInvalidosException.class,
        OrdenFechaInvalidaException.class,
        PacienteNoEnPadronException.class,
        PasswordActualIncorrectaException.class,
        VigenciaPaseInvalidaException.class})
    public ProblemDetail solicitudInvalida(Exception e, HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        return problema(HttpStatus.BAD_REQUEST, "Solicitud inválida", e, request);
    }

    /**
     * 400 Solicitud inválida — {@code @Valid} sobre el body: el resolver
     * default de Boot no produce problem+json con el formato del proyecto,
     * por eso se maneja explícitamente. {@code detail} con el formato único
     * {@code "El campo 'x': mensaje"} + extensiones RFC 9525
     * {@code campo}/{@code errores} (ver package-info).
     */
    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ProblemDetail solicitudInvalidaPorValidacion(MethodArgumentNotValidException e,
            HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        List<FieldError> campos = e.getBindingResult().getFieldErrors();
        String detalle = campos.isEmpty()
            ? "La solicitud contiene campos inválidos."
            : "El campo '" + campos.get(0).getField() + "': " + campos.get(0).getDefaultMessage();
        ProblemDetail problema = problema(HttpStatus.BAD_REQUEST, "Solicitud inválida",
            slug(e.getClass()), detalle, request);
        if (!campos.isEmpty()) {
            problema.setProperty("campo", campos.get(0).getField());
        }
        problema.setProperty("errores",
            campos.stream().map(campo -> campo.getField() + ": " + campo.getDefaultMessage()).toList());
        return problema;
    }

    /**
     * 400 Solicitud inválida — body ilegible: {@code detail} con texto fijo
     * (excepción deliberada del "detail original": el mensaje de Jackson no
     * es útil para el consumidor — ver package-info).
     */
    @ExceptionHandler(HttpMessageNotReadableException.class)
    public ProblemDetail solicitudInvalidaPorBodyIlegible(HttpMessageNotReadableException e,
            HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        return problema(HttpStatus.BAD_REQUEST, "Solicitud inválida", slug(e.getClass()),
            "El cuerpo de la solicitud no es un JSON válido.", request);
    }

    /**
     * 400 Solicitud inválida — parámetro de ruta o de query con un tipo que no
     * corresponde (por ejemplo {@code /api/reservas/abc} donde se espera un id
     * numérico). Sin este handler el catch-all lo convertía en un 500.
     */
    @ExceptionHandler(MethodArgumentTypeMismatchException.class)
    public ProblemDetail parametroConTipoInvalido(MethodArgumentTypeMismatchException e,
            HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        return problema(HttpStatus.BAD_REQUEST, "Solicitud inválida", slug(e.getClass()),
            "El valor del parámetro '" + e.getName() + "' no es válido.", request);
    }

    /**
     * 400 Solicitud inválida — falta un parámetro de query obligatorio. Sin este
     * handler el catch-all lo convertía en un 500.
     */
    @ExceptionHandler(MissingServletRequestParameterException.class)
    public ProblemDetail parametroFaltante(MissingServletRequestParameterException e,
            HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        return problema(HttpStatus.BAD_REQUEST, "Solicitud inválida", slug(e.getClass()),
            "Falta el parámetro obligatorio '" + e.getParameterName() + "'.", request);
    }

    /**
     * 405 Método no permitido: la ruta existe pero no admite ese verbo (por
     * ejemplo, GET sobre {@code /api/reservas}, que solo acepta POST). Sin este
     * handler el catch-all lo convertía en un 500 con error en el log.
     */
    @ExceptionHandler(HttpRequestMethodNotSupportedException.class)
    public ResponseEntity<ProblemDetail> metodoNoPermitido(HttpRequestMethodNotSupportedException e,
            HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        ProblemDetail problema = problema(HttpStatus.METHOD_NOT_ALLOWED, "Método no permitido",
            slug(e.getClass()), "El método " + e.getMethod() + " no está permitido para esta ruta.",
            request);
        ResponseEntity.BodyBuilder respuesta = ResponseEntity.status(HttpStatus.METHOD_NOT_ALLOWED);
        if (e.getSupportedHttpMethods() != null) {
            respuesta.allow(e.getSupportedHttpMethods().toArray(HttpMethod[]::new));
        }
        return respuesta.body(problema);
    }

    /** 401 No autorizado: credenciales/token inválidos o reglas finas de acceso. */
    @ExceptionHandler({
        AccesoNoAutorizadoException.class,
        CredencialesInvalidasException.class,
        TokenExpiradoException.class,
        TokenInvalidoException.class})
    public ProblemDetail noAutorizado(Exception e, HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        return problema(HttpStatus.UNAUTHORIZED, "No autorizado", e, request);
    }

    /**
     * 403 Acceso prohibido: cuentas bloqueadas por estado y la
     * {@code AccessDeniedException} de Spring Security (rol insuficiente),
     * declarada específicamente para que el catch-all no se la trague.
     */
    @ExceptionHandler({
        AccessDeniedException.class,
        CuentaDadaDeBajaException.class,
        CuentaNoActivadaException.class})
    public ProblemDetail accesoProhibido(Exception e, HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        return problema(HttpStatus.FORBIDDEN, "Acceso prohibido", e, request);
    }

    /**
     * 413 Archivo demasiado grande: supera spring.servlet.multipart.max-file-size
     * o max-request-size. Spring lo rechaza antes del controller; sin este
     * handler el catch-all lo convertía en un 500.
     */
    @ExceptionHandler(MaxUploadSizeExceededException.class)
    public ProblemDetail archivoDemasiadoGrande(MaxUploadSizeExceededException e, HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        return problema(HttpStatus.CONTENT_TOO_LARGE, "Archivo demasiado grande", slug(e.getClass()),
            "Cada archivo puede pesar hasta 50 MB y el envío completo hasta 100 MB.", request);
    }

    /** 400 Código de verificación en dos pasos incorrecto, vencido o sin intentos. */
    @ExceptionHandler(CodigoDosPasosInvalidoException.class)
    public ProblemDetail codigoDosPasosInvalido(CodigoDosPasosInvalidoException e, HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        return problema(HttpStatus.BAD_REQUEST, "Código inválido", e, request);
    }

    /** 429 Demasiadas solicitudes: límite del formulario de contacto o de códigos de verificación. */
    @ExceptionHandler(DemasiadosMensajesException.class)
    public ProblemDetail demasiadasSolicitudes(DemasiadosMensajesException e, HttpServletRequest request) {
        log.warn("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        return problema(HttpStatus.TOO_MANY_REQUESTS, "Demasiadas solicitudes", e, request);
    }

    /**
     * 502 Error en servicio externo: falló un servicio de Supabase (Auth o
     * Storage) — no es un error interno del servidor (decisión del plan
     * día 0).
     */
    @ExceptionHandler({FallaServicioAuthException.class, FallaServicioStorageException.class})
    public ProblemDetail errorServicioExterno(RuntimeException e, HttpServletRequest request) {
        log.error("{}: {}", e.getClass().getSimpleName(), e.getMessage());
        return problema(HttpStatus.BAD_GATEWAY, "Error en servicio externo", e, request);
    }

    /**
     * 500 Error interno — catch-all: mismo formato ProblemDetail, detail
     * genérico y slug fijo (nunca el mensaje real ni stack en el response;
     * el stack sí se loguea en el server log).
     */
    @ExceptionHandler(Exception.class)
    public ProblemDetail errorInterno(Exception e, HttpServletRequest request) {
        log.error("Error no manejado ({}): {}", e.getClass().getSimpleName(), e.getMessage(), e);
        return problema(HttpStatus.INTERNAL_SERVER_ERROR, "Error interno", "error-interno",
            DETALLE_ERROR_INTERNO, request);
    }

    /**
     * Overrides puntuales de slug para unificar el {@code type} de errores
     * que también emite la cadena de seguridad: la
     * {@code AccessDeniedException} (rol insuficiente) lanzada desde un
     * controller/service comparte {@code type} con el
     * {@code AccessDeniedHandler} de la chain de la config
     * ({@code acceso-prohibido}) — un mismo error, un solo type, venga de la
     * cadena o del advice (unificación de la revisión del día 0).
     */
    private static final Map<Class<? extends Throwable>, String> SLUGS_UNIFICADOS =
        Map.of(AccessDeniedException.class, "acceso-prohibido");

    /** Arma el ProblemDetail de familia con el detail original de la excepción. */
    private static ProblemDetail problema(HttpStatus estado, String titulo, Exception e,
            HttpServletRequest request) {
        return problema(estado, titulo, slug(e.getClass()), e.getMessage(), request);
    }

    /** Único mecanismo de armado del ProblemDetail (RFC 7807). */
    private static ProblemDetail problema(HttpStatus estado, String titulo, String slug, String detalle,
            HttpServletRequest request) {
        ProblemDetail problema = ProblemDetail.forStatusAndDetail(estado, detalle);
        problema.setType(URI.create(PREFIJO_TYPE + slug));
        problema.setTitle(titulo);
        problema.setInstance(URI.create(request.getRequestURI()));
        CatalogoErrores.agregarCodigo(problema, slug);
        return problema;
    }

    /**
     * Único mecanismo del slug de {@code type}: nombre de la clase sin el
     * sufijo {@code Exception}, en kebab-case (ej.:
     * {@code CapacidadTurnoAgotadaException} → {@code capacidad-turno-agotada}),
     * salvo los overrides puntuales de {@link #SLUGS_UNIFICADOS} (ver su
     * javadoc).
     */
    private static String slug(Class<? extends Throwable> clase) {
        String unificado = SLUGS_UNIFICADOS.get(clase);
        if (unificado != null) {
            return unificado;
        }
        String nombre = clase.getSimpleName();
        String base = nombre.endsWith("Exception")
            ? nombre.substring(0, nombre.length() - "Exception".length())
            : nombre;
        return base.replaceAll("([a-z0-9])([A-Z])", "$1-$2").toLowerCase(Locale.ROOT);
    }
}
