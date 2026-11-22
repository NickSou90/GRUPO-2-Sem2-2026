package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AuditoriaDTO;
import com.grupo2_sem2_2026.medisync.dto.AuditoriaFiltro;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.repository.AuditoriaRepository;
import com.grupo2_sem2_2026.medisync.repository.ReferenciasAuditoriaRepository;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.regex.Pattern;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Consulta del registro de auditoría (V5) por el administrador: quién hizo cada INSERT, UPDATE
 * y DELETE sobre las tablas de negocio. Solo lectura: el registro lo escribe el trigger de la
 * base y esta consulta no establece actor.
 */
@Service
public class AuditoriaService {

    /** Nombre de tabla de PostgreSQL en minúsculas (los de V1 a V5 lo cumplen). */
    private static final Pattern NOMBRE_TABLA = Pattern.compile("[a-z_][a-z0-9_]{0,62}");

    /** Tope del texto de búsqueda del actor (nombre, apellido o cédula). */
    private static final int LARGO_MAXIMO_USUARIO = 100;

    private final AuditoriaRepository auditoriaRepository;
    private final ReferenciasAuditoriaRepository referenciasRepository;
    private final SupabaseStorageIntegration storage;

    public AuditoriaService(AuditoriaRepository auditoriaRepository,
                            ReferenciasAuditoriaRepository referenciasRepository,
                            SupabaseStorageIntegration storage) {
        this.auditoriaRepository = auditoriaRepository;
        this.referenciasRepository = referenciasRepository;
        this.storage = storage;
    }

    /**
     * Registros de auditoría que cumplen el filtro, paginados.
     *
     * @throws DatosInvalidosException tabla con formato inválido, {@code filaId} sin tabla,
     *                                 {@code usuarioId} o {@code filaId} no positivos, o
     *                                 {@code desde} posterior a {@code hasta}
     */
    @Transactional(readOnly = true)
    public Page<AuditoriaDTO> listarAuditoria(AuditoriaFiltro filtro, Pageable pageable) {
        AuditoriaFiltro consulta = validar(filtro == null
                ? new AuditoriaFiltro(null, null, null, null, null, null, null, null) : filtro);
        Page<AuditoriaDTO> pagina =
                auditoriaRepository.buscar(consulta, pageable != null ? pageable : PageRequest.of(0, 20));
        return conFotos(conDetalle(pagina));
    }

    /**
     * Agrega a cada registro sobre qué se actuó y los nombres de las filas de sus campos,
     * resolviendo los nombres de toda la página de una vez.
     */
    private Page<AuditoriaDTO> conDetalle(Page<AuditoriaDTO> pagina) {
        Map<String, Set<Long>> ids = DetalleAuditoria.idsAResolver(pagina.getContent());
        Map<String, String> etiquetas = ids.isEmpty() ? Map.of() : referenciasRepository.etiquetas(ids);
        Map<String, String> resueltas = etiquetas == null ? Map.of() : etiquetas;
        return pagina.map(registro -> DetalleAuditoria.completar(registro, resueltas));
    }

    /**
     * Firma en una sola llamada las fotos de los autores de la página. Si Storage falla, la
     * página sale igual, sin fotos (el cliente muestra las iniciales).
     */
    private Page<AuditoriaDTO> conFotos(Page<AuditoriaDTO> pagina) {
        List<String> rutas = pagina.getContent().stream()
                .map(AuditoriaDTO::actorRutaFoto)
                .filter(Objects::nonNull)
                .distinct()
                .toList();
        if (rutas.isEmpty()) {
            return pagina;
        }
        Map<String, String> firmadas =
                storage.urlsFirmadasFotoPerfil(rutas, FotoPerfilService.VIGENCIA_URL_SEGUNDOS);
        Map<String, String> urls = firmadas == null ? Map.of() : firmadas;
        return pagina.map(registro -> registro.actorRutaFoto() == null
                ? registro : registro.conUrlFoto(urls.get(registro.actorRutaFoto())));
    }

    private static AuditoriaFiltro validar(AuditoriaFiltro filtro) {
        String tabla = filtro.tabla() == null || filtro.tabla().isBlank()
                ? null : filtro.tabla().trim().toLowerCase(Locale.ROOT);
        if (tabla != null && !NOMBRE_TABLA.matcher(tabla).matches()) {
            throw new DatosInvalidosException("La tabla debe ser un nombre en minúsculas, como usuario o reserva_orden.");
        }
        if (filtro.filaId() != null && tabla == null) {
            throw new DatosInvalidosException("Para filtrar por fila hay que indicar la tabla.");
        }
        if (filtro.usuarioId() != null && filtro.usuarioId() <= 0) {
            throw new DatosInvalidosException("El usuario debe ser un id positivo.");
        }
        if (filtro.filaId() != null && filtro.filaId() <= 0) {
            throw new DatosInvalidosException("La fila debe ser un id positivo.");
        }
        if (filtro.desde() != null && filtro.hasta() != null && filtro.desde().isAfter(filtro.hasta())) {
            throw new DatosInvalidosException("La fecha desde no puede ser posterior a la fecha hasta.");
        }
        String usuario = filtro.usuario() == null || filtro.usuario().isBlank()
                ? null : filtro.usuario().trim();
        if (usuario != null && usuario.length() > LARGO_MAXIMO_USUARIO) {
            throw new DatosInvalidosException(
                    "La búsqueda de usuario admite hasta " + LARGO_MAXIMO_USUARIO + " caracteres.");
        }
        return new AuditoriaFiltro(tabla, filtro.operacion(), filtro.usuarioId(), filtro.tipoActor(),
                filtro.filaId(), filtro.desde(), filtro.hasta(), filtro.orden(), usuario, filtro.perfil());
    }
}
