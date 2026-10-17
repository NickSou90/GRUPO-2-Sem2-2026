package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AltaConsultorioRequest;
import com.grupo2_sem2_2026.medisync.dto.AltaEspecialidadRequest;
import com.grupo2_sem2_2026.medisync.dto.AltaPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioFiltro;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadFiltro;
import com.grupo2_sem2_2026.medisync.dto.PacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.exception.ArchivoInvalidoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultorioDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadDuplicadaException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PacienteDuplicadoException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

/**
 * Datos base del sistema (RF-25 a RF-31): especialidades médicas, pacientes del
 * padrón y consultorios. Las altas masivas delegan en CsvImportService (CU 3.6).
 * Cubre además la parte de especialidades de RF-18.
 */
@Service
public class CatalogoService {

    /**
     * RF-25 — CU 3.1 Alta de Especialidad, individual (crítico).
     *
     * @throws EspecialidadDuplicadaException Flujo Alt. B — ya existe con ese nombre
     */
    public EspecialidadDTO darAltaEspecialidad(AltaEspecialidadRequest request)
            throws DatosInvalidosException, EspecialidadDuplicadaException {
        throw new UnsupportedOperationException("Sprint 1 — CU 3.1 Alta de Especialidades (RF-25)");
    }

    /**
     * RF-25 — CU 3.6 alta masiva por CSV: reporte con filas dadas de alta y
     * motivos de rechazo.
     *
     * @throws ArchivoInvalidoException Flujo Alt. A — no es CSV, vacío o encabezado incorrecto
     */
    public ReporteImportacionDTO importarEspecialidadesCsv(MultipartFile archivoCsv)
            throws ArchivoInvalidoException {
        throw new UnsupportedOperationException("Sprint 1 — CU 3.6 Importación Masiva CSV (RF-25)");
    }

    /**
     * RF-29 — CU 3.5 Configurar pase previo de una especialidad (crítico):
     * aplica solo a reservas nuevas; no afecta las ya realizadas.
     */
    public EspecialidadDTO configurarPasePrevio(Long especialidadId, boolean requierePase)
            throws EspecialidadInexistenteException {
        throw new UnsupportedOperationException("Sprint 1 — CU 3.5 Configurar Pase Previo (RF-29)");
    }

    /** RF-30 + RF-18 (parte 2) — Listado de especialidades con filtro por nombre
     *  e indicación de pase, con ordenamiento y paginación. */
    public Page<EspecialidadDTO> listarEspecialidades(EspecialidadFiltro filtro, Pageable pageable) {
        throw new UnsupportedOperationException("Sprint 1 — RF-30 / RF-18");
    }

    /**
     * RF-26 — CU 3.2 Alta de Paciente, individual (crítico, sprint 2): registra
     * en el padrón y crea su historia clínica vacía; no crea cuenta de acceso
     * (el paciente se registra luego, RF-07).
     */
    public PacienteDTO darAltaPaciente(AltaPacienteRequest request)
            throws DatosInvalidosException, PacienteDuplicadoException {
        throw new UnsupportedOperationException("Sprint 2 — CU 3.2 Alta de Paciente (RF-26)");
    }

    /**
     * RF-26 — CU 3.6 alta masiva por CSV.
     *
     * @throws ArchivoInvalidoException Flujo Alt. A — no es CSV, vacío o encabezado incorrecto
     */
    public ReporteImportacionDTO importarPacientesCsv(MultipartFile archivoCsv)
            throws ArchivoInvalidoException {
        throw new UnsupportedOperationException("Sprint 1 — CU 3.6 Importación Masiva CSV (RF-26)");
    }

    /**
     * RF-28 — CU 3.4 Alta de Consultorio, individual (crítico).
     *
     * @throws ConsultorioDuplicadoException Flujo Alt. B — mismo número
     */
    public ConsultorioDTO darAltaConsultorio(AltaConsultorioRequest request)
            throws DatosInvalidosException, ConsultorioDuplicadoException {
        throw new UnsupportedOperationException("Sprint 1 — CU 3.4 Alta de Consultorios (RF-28)");
    }

    /**
     * RF-28 — CU 3.6 alta masiva por CSV.
     *
     * @throws ArchivoInvalidoException Flujo Alt. A — no es CSV, vacío o encabezado incorrecto
     */
    public ReporteImportacionDTO importarConsultoriosCsv(MultipartFile archivoCsv)
            throws ArchivoInvalidoException {
        throw new UnsupportedOperationException("Sprint 1 — CU 3.6 Importación Masiva CSV (RF-28)");
    }

    /** RF-31 — Listado de consultorios con filtros por piso, ID y número. */
    public Page<ConsultorioDTO> listarConsultorios(ConsultorioFiltro filtro, Pageable pageable) {
        throw new UnsupportedOperationException("Sprint 1 — RF-31");
    }
}
