package com.grupo2_sem2_2026.medisync.global;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.springframework.http.ProblemDetail;

/**
 * Código estable de cada mensaje de error que la API devuelve en el
 * {@code detail} de un {@link ProblemDetail}.
 *
 * <p>El {@code detail} sigue en español; el código (extensión {@code codigo})
 * permite que el front muestre el mensaje en otro idioma sin depender del
 * texto. Los mensajes con datos variables (p. ej. «No existe el anuncio 12.»)
 * se reconocen por plantilla y sus datos viajan en {@code parametros}.
 *
 * <p>Al agregar un mensaje nuevo en una excepción, sumarlo también acá:
 * {@code CatalogoErroresTest} recorre el código y falla si falta alguno.
 * Los códigos no se cambian una vez publicados (el front los usa).
 */
public final class CatalogoErrores {

    /** Código y datos variables de un mensaje reconocido. */
    public record ErrorCodificado(String codigo, Map<String, String> parametros) {
    }

    private record Entrada(String codigo, String texto, Pattern patron, List<String> marcadores) {
    }

    private static final Pattern MARCADOR = Pattern.compile("\\{(\\w+)}");

    private static final List<Entrada> ENTRADAS = List.of(
        // <entradas>
        entrada("ERROR_INTERNO", "Error interno del servidor."),
        entrada("SOLICITUD_CAMPOS_INVALIDOS", "La solicitud contiene campos inválidos."),
        entrada("CAMPO_INVALIDO", "El campo '{campo}': {detalle}"),
        entrada("JSON_INVALIDO", "El cuerpo de la solicitud no es un JSON válido."),
        entrada("PARAMETRO_INVALIDO", "El valor del parámetro '{parametro}' no es válido."),
        entrada("PARAMETRO_FALTANTE", "Falta el parámetro obligatorio '{parametro}'."),
        entrada("METODO_NO_PERMITIDO", "El método {metodo} no está permitido para esta ruta."),
        entrada("ARCHIVO_DEMASIADO_GRANDE", "Cada archivo puede pesar hasta 50 MB y el envío completo hasta 100 MB."),
        entrada("TOKEN_VENCIDO", "El token de sesión está vencido."),
        entrada("TOKEN_INVALIDO", "El token de sesión no es válido."),
        entrada("TOKEN_REQUERIDO", "Se requiere un token Bearer válido."),
        entrada("ROL_NO_PERMITIDO", "El rol del token no permite esta operación."),
        entrada("FALLA_AUTENTICACION", "La validación de tokens de Supabase no está configurada (SUPABASE_URL)."),
        entrada("FALLA_AUTENTICACION", "No fue posible comunicarse con Supabase Auth."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth devolvió una sesión incompleta."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth rechazó el inicio de sesión (HTTP {status})."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth no devolvió el identificador de la cuenta."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth devolvió un identificador de cuenta inválido."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth rechazó la creación de la cuenta (HTTP {status})."),
        entrada("FALLA_AUTENTICACION", "La integración con Supabase Auth no está configurada."),
        entrada("FALLA_AUTENTICACION", "La URL de Supabase Auth no es válida."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth devolvió una cuenta incompleta."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth no devolvió el código de activación."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth rechazó {operacion} (HTTP {status})."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth rechazó el cierre de sesión (HTTP {status})."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth rechazó el cambio de contraseña (HTTP {status})."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth rechazó la recuperación de contraseña (HTTP {status})."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth no devolvió el código de recuperación."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth rechazó el enlace (HTTP {status})."),
        entrada("FALLA_AUTENTICACION", "La integración con Supabase Auth no tiene configurada la secret key."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth devolvió una sesión sin identificador."),
        entrada("FALLA_AUTENTICACION", "Supabase Auth no confirmó la creación de la cuenta."),
        entrada("FALLA_ALMACENAMIENTO", "No fue posible guardar el archivo (HTTP {status})."),
        entrada("FALLA_ALMACENAMIENTO", "No fue posible comunicarse con Supabase Storage."),
        entrada("FALLA_ALMACENAMIENTO", "No fue posible guardar la foto de perfil (HTTP {status})."),
        entrada("FALLA_ALMACENAMIENTO", "Supabase Storage no devolvió la URL firmada."),
        entrada("FALLA_ALMACENAMIENTO", "No fue posible obtener la foto de perfil (HTTP {status})."),
        entrada("FALLA_ALMACENAMIENTO", "La integración con Supabase Storage no está configurada."),
        entrada("FALLA_ALMACENAMIENTO", "La URL de Supabase Storage no es válida."),
        entrada("FALLA_CORREO", "Resend rechazó el correo (HTTP {status}): {respuesta}"),
        entrada("FALLA_CORREO", "No fue posible comunicarse con Resend."),
        entrada("FALLA_PUSH", "El token FCM del dispositivo ya no sirve (código {codigo}): {causa}"),
        entrada("FALLA_PUSH", "FCM rechazó el envío del push (código {codigo}): {causa}"),
        entrada("CANAL_INVALIDO", "El canal debe ser WEB o MOVIL."),
        entrada("PAGINA_INVALIDA", "La página debe ser no negativa y el tamaño debe estar entre 1 y {maximo}."),
        entrada("ORDEN_INVALIDO", "El orden debe ser ASC o DESC."),
        entrada("ORDEN_INVALIDO", "La dirección de orden debe ser asc o desc."),
        entrada("TURNO_NO_COINCIDE", "El turno del cuerpo debe coincidir con el turno de la ruta."),
        entrada("CAMPO_ORDEN_NO_PERMITIDO", "El campo de ordenamiento no está permitido."),
        entrada("CSV_SOLO_ADMINISTRADOR", "Solo un administrador puede importar archivos CSV."),
        entrada("CUENTA_NO_ACTIVADA", "La cuenta todavía no fue activada. Actívala desde el enlace enviado a tu correo."),
        entrada("CREDENCIALES_INVALIDAS", "El correo o la contraseña son incorrectos."),
        entrada("CORREO_YA_REGISTRADO", "El correo ya está asociado a una cuenta."),
        entrada("CUENTA_YA_ACTIVADA", "La cuenta ya fue activada: no necesitas un enlace de activación nuevo."),
        entrada("CLAVE_IGUAL_ACTUAL", "La nueva contraseña debe ser distinta de la actual."),
        entrada("CLAVE_INSEGURA", "La nueva contraseña no cumple los requisitos mínimos de seguridad."),
        entrada("REAUTENTICACION_REQUERIDA", "Por seguridad, cierra sesión y vuelve a ingresar antes de cambiar la contraseña."),
        entrada("SESION_INVALIDA", "La sesión ya no es válida. Vuelve a iniciar sesión."),
        entrada("CREDENCIALES_OBLIGATORIAS", "El correo y la contraseña son obligatorios."),
        entrada("CUENTA_DADA_DE_BAJA", "La cuenta fue dada de baja. Comunícate con la institución."),
        entrada("CANAL_NO_PERMITIDO", "La aplicación móvil es exclusiva para pacientes. Ingresa desde la web."),
        entrada("SIN_SESION_PARA_CERRAR", "No hay una sesión para cerrar."),
        entrada("CLAVES_OBLIGATORIAS", "La contraseña actual y la nueva son obligatorias."),
        entrada("CLAVE_ACTUAL_INCORRECTA", "La contraseña actual es incorrecta."),
        entrada("CORREO_INVALIDO", "Ingresa un correo electrónico válido."),
        entrada("ENLACE_RECUPERACION_INVALIDO", "El enlace de recuperación es inválido."),
        entrada("CLAVE_NUEVA_OBLIGATORIA", "La nueva contraseña es obligatoria."),
        entrada("CLAVE_NUEVA_CORTA", "La nueva contraseña debe tener al menos {minimo} caracteres."),
        entrada("ENLACE_ACTIVACION_INVALIDO", "El enlace de activación es inválido."),
        entrada("ENLACE_SIN_CUENTA", "El enlace no corresponde a una cuenta del sistema."),
        entrada("SESION_CERRADA", "La sesión fue cerrada o ya no es válida."),
        entrada("SESION_CUENTA_INACTIVA", "La sesión no corresponde a una cuenta activa."),
        entrada("SESION_SIN_DOS_PASOS", "La sesión no completó la verificación en dos pasos."),
        entrada("SESION_SIN_USUARIO", "La sesión no identifica un usuario válido."),
        entrada("SESION_SIN_USUARIO", "La sesión no identifica a un usuario."),
        entrada("SESION_PERFIL_NO_AUTORIZADO", "La sesión no tiene un perfil autorizado para esta operación."),
        entrada("SESION_USUARIO_INACTIVO", "La sesión no corresponde a un usuario activo."),
        entrada("SESION_USUARIO_INACTIVO", "La sesión no corresponde a un usuario activo del perfil requerido."),
        entrada("USUARIO_SESION_INEXISTENTE", "El usuario de la sesión no existe."),
        entrada("AUDITORIA_TABLA_INVALIDA", "La tabla debe ser un nombre en minúsculas, como usuario o reserva_orden."),
        entrada("AUDITORIA_FILA_SIN_TABLA", "Para filtrar por fila hay que indicar la tabla."),
        entrada("AUDITORIA_USUARIO_INVALIDO", "El usuario debe ser un id positivo."),
        entrada("AUDITORIA_FILA_INVALIDA", "La fila debe ser un id positivo."),
        entrada("ACCESOS_PACIENTE_INVALIDO", "El paciente debe ser un id positivo."),
        entrada("FECHAS_INVERTIDAS", "La fecha desde no puede ser posterior a la fecha hasta."),
        entrada("FECHAS_INVERTIDAS", "La fecha 'desde' no puede ser posterior a 'hasta'."),
        entrada("FECHAS_INVERTIDAS", "La fecha 'hasta' no puede ser anterior a 'desde'."),
        entrada("FECHAS_INVERTIDAS", "La fecha desde debe ser anterior o igual a la fecha hasta."),
        entrada("AUDITORIA_BUSQUEDA_LARGA", "La búsqueda de usuario admite hasta {maximo} caracteres."),
        entrada("ANUNCIO_DATOS_OBLIGATORIOS", "Los datos del anuncio son obligatorios."),
        entrada("ANUNCIO_INEXISTENTE", "No existe el anuncio {id}."),
        entrada("ANUNCIO_ARCHIVO_AJENO", "Alguno de los archivos a eliminar no pertenece al anuncio."),
        entrada("ANUNCIO_ARCHIVO_AJENO", "Alguno de los archivos a eliminar ya no está en el anuncio."),
        entrada("ANUNCIO_SOLO_FUNCIONARIO", "Solo un funcionario puede publicar, editar o eliminar anuncios."),
        entrada("ANUNCIO_TITULO_OBLIGATORIO", "El título del anuncio es obligatorio."),
        entrada("ANUNCIO_TITULO_LARGO", "El título no puede superar los {maximo} caracteres."),
        entrada("ANUNCIO_VACIO", "El anuncio debe tener texto o al menos una imagen o video."),
        entrada("ANUNCIO_DEMASIADOS_ARCHIVOS", "El anuncio admite hasta {maximo} archivos entre imágenes y videos."),
        entrada("ANUNCIO_ARCHIVO_ILEGIBLE", "No se pudo leer uno de los archivos."),
        entrada("ANUNCIO_IMAGEN_PESADA", "Cada imagen puede pesar hasta 5 MB."),
        entrada("ANUNCIO_VIDEO_PESADO", "Cada video puede pesar hasta 50 MB."),
        entrada("ANUNCIO_FORMATO_INVALIDO", "Las imágenes deben ser JPG, PNG o WEBP, y los videos MP4 o WEBM."),
        entrada("ESPECIALIDAD_DATOS_OBLIGATORIOS", "El request de alta de especialidad no puede ser nulo"),
        entrada("ESPECIALIDAD_NOMBRE_OBLIGATORIO", "El nombre de la especialidad es obligatorio"),
        entrada("ESPECIALIDAD_NOMBRE_LARGO", "El nombre de la especialidad no puede superar los 100 caracteres"),
        entrada("ESPECIALIDAD_DUPLICADA", "Ya existe una especialidad con el nombre: {nombre}"),
        entrada("ESPECIALIDAD_PASE_OBLIGATORIO", "La especialidad y el nuevo valor de pase previo son obligatorios."),
        entrada("ESPECIALIDAD_INEXISTENTE", "La especialidad solicitada no existe."),
        entrada("ESPECIALIDAD_INEXISTENTE", "La especialidad indicada no existe."),
        entrada("ESPECIALIDAD_INEXISTENTE", "La especialidad seleccionada no existe."),
        entrada("ESPECIALIDAD_PASE_SOLO_ADMIN", "Solo un administrador puede configurar el pase previo de una especialidad."),
        entrada("PACIENTE_DATOS_OBLIGATORIOS", "El request de alta de paciente no puede ser nulo"),
        entrada("PACIENTE_DUPLICADO", "Ya existe un paciente con la cédula: {cedula}"),
        entrada("CORREO_DE_OTRO_USUARIO", "El correo ya está asociado a otro usuario"),
        entrada("PACIENTE_O_CORREO_DUPLICADO", "Ya existe un paciente con esa cédula o un usuario con ese correo"),
        entrada("CONSULTORIO_DATOS_OBLIGATORIOS", "El request de alta de consultorio no puede ser nulo"),
        entrada("CONSULTORIO_NUMERO_INVALIDO", "El número de consultorio debe ser un entero positivo"),
        entrada("CONSULTORIO_PISO_NEGATIVO", "El piso del consultorio no puede ser negativo"),
        entrada("CONSULTORIO_UBICACION_LARGA", "La ubicación no puede superar los 100 caracteres"),
        entrada("CONSULTORIO_DUPLICADO", "Ya existe un consultorio con el número {numero} en el piso {piso}"),
        entrada("CONTACTO_NOMBRE_LARGO", "El nombre puede tener hasta {maximo} caracteres."),
        entrada("CONTACTO_MENSAJE_LARGO", "El mensaje puede tener hasta {maximo} caracteres."),
        entrada("DEMASIADOS_MENSAJES", "Se enviaron demasiados mensajes. Inténtalo de nuevo más tarde."),
        entrada("CSV_OBLIGATORIO", "El archivo CSV es obligatorio y no puede estar vacío."),
        entrada("CSV_EXTENSION", "El archivo seleccionado debe tener extensión .csv."),
        entrada("CSV_SIN_ENCABEZADO", "El archivo CSV no contiene encabezado."),
        entrada("CSV_CODIFICACION", "El archivo CSV debe estar codificado en UTF-8."),
        entrada("CSV_ILEGIBLE", "No se pudo leer el archivo CSV."),
        entrada("CSV_ENCABEZADO_INVALIDO", "El encabezado no coincide con el formato esperado: {columnas}."),
        entrada("CSV_COMILLAS", "El CSV contiene caracteres después de un campo entre comillas."),
        entrada("CSV_COMILLAS", "El CSV contiene comillas fuera de un campo entrecomillado."),
        entrada("CSV_COMILLAS", "El CSV contiene un campo entrecomillado sin cierre."),
        entrada("DOS_PASOS_YA_ACTIVA", "La verificación en dos pasos ya está activa."),
        entrada("DOS_PASOS_NO_ACTIVA", "La verificación en dos pasos no está activa."),
        entrada("DEMASIADOS_CODIGOS", "Se enviaron demasiados códigos en la última hora. Espera un rato e inténtalo de nuevo."),
        entrada("CODIGO_DOS_PASOS_FALTANTE", "Ingresa el código de 6 dígitos que te enviamos por correo."),
        entrada("CODIGO_DOS_PASOS_VENCIDO", "El código venció o ya no es válido. Pide uno nuevo."),
        entrada("CLAVE_FALTANTE", "Ingresa tu contraseña."),
        entrada("CLAVE_INCORRECTA", "La contraseña es incorrecta."),
        entrada("ANIO_FUERA_DE_RANGO", "El año debe estar entre {minimo} y {maximo}."),
        entrada("FECHAS_OBLIGATORIAS", "Las fechas desde y hasta son obligatorias."),
        entrada("PERIODO_FUERA_DE_RANGO", "El período debe estar entre los años {minimo} y {maximo}."),
        entrada("CEDULA_NO_VALIDADA", "No se pudo validar la cédula de identidad del paciente."),
        entrada("RESERVA_INEXISTENTE", "La reserva indicada no existe."),
        entrada("RESERVA_INEXISTENTE", "La reserva no existe."),
        entrada("RESERVA_DE_OTRO_MEDICO", "La reserva no corresponde a un turno del médico autenticado."),
        entrada("RESERVA_DE_OTRO_PACIENTE", "La reserva no corresponde al paciente indicado."),
        entrada("CONSULTA_SIN_ORDEN", "Solo se registra la consulta de una reserva con la orden emitida en ventanilla."),
        entrada("CONSULTA_NO_REALIZADA", "La consulta de esa reserva todavía no se realizó."),
        entrada("CONSULTA_OTRO_DIA", "La consulta solo se puede registrar el mismo día de la reserva."),
        entrada("CONSULTA_YA_REGISTRADA", "La reserva ya tiene una consulta registrada."),
        entrada("PASES_VACIOS", "Agrega al menos un pase."),
        entrada("PACIENTE_CONSULTA_INACTIVO", "El paciente de la consulta no está activo."),
        entrada("CONSULTA_ID_OBLIGATORIO", "El identificador de la consulta es obligatorio."),
        entrada("CONSULTA_INEXISTENTE", "La consulta no existe."),
        entrada("CONSULTA_INEXISTENTE", "La consulta a notificar no existe."),
        entrada("SOLO_MEDICO", "Solo un médico autenticado puede realizar esta operación."),
        entrada("SESION_SIN_MEDICO", "La sesión no identifica un médico válido."),
        entrada("SESION_MEDICO_INACTIVO", "La sesión no corresponde a un médico activo."),
        entrada("CONSULTA_DATOS_OBLIGATORIOS", "La cédula, la reserva, el motivo, el diagnóstico, el tratamiento y las instrucciones de seguimiento son obligatorios."),
        entrada("CONSULTA_CAMPO_LARGO", "Cada campo de la consulta admite como máximo {maximo} caracteres."),
        entrada("ANTECEDENTES_DEMASIADOS", "Demasiados cambios en las enfermedades o alergias del paciente."),
        entrada("ANTECEDENTE_VACIO", "El nombre de una enfermedad o alergia no puede estar vacío."),
        entrada("ANTECEDENTE_LARGO", "El nombre de una enfermedad o alergia admite como máximo {maximo} caracteres."),
        entrada("PACIENTE_ID_OBLIGATORIO", "El identificador del paciente es obligatorio."),
        entrada("HISTORIA_DE_OTRO_MEDICO", "Solo puedes consultar la historia clínica de tus pacientes."),
        entrada("NOTIFICACION_INEXISTENTE", "La notificación no existe."),
        entrada("PACIENTE_A_NOTIFICAR_INEXISTENTE", "El paciente a notificar no existe."),
        entrada("PASE_FUERA_DE_PLAZO", "Solo se pueden otorgar pases hasta {dias} días después de la consulta."),
        entrada("PASE_SIN_ESPECIALIDAD", "Indica la especialidad de cada pase."),
        entrada("PASE_NO_REQUERIDO", "La especialidad {especialidad} no requiere pase."),
        entrada("PASE_DUPLICADO", "Hay más de un pase para la especialidad {especialidad}."),
        entrada("PASE_VIGENCIA_OBLIGATORIA", "La vigencia del pase es obligatoria."),
        entrada("PASE_VIGENCIA_INVALIDA", "La vigencia del pase debe ser de {minimo} a {maximo} meses."),
        entrada("PASE_SIN_CONSULTA", "Para otorgar un pase, el paciente debe tener una consulta registrada contigo."),
        entrada("PASE_SOLO_MEDICO", "Solo un médico autenticado puede otorgar pases."),
        entrada("PASE_CEDULA_ESPECIALIDAD_OBLIGATORIAS", "La cédula del paciente y la especialidad son obligatorias."),
        entrada("SOLO_PACIENTE", "Solo un paciente autenticado puede {accion}."),
        entrada("SESION_SIN_PACIENTE", "La sesión no identifica un paciente válido."),
        entrada("SOLO_PACIENTE_ACTIVO", "Solo un paciente con cuenta activa puede {accion}."),
        entrada("RESERVA_DATOS_OBLIGATORIOS", "El turno, la fecha y la hora son obligatorios."),
        entrada("SOLO_PACIENTE", "Solo un paciente autenticado puede reservar."),
        entrada("SOLO_PACIENTE_ACTIVO", "Solo un paciente con cuenta activa puede reservar."),
        entrada("TURNO_INEXISTENTE", "El turno solicitado no existe."),
        entrada("TURNO_INCOMPLETO", "El turno no tiene médico y especialidad configurados."),
        entrada("ESPECIALIDAD_TURNO_INEXISTENTE", "La especialidad del turno ya no existe."),
        entrada("RESERVA_DUPLICADA", "Ya tienes una reserva para ese turno en esa fecha."),
        entrada("TURNO_SIN_CUPOS", "El turno no tiene cupos disponibles para esa fecha."),
        entrada("HORA_FUERA_DE_GRILLA", "La hora indicada no corresponde a la grilla del turno."),
        entrada("HORA_NO_DISPONIBLE", "La hora seleccionada ya no está disponible para esa fecha."),
        entrada("PASE_REQUERIDO", "La especialidad requiere un pase habilitado y vigente."),
        entrada("TURNO_HOY_CERRADO", "El turno de hoy ya no admite reservas: no queda tiempo para presentarse en ventanilla."),
        entrada("TURNO_NO_DISPONIBLE_FECHA", "El turno no está disponible para la fecha indicada."),
        entrada("RESERVA_ID_OBLIGATORIO", "El identificador de la reserva es obligatorio."),
        entrada("RESERVA_EXPIRADA_NO_CANCELABLE", "La reserva expiró por falta de presentación en término y no puede cancelarse."),
        entrada("CANCELACION_FUERA_DE_PLAZO", "Solo se puede cancelar con al menos 48 horas de antelación a la consulta."),
        entrada("ORDEN_ID_OBLIGATORIO", "El identificador de orden es obligatorio."),
        entrada("ORDEN_INEXISTENTE", "El identificador no corresponde a una orden válida."),
        entrada("ORDEN_OTRO_DIA", "La orden no corresponde al día de hoy y no puede emitirse."),
        entrada("RESERVA_EXPIRADA", "La reserva expiró: no se presentó al menos 15 minutos antes de la consulta."),
        entrada("ORDEN_YA_EMITIDA", "La orden ya fue emitida o la reserva fue cancelada."),
        entrada("ORDEN_TURNO_INVALIDO", "La reserva no tiene un turno válido para emitir la orden."),
        entrada("ORDEN_FUERA_DE_PLAZO", "La orden no puede emitirse: debe presentarse al menos 15 minutos antes de la consulta."),
        entrada("ORDEN_PASE_INEXISTENTE", "El pase asociado a la reserva ya no existe."),
        entrada("ORDEN_PASE_NO_DISPONIBLE", "El pase asociado ya no está disponible para esta orden."),
        entrada("SOLO_FUNCIONARIO", "Solo un funcionario autenticado puede emitir órdenes."),
        entrada("SESION_SIN_FUNCIONARIO", "La sesión no identifica un funcionario válido."),
        entrada("SOLO_FUNCIONARIO_ACTIVO", "Solo un funcionario activo puede emitir órdenes."),
        entrada("CONSULTORIO_INEXISTENTE", "El consultorio seleccionado no existe."),
        entrada("ESPECIALIDAD_NO_ASIGNADA", "La especialidad no está asignada al médico seleccionado."),
        entrada("CONSULTORIO_OCUPADO", "El consultorio ya está ocupado en ese día y horario."),
        entrada("MEDICO_OCUPADO", "El médico ya tiene un turno asignado en ese día y horario."),
        entrada("MEDICO_OCUPADO", "El médico ya tiene un turno en ese día y horario."),
        entrada("SUSPENSION_TIPO_OBLIGATORIO", "El tipo de suspensión es obligatorio."),
        entrada("SUSPENSION_DATOS_OBLIGATORIOS", "Turno, tipo, fecha confirmada y huella de reservas de la previsualización son obligatorios."),
        entrada("SUSPENSION_RESERVAS_CAMBIARON", "Las reservas cambiaron desde la previsualización. Vuelve a previsualizar la suspensión."),
        entrada("SUSPENSION_FECHA_NO_COINCIDE", "La fecha confirmada no coincide con la fecha de vigencia calculada para las reservas actuales."),
        entrada("TURNO_YA_HABILITADO", "El turno ya está habilitado: solo se pueden habilitar turnos suspendidos."),
        entrada("HORARIO_INVERTIDO", "La hora de inicio debe ser anterior a la hora de fin."),
        entrada("CONSULTORIO_ID_OBLIGATORIO", "El identificador del consultorio es obligatorio."),
        entrada("TURNOS_VACIOS", "Indica al menos un turno."),
        entrada("DEMASIADOS_TURNOS", "Se pueden consultar hasta {maximo} turnos por vez."),
        entrada("AGENDA_DEMASIADOS_DIAS", "La agenda abarca como máximo {maximo} días."),
        entrada("PACIENTES_TURNO_NO_AUTORIZADO", "Solo médicos y funcionarios pueden consultar pacientes del turno."),
        entrada("FECHA_OBLIGATORIA", "La fecha es obligatoria."),
        entrada("PACIENTES_TURNO_OTRO_MEDICO", "Solo el médico asignado al turno puede consultar sus pacientes."),
        entrada("TURNO_DATOS_OBLIGATORIOS", "Todos los datos del turno son obligatorios."),
        entrada("TURNO_HORAS_INVALIDAS", "Las horas del turno deben caer en punto o y media (00 o 30 minutos)."),
        entrada("RANGO_RESERVAS_INVALIDO", "El rango de cantidad de reservas no es válido."),
        entrada("MEDICO_INEXISTENTE", "El médico seleccionado no existe."),
        entrada("MEDICO_INACTIVO", "El usuario seleccionado no es un médico activo."),
        entrada("PERFIL_DATOS_OBLIGATORIOS", "Los datos de perfil no pueden ser nulos."),
        entrada("PERFIL_AJENO", "Solo puedes editar tu propio perfil."),
        entrada("TELEFONO_LARGO", "El teléfono no puede superar los {maximo} caracteres."),
        entrada("DOMICILIO_LARGO", "El domicilio no puede superar los {maximo} caracteres."),
        entrada("PREFERENCIA_SOLO_PACIENTES", "La preferencia de notificaciones solo corresponde a pacientes."),
        entrada("REGISTRO_DATOS_OBLIGATORIOS", "Los datos de registro son obligatorios."),
        entrada("CEDULA_NO_EN_PADRON", "La cédula no corresponde a un paciente del padrón."),
        entrada("PRIVACIDAD_NO_ACEPTADA", "Para registrarte debes aceptar la política de privacidad."),
        entrada("PACIENTE_YA_REGISTRADO", "El paciente ya tiene una cuenta registrada."),
        entrada("CEDULA_O_CORREO_REGISTRADO", "La cédula o el correo ya tienen una cuenta registrada."),
        entrada("CEDULA_INVALIDA", "La cédula debe contener 7 u 8 dígitos."),
        entrada("CEDULA_INVALIDA", "La cédula debe contener 7 u 8 dígitos numéricos."),
        entrada("CORREO_INVALIDO", "El correo electrónico no es válido."),
        entrada("CORREO_INVALIDO", "El correo electrónico tiene un formato inválido."),
        entrada("CLAVE_OBLIGATORIA", "La contraseña es obligatoria."),
        entrada("CLAVE_CORTA", "La contraseña debe contener al menos 8 caracteres."),
        entrada("ALTA_DATOS_OBLIGATORIOS", "Los datos de alta son obligatorios."),
        entrada("PERFIL_OBLIGATORIO", "El perfil es obligatorio."),
        entrada("ALTA_PACIENTE_POR_PADRON", "El alta de pacientes se realiza por el padrón de pacientes."),
        entrada("NOMBRE_OBLIGATORIO", "El nombre es obligatorio."),
        entrada("APELLIDO_OBLIGATORIO", "El apellido es obligatorio."),
        entrada("CORREO_FUERA_DE_DOMINIO", "El correo debe pertenecer al dominio institucional {dominio}"),
        entrada("ESPECIALIDAD_OBLIGATORIA_MEDICO", "La especialidad es obligatoria para el perfil médico."),
        entrada("USUARIO_CEDULA_DUPLICADA", "Ya existe un usuario con la cédula indicada para ese perfil."),
        entrada("USUARIO_CORREO_DUPLICADO", "Ya existe un usuario con el correo indicado."),
        entrada("USUARIO_ID_OBLIGATORIO", "El ID de usuario es obligatorio."),
        entrada("USUARIO_INEXISTENTE", "El usuario no existe."),
        entrada("USUARIO_INEXISTENTE", "El usuario a dar de baja no existe."),
        entrada("PACIENTE_ACTIVACION_POR_SITIO", "Los pacientes no se activan por enlace: completan su registro desde el sitio."),
        entrada("CUENTA_YA_ACTIVA", "La cuenta ya está activa."),
        entrada("CUENTA_SIN_AUTENTICACION", "La cuenta no tiene usuario en el servicio de autenticación: debe darse de baja y volver a darse de alta."),
        entrada("BAJA_PROPIA", "No puedes darte de baja a ti mismo."),
        entrada("FOTO_OBLIGATORIA", "La foto de perfil es obligatoria y no puede estar vacía."),
        entrada("FOTO_PESADA", "La foto de perfil puede pesar hasta 2 MB."),
        entrada("FOTO_ILEGIBLE", "No se pudo leer la foto de perfil."),
        entrada("FOTO_FORMATO", "La foto de perfil debe ser una imagen JPG, PNG o WEBP válida."),
        entrada("FOTO_TIPO_NO_COINCIDE", "El tipo declarado de la foto no coincide con su contenido real.")
        // </entradas>
    );

    private static final Map<String, Entrada> EXACTAS = new LinkedHashMap<>();
    private static final List<Entrada> CON_MARCADORES = new ArrayList<>();

    static {
        for (Entrada entrada : ENTRADAS) {
            if (entrada.patron() == null) {
                EXACTAS.put(entrada.texto(), entrada);
            } else {
                CON_MARCADORES.add(entrada);
            }
        }
    }

    private CatalogoErrores() {
    }

    /** Busca el código del mensaje; vacío si el mensaje no está en el catálogo. */
    public static Optional<ErrorCodificado> codificar(String detalle) {
        if (detalle == null) {
            return Optional.empty();
        }
        Entrada exacta = EXACTAS.get(detalle);
        if (exacta != null) {
            return Optional.of(new ErrorCodificado(exacta.codigo(), Map.of()));
        }
        for (Entrada entrada : CON_MARCADORES) {
            Matcher coincidencia = entrada.patron().matcher(detalle);
            if (coincidencia.matches()) {
                Map<String, String> parametros = new LinkedHashMap<>();
                for (String marcador : entrada.marcadores()) {
                    parametros.put(marcador, coincidencia.group(marcador));
                }
                return Optional.of(new ErrorCodificado(entrada.codigo(), Map.copyOf(parametros)));
            }
        }
        return Optional.empty();
    }

    /**
     * Agrega {@code codigo} (y {@code parametros}, si hay datos variables) al
     * problema. Si el {@code detail} no está en el catálogo, usa el código de
     * la familia del error (el slug del {@code type} en mayúsculas).
     */
    public static void agregarCodigo(ProblemDetail problema, String slug) {
        Optional<ErrorCodificado> codificado = codificar(problema.getDetail());
        problema.setProperty("codigo", codificado.map(ErrorCodificado::codigo)
            .orElse(slug.toUpperCase(Locale.ROOT).replace('-', '_')));
        codificado.filter(error -> !error.parametros().isEmpty())
            .ifPresent(error -> problema.setProperty("parametros", error.parametros()));
    }

    /** Textos del catálogo, con sus marcadores (para los tests). */
    static List<String> textos() {
        return ENTRADAS.stream().map(Entrada::texto).toList();
    }

    private static Entrada entrada(String codigo, String texto) {
        List<String> marcadores = new ArrayList<>();
        StringBuilder expresion = new StringBuilder();
        Matcher marcador = MARCADOR.matcher(texto);
        int ultimo = 0;
        while (marcador.find()) {
            expresion.append(Pattern.quote(texto.substring(ultimo, marcador.start())));
            expresion.append("(?<").append(marcador.group(1)).append(">.*?)");
            marcadores.add(marcador.group(1));
            ultimo = marcador.end();
        }
        expresion.append(Pattern.quote(texto.substring(ultimo)));
        Pattern patron = marcadores.isEmpty() ? null : Pattern.compile(expresion.toString(), Pattern.DOTALL);
        return new Entrada(codigo, texto, patron, List.copyOf(marcadores));
    }
}
