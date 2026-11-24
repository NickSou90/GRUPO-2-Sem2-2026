package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.PaseDeConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.PaseSolicitadoRequest;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PaseFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.VigenciaPaseInvalidaException;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Pase;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * Otorga los pases que el médico agrega a una consulta (CU 5.1 al registrarla y CU 5.2
 * después). Un pase a la especialidad de la consulta es una renovación; a otra, una
 * derivación. Debe correr dentro de la transacción de quien lo llama.
 */
@Component
public class OtorgadorDePases {

    /** RN-01: vigencia mínima y máxima de un pase, en meses. */
    public static final int VIGENCIA_MINIMA_PASE_MESES = 1;
    public static final int VIGENCIA_MAXIMA_PASE_MESES = 12;

    /** Días desde la consulta en los que el médico todavía puede otorgar pases a partir de ella. */
    public static final int DIAS_PARA_OTORGAR_PASES = 7;

    /** ¿La consulta del día {@code fecha} todavía admite pases {@code hoy}? */
    public static boolean admitePases(LocalDate fecha, LocalDate hoy) {
        return fecha != null && !fecha.isBefore(hoy.minusDays(DIAS_PARA_OTORGAR_PASES));
    }

    private final PaseRepository paseRepository;
    private final EspecialidadRepository especialidadRepository;
    private final NotificacionService notificacionService;

    public OtorgadorDePases(PaseRepository paseRepository, EspecialidadRepository especialidadRepository,
                            NotificacionService notificacionService) {
        this.paseRepository = paseRepository;
        this.especialidadRepository = especialidadRepository;
        this.notificacionService = notificacionService;
    }

    /**
     * Valida todos los pedidos y recién después otorga los pases, anclados a {@code consulta}
     * (si alguno es inválido no se guarda ninguno). Si el paciente ya tiene un pase habilitado y
     * vigente para la especialidad, se renueva ese (nuevo vencimiento y pasa a esta consulta) en lugar
     * de crear un segundo. Avisa al paciente de cada pase.
     *
     * @throws PaseFueraDePlazoException     la consulta es de hace más de {@value #DIAS_PARA_OTORGAR_PASES} días
     * @throws DatosInvalidosException       falta la especialidad, no existe, no requiere pase o se repite
     * @throws VigenciaPaseInvalidaException RN-01 — vigencia ausente o fuera de 1 a 12 meses
     */
    public List<Pase> otorgar(Consulta consulta, Paciente paciente, List<PaseSolicitadoRequest> pedidos,
                              LocalDate hoy) {
        if (!admitePases(consulta.getReserva().getFecha(), hoy)) {
            throw new PaseFueraDePlazoException("Solo se pueden otorgar pases hasta "
                    + DIAS_PARA_OTORGAR_PASES + " días después de la consulta.");
        }
        List<Especialidad> especialidades = new ArrayList<>();
        List<LocalDate> vencimientos = new ArrayList<>();
        Set<Long> vistas = new HashSet<>();
        for (PaseSolicitadoRequest pedido : pedidos) {
            if (pedido == null || pedido.especialidadId() == null) {
                throw new DatosInvalidosException("Indique la especialidad de cada pase.");
            }
            Especialidad especialidad = especialidadRepository.findById(pedido.especialidadId())
                    .orElseThrow(() -> new DatosInvalidosException("La especialidad indicada no existe."));
            if (!especialidad.isRequierePase()) {
                throw new DatosInvalidosException(
                        "La especialidad " + especialidad.getNombre() + " no requiere pase.");
            }
            if (!vistas.add(especialidad.getId())) {
                throw new DatosInvalidosException(
                        "Hay más de un pase para la especialidad " + especialidad.getNombre() + ".");
            }
            vencimientos.add(calcularVencimiento(pedido.mesesVigencia(), hoy));
            especialidades.add(especialidad);
        }

        List<Pase> otorgados = new ArrayList<>();
        for (int i = 0; i < pedidos.size(); i++) {
            Especialidad especialidad = especialidades.get(i);
            Pase pase = paseRepository.buscarPaseHabilitado(paciente.getId(), especialidad.getId(), hoy)
                    .orElseGet(() -> {
                        Pase nuevo = new Pase();
                        nuevo.setPaciente(paciente);
                        nuevo.setEspecialidad(especialidad);
                        nuevo.setEstado(EstadoPase.HABILITADO);
                        return nuevo;
                    });
            pase.setConsulta(consulta);
            pase.setFechaValidez(vencimientos.get(i));
            Pase guardado = paseRepository.save(pase);
            notificacionService.notificarPaseOtorgado(paciente.getId(), guardado.getId());
            otorgados.add(guardado);
        }
        return otorgados;
    }

    /**
     * RN-01: la vigencia es obligatoria y va de {@value #VIGENCIA_MINIMA_PASE_MESES} a
     * {@value #VIGENCIA_MAXIMA_PASE_MESES} meses; el pase vence {@code hoy} más esos meses
     * (si el día no existe en el mes de destino, el último día de ese mes).
     */
    public static LocalDate calcularVencimiento(Integer mesesVigencia, LocalDate hoy) {
        if (mesesVigencia == null) {
            throw new VigenciaPaseInvalidaException("La vigencia del pase es obligatoria.");
        }
        if (mesesVigencia < VIGENCIA_MINIMA_PASE_MESES || mesesVigencia > VIGENCIA_MAXIMA_PASE_MESES) {
            throw new VigenciaPaseInvalidaException("La vigencia del pase debe ser de "
                    + VIGENCIA_MINIMA_PASE_MESES + " a " + VIGENCIA_MAXIMA_PASE_MESES + " meses.");
        }
        return hoy.plusMonths(mesesVigencia);
    }

    /** El pase tal como lo ve el médico en la consulta que lo originó. */
    static PaseDeConsultaDTO convertir(Pase pase, Consulta consulta) {
        Especialidad especialidad = pase.getEspecialidad();
        Long especialidadConsulta = consulta.getReserva().getTurno().getEspecialidad().getId();
        return new PaseDeConsultaDTO(
                pase.getId(),
                new EspecialidadDTO(especialidad.getId(), especialidad.getNombre(),
                        especialidad.getDescripcion(), especialidad.isRequierePase()),
                pase.getFechaValidez(),
                pase.getEstado(),
                especialidad.getId().equals(especialidadConsulta)
                        ? PaseDeConsultaDTO.Tipo.RENOVACION
                        : PaseDeConsultaDTO.Tipo.DERIVACION
        );
    }
}
