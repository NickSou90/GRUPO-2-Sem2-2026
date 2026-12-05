package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AccesoHistoriaClinicaDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroAccesosHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.AccesoHistoriaClinica;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.RecursoHistoriaClinica;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.AccesoHistoriaClinicaRepository;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/**
 * Registro de lecturas de historias clínicas (V19): quién abrió la historia, los antecedentes o
 * el detalle de una consulta de un paciente, y los intentos denegados. La historia clínica es
 * reservada (Ley 18.335, art. 18); este registro permite investigar un acceso indebido y
 * mostrarle al paciente quién la consultó.
 *
 * <p><b>Cuándo se registra.</b> El controller llama a {@link #registrar} después de que el
 * servicio de historia clínica respondió (o negó) la lectura, fuera de su transacción de solo
 * lectura. Así el registro usa su propia transacción y nunca pide una segunda conexión mientras
 * la primera sigue tomada (el pool es chico).</p>
 *
 * <p><b>Qué no se registra.</b> Las lecturas del propio paciente sobre su historia: son sus
 * datos y no aportan nada a la trazabilidad.</p>
 *
 * <p><b>Si falla.</b> El controller atrapa el error de {@link #registrar} (incluido un fallo del
 * commit), lo informa en el log y responde la lectura igual, porque ya se resolvió.</p>
 */
@Service
public class RegistroAccesosHistoriaClinicaService {

    private static final Sort MAS_RECIENTES_PRIMERO = Sort.by(Sort.Direction.DESC, "fecha", "id");

    private final AccesoHistoriaClinicaRepository accesoRepository;
    private final ConsultaRepository consultaRepository;
    private final UsuarioRepository usuarioRepository;

    public RegistroAccesosHistoriaClinicaService(AccesoHistoriaClinicaRepository accesoRepository,
                                                 ConsultaRepository consultaRepository,
                                                 UsuarioRepository usuarioRepository) {
        this.accesoRepository = accesoRepository;
        this.consultaRepository = consultaRepository;
        this.usuarioRepository = usuarioRepository;
    }

    /**
     * Guarda una lectura (o un intento denegado) de la historia clínica de un paciente.
     *
     * @param pacienteId dueño de la historia; para {@link RecursoHistoriaClinica#CONSULTA} puede
     *                   ser {@code null} y se toma de la consulta (si existe)
     * @param consultaId solo para {@link RecursoHistoriaClinica#CONSULTA}
     * @param permitido  {@code false} si el sistema negó la lectura
     */
    @Transactional
    public void registrar(SesionDTO sesion, RecursoHistoriaClinica recurso, Long pacienteId, Long consultaId,
                          boolean permitido) {
        if (sesion == null || sesion.perfil() == null || sesion.perfil() == Perfil.PACIENTE || recurso == null) {
            return;
        }
        if (recurso == RecursoHistoriaClinica.CONSULTA && consultaId == null) {
            return;
        }
        Long paciente = pacienteId;
        if (paciente == null && recurso == RecursoHistoriaClinica.CONSULTA) {
            paciente = consultaRepository.findById(consultaId)
                    .map(consulta -> consulta.getReserva().getPaciente().getId())
                    .orElse(null);
        }
        if (paciente == null && recurso != RecursoHistoriaClinica.CONSULTA) {
            return;
        }
        AccesoHistoriaClinica acceso = new AccesoHistoriaClinica();
        acceso.setUsuarioId(Long.valueOf(sesion.usuarioId()));
        acceso.setPerfil(sesion.perfil());
        acceso.setPacienteId(paciente);
        acceso.setRecurso(recurso);
        acceso.setConsultaId(recurso == RecursoHistoriaClinica.CONSULTA ? consultaId : null);
        acceso.setPermitido(permitido);
        accesoRepository.save(acceso);
    }

    /**
     * Accesos para el administrador, lo más reciente primero.
     *
     * @throws DatosInvalidosException ids no positivos o {@code desde} posterior a {@code hasta}
     */
    @Transactional(readOnly = true)
    public Page<AccesoHistoriaClinicaDTO> listar(FiltroAccesosHistoriaClinica filtro, Pageable pageable) {
        return listar(filtro, null, pageable);
    }

    /**
     * Igual que {@link #listar(FiltroAccesosHistoriaClinica, Pageable)}, filtrando además por la
     * cédula del paciente (lo que el administrador conoce; el id es interno). Una cédula que no
     * está en el padrón, o que no coincide con {@code pacienteId}, devuelve una página vacía.
     *
     * @throws DatosInvalidosException además, si la cédula no tiene 7 u 8 dígitos
     */
    @Transactional(readOnly = true)
    public Page<AccesoHistoriaClinicaDTO> listar(FiltroAccesosHistoriaClinica filtro, String pacienteCi,
                                                 Pageable pageable) {
        FiltroAccesosHistoriaClinica criterios = filtro == null
                ? new FiltroAccesosHistoriaClinica(null, null, null, null, null) : filtro;
        validar(criterios);
        Pageable orden = ordenado(pageable);
        String cedula = pacienteCi == null ? "" : pacienteCi.trim();
        if (!cedula.isEmpty()) {
            if (!cedula.matches("\\d{7,8}")) {
                throw new DatosInvalidosException("La cédula debe contener 7 u 8 dígitos.");
            }
            Long pacienteId = usuarioRepository.buscarPacientePorCi(cedula).map(Paciente::getId).orElse(null);
            if (pacienteId == null || (criterios.pacienteId() != null && !criterios.pacienteId().equals(pacienteId))) {
                return Page.empty(orden);
            }
            criterios = new FiltroAccesosHistoriaClinica(pacienteId, criterios.usuarioId(), criterios.permitido(),
                    criterios.desde(), criterios.hasta());
        }
        return conNombres(accesoRepository.buscar(criterios, orden));
    }

    /**
     * Quién consultó la historia clínica del paciente autenticado: solo los accesos concedidos
     * (los intentos denegados no llegaron a ver nada y son materia del administrador).
     */
    @Transactional(readOnly = true)
    public Page<AccesoHistoriaClinicaDTO> listarDelPaciente(SesionDTO sesion, Pageable pageable) {
        Paciente paciente = PacienteDeSesion.resolver(sesion, usuarioRepository,
                "ver quién consultó su historia clínica");
        FiltroAccesosHistoriaClinica criterios =
                new FiltroAccesosHistoriaClinica(paciente.getId(), null, true, null, null);
        return conNombres(accesoRepository.buscar(criterios, ordenado(pageable)));
    }

    private static void validar(FiltroAccesosHistoriaClinica filtro) {
        if (filtro.pacienteId() != null && filtro.pacienteId() <= 0) {
            throw new DatosInvalidosException("El paciente debe ser un id positivo.");
        }
        if (filtro.usuarioId() != null && filtro.usuarioId() <= 0) {
            throw new DatosInvalidosException("El usuario debe ser un id positivo.");
        }
        if (filtro.desde() != null && filtro.hasta() != null && filtro.desde().isAfter(filtro.hasta())) {
            throw new DatosInvalidosException("La fecha 'desde' no puede ser posterior a 'hasta'.");
        }
    }

    private static Pageable ordenado(Pageable pageable) {
        Pageable base = pageable == null ? PageRequest.of(0, 20) : pageable;
        return PageRequest.of(base.getPageNumber(), base.getPageSize(), MAS_RECIENTES_PRIMERO);
    }

    /** Resuelve los nombres de quien leyó y del paciente de toda la página en una sola consulta. */
    private Page<AccesoHistoriaClinicaDTO> conNombres(Page<AccesoHistoriaClinica> pagina) {
        Set<Long> ids = pagina.getContent().stream()
                .flatMap(acceso -> Stream.of(acceso.getUsuarioId(), acceso.getPacienteId()))
                .filter(Objects::nonNull)
                .collect(Collectors.toSet());
        Map<Long, Usuario> usuarios = ids.isEmpty() ? Map.of() : usuarioRepository.findAllById(ids).stream()
                .collect(Collectors.toMap(Usuario::getId, Function.identity()));
        return pagina.map(acceso -> {
            Usuario lector = usuarios.get(acceso.getUsuarioId());
            Usuario paciente = acceso.getPacienteId() == null ? null : usuarios.get(acceso.getPacienteId());
            return new AccesoHistoriaClinicaDTO(
                    acceso.getId(), acceso.getFecha(),
                    acceso.getUsuarioId(), nombreDe(lector), acceso.getPerfil(),
                    acceso.getPacienteId(), nombreDe(paciente), paciente == null ? null : paciente.getDni(),
                    acceso.getRecurso(), acceso.getConsultaId(), acceso.isPermitido());
        });
    }

    private static String nombreDe(Usuario usuario) {
        return usuario == null ? null : (usuario.getNombre() + " " + usuario.getApellido()).trim();
    }
}
