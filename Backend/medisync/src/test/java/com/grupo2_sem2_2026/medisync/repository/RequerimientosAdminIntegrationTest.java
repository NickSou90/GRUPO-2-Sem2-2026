package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.dto.ConsultorioFiltro;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadFiltro;
import com.grupo2_sem2_2026.medisync.dto.ModificacionTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.ReservasMesDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioFiltro;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.SolapamientoTurnoException;
import com.grupo2_sem2_2026.medisync.exception.TurnoNoSuspendidoException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioInexistenteException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Genero;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TipoBaja;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.service.CatalogoService;
import com.grupo2_sem2_2026.medisync.service.CsvImportService;
import com.grupo2_sem2_2026.medisync.service.EnlacesFront;
import com.grupo2_sem2_2026.medisync.service.EstadisticasService;
import com.grupo2_sem2_2026.medisync.service.NotificacionService;
import com.grupo2_sem2_2026.medisync.service.ProcesadorConsultoriosCsv;
import com.grupo2_sem2_2026.medisync.service.ProcesadorEspecialidadesCsv;
import com.grupo2_sem2_2026.medisync.service.ProcesadorPacientesCsv;
import com.grupo2_sem2_2026.medisync.service.ProcesadorUsuariosCsv;
import com.grupo2_sem2_2026.medisync.service.TurnoService;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageRequest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.data.domain.Sort;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.HashSet;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * RF-22, RF-24, RF-30, RF-31, RF-32, RF-33 y RF-34 contra la base real (Supabase de pruebas).
 * Cada test corre en una transacción que se revierte al terminar, así que no deja datos.
 * Se habilita con {@code MEDISYNC_DB_INTEGRATION=true}.
 */
@DataJpaTest(properties = "spring.jpa.hibernate.ddl-auto=validate")
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@EnabledIfEnvironmentVariable(named = "MEDISYNC_DB_INTEGRATION", matches = "true")
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS) // libera el pool: Supabase limita las conexiones
@Import({TurnoService.class, CatalogoService.class, UsuarioService.class, EstadisticasService.class, EnlacesFront.class})
class RequerimientosAdminIntegrationTest {

    // año lejano para que el conteo de reservas por mes no se mezcle con datos reales
    private static final int ANIO = 2090;

    @Autowired private TurnoService turnoService;
    @Autowired private CatalogoService catalogoService;
    @Autowired private UsuarioService usuarioService;
    @Autowired private EstadisticasService estadisticasService;
    @Autowired private TurnoRepository turnoRepository;
    @Autowired private UsuarioRepository usuarioRepository;
    @Autowired private ConsultorioRepository consultorioRepository;
    @Autowired private EspecialidadRepository especialidadRepository;
    @Autowired private ReservaRepository reservaRepository;
    @Autowired private JdbcTemplate jdbc;

    @MockitoBean private SupabaseAuthIntegration supabaseAuthIntegration;
    @MockitoBean private SupabaseStorageIntegration supabaseStorageIntegration;
    @MockitoBean private NotificacionService notificacionService;
    @MockitoBean private CsvImportService csvImportService;
    @MockitoBean private ProcesadorUsuariosCsv procesadorUsuariosCsv;
    @MockitoBean private ProcesadorEspecialidadesCsv procesadorEspecialidadesCsv;
    @MockitoBean private ProcesadorPacientesCsv procesadorPacientesCsv;
    @MockitoBean private ProcesadorConsultoriosCsv procesadorConsultoriosCsv;

    @BeforeEach
    void actorDeFixture() {
        // la auditoría (V5) rechaza escrituras sin actor: los datos de prueba son del sistema
        jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
    }

    @Test
    void rf22HabilitarTurnoSuspendidoConYSinCambios() {
        Datos d = datos();
        SesionDTO funcionario = sesion(d.funcionario.getId(), Perfil.FUNCIONARIO);
        TurnoSemanal turno = turno(d, d.medico, d.consultorio, DiaSemana.LUNES, 9, 12, EstadoTurno.SUSPENDIDO_PERMANENTE);

        // habilitar sin cambios conserva día y franja
        var sinCambios = turnoService.habilitarTurno(funcionario, turno.getId(), null);
        assertEquals(EstadoTurno.HABILITADO, sinCambios.estado());
        assertEquals(DiaSemana.LUNES, sinCambios.diaSemana());

        // ya habilitado: no se puede habilitar de nuevo
        assertThrows(TurnoNoSuspendidoException.class,
                () -> turnoService.habilitarTurno(funcionario, turno.getId(), null));

        // suspendido otra vez, se habilita cambiando día y franja
        turno.setEstadoTurno(EstadoTurno.SUSPENDIDO_TEMPORAL);
        turno.setFechaSuspension(LocalDate.now().plusDays(7));
        turnoRepository.saveAndFlush(turno);
        var cambiado = turnoService.habilitarTurno(funcionario, turno.getId(),
                new ModificacionTurnoRequest(DiaSemana.JUEVES, LocalTime.of(14, 0), LocalTime.of(17, 0)));
        assertEquals(EstadoTurno.HABILITADO, cambiado.estado());
        assertEquals(DiaSemana.JUEVES, cambiado.diaSemana());
        assertEquals(LocalTime.of(14, 0), cambiado.horaInicio());
        assertEquals(null, turnoRepository.findById(turno.getId()).orElseThrow().getFechaSuspension());

        // franja inválida
        turno.setEstadoTurno(EstadoTurno.SUSPENDIDO_TEMPORAL);
        turnoRepository.saveAndFlush(turno);
        assertThrows(DatosInvalidosException.class, () -> turnoService.habilitarTurno(funcionario, turno.getId(),
                new ModificacionTurnoRequest(null, LocalTime.of(18, 0), LocalTime.of(17, 0))));
    }

    @Test
    void rf22HabilitarConSolapamientoSeRechaza() {
        Datos d = datos();
        SesionDTO funcionario = sesion(d.funcionario.getId(), Perfil.FUNCIONARIO);
        turno(d, d.otroMedico, d.consultorio, DiaSemana.MARTES, 9, 12, EstadoTurno.HABILITADO);
        TurnoSemanal suspendido = turno(d, d.medico, d.consultorio, DiaSemana.LUNES, 9, 12, EstadoTurno.SUSPENDIDO_TEMPORAL);

        assertThrows(SolapamientoTurnoException.class, () -> turnoService.habilitarTurno(funcionario,
                suspendido.getId(), new ModificacionTurnoRequest(DiaSemana.MARTES, LocalTime.of(10, 0), LocalTime.of(11, 0))));
        assertEquals(EstadoTurno.SUSPENDIDO_TEMPORAL,
                turnoRepository.findById(suspendido.getId()).orElseThrow().getEstadoTurno());
    }

    @Test
    void rf24FiltraTurnosPorConsultorio() {
        Datos d = datos();
        turno(d, d.medico, d.consultorio, DiaSemana.LUNES, 9, 12, EstadoTurno.HABILITADO);
        turno(d, d.medico, d.consultorio, DiaSemana.MARTES, 9, 12, EstadoTurno.HABILITADO);
        turno(d, d.otroMedico, d.otroConsultorio, DiaSemana.LUNES, 9, 12, EstadoTurno.HABILITADO);
        SesionDTO funcionario = sesion(d.funcionario.getId(), Perfil.FUNCIONARIO);

        var pagina = turnoService.listarTurnosPorConsultorio(funcionario, d.consultorio.getId(), null,
                PageRequest.of(0, 10, Sort.by("dia")));
        assertEquals(2, pagina.getTotalElements());
        assertTrue(pagina.getContent().stream().allMatch(t -> t.consultorioId().equals(d.consultorio.getId())));
        assertTrue(turnoService.listarTurnosPorConsultorio(funcionario, -1L, null, PageRequest.of(0, 10)).isEmpty());
    }

    @Test
    void rf30FiltraYOrdenaEspecialidades() {
        String clave = "rf30-" + UUID.randomUUID();
        especialidad(clave + "-b", true);
        especialidad(clave + "-a", false);
        especialidad(clave + "-c", true);

        var asc = catalogoService.listarEspecialidades(new EspecialidadFiltro(clave, null, DireccionOrden.ASC), PageRequest.of(0, 10));
        assertEquals(List.of(clave + "-a", clave + "-b", clave + "-c"), asc.map(e -> e.nombre()).getContent());
        var desc = catalogoService.listarEspecialidades(new EspecialidadFiltro(clave.toUpperCase(), null, DireccionOrden.DESC), PageRequest.of(0, 10));
        assertEquals(List.of(clave + "-c", clave + "-b", clave + "-a"), desc.map(e -> e.nombre()).getContent());
        var conPase = catalogoService.listarEspecialidades(new EspecialidadFiltro(clave, true, null), PageRequest.of(0, 1));
        assertEquals(2, conPase.getTotalElements());
        assertEquals(1, conPase.getContent().size());
        assertEquals(1, catalogoService.listarEspecialidades(new EspecialidadFiltro(clave, false, null), PageRequest.of(0, 10)).getTotalElements());
    }

    @Test
    void rf30SinNingunFiltroListaTodasSinError() {
        especialidad("rf30-sin-filtro-" + UUID.randomUUID(), false);

        var todas = catalogoService.listarEspecialidades(new EspecialidadFiltro(null, null, null), PageRequest.of(0, 5));
        var vacias = catalogoService.listarEspecialidades(new EspecialidadFiltro("  ", null, DireccionOrden.DESC), PageRequest.of(0, 5));

        assertTrue(todas.getTotalElements() >= 1);
        assertEquals(todas.getTotalElements(), vacias.getTotalElements());
    }

    @Test
    void rf31FiltraYOrdenaConsultorios() {
        int base = 500_000 + Math.floorMod(UUID.randomUUID().hashCode(), 400_000);
        Consultorio a = consultorio(base, 88);
        consultorio(base + 1, 88);
        consultorio(base + 2, 89);

        var piso = catalogoService.listarConsultorios(new ConsultorioFiltro(88, null, null, DireccionOrden.DESC), PageRequest.of(0, 10));
        assertEquals(2, piso.getTotalElements());
        assertEquals(base + 1, piso.getContent().get(0).numero());
        assertEquals(1, catalogoService.listarConsultorios(new ConsultorioFiltro(null, base + 2, null, null), PageRequest.of(0, 10)).getTotalElements());
        assertEquals(1, catalogoService.listarConsultorios(new ConsultorioFiltro(null, null, a.getId(), null), PageRequest.of(0, 10)).getTotalElements());
        // un sort inventado por el cliente no debe romper la consulta
        var conSortInvalido = catalogoService.listarConsultorios(new ConsultorioFiltro(88, null, null, null),
                PageRequest.of(0, 10, Sort.by("noExiste")));
        assertEquals(2, conSortInvalido.getTotalElements());
    }

    @Test
    void rf32CuentaReservasPorMesSinContarCanceladas() {
        Datos d = datos();
        TurnoSemanal turno = turno(d, d.medico, d.consultorio, DiaSemana.LUNES, 9, 12, EstadoTurno.HABILITADO);
        reserva(d, turno, LocalDate.of(ANIO, 3, 2), 1, EstadoReserva.RESERVADO);
        reserva(d, turno, LocalDate.of(ANIO, 3, 9), 1, EstadoReserva.RESERVADO);
        reserva(d, turno, LocalDate.of(ANIO, 3, 16), 1, EstadoReserva.CANCELADO);
        reserva(d, turno, LocalDate.of(ANIO, 12, 31), 1, EstadoReserva.RESERVADO);
        reserva(d, turno, LocalDate.of(ANIO + 1, 1, 1), 1, EstadoReserva.RESERVADO); // otro año
        reserva(d, turno, LocalDate.of(ANIO - 1, 12, 31), 1, EstadoReserva.RESERVADO); // otro año

        List<ReservasMesDTO> meses = estadisticasService.reservasPorMes(ANIO);

        assertEquals(12, meses.size());
        assertEquals(0, meses.get(0).cantidadReservas());
        assertEquals(2, meses.get(2).cantidadReservas());
        assertEquals(1, meses.get(11).cantidadReservas());
        assertEquals(3, meses.stream().mapToLong(ReservasMesDTO::cantidadReservas).sum());
    }

    @Test
    void rf33FiltraYOrdenaUsuarios() {
        String clave = "Zrf33" + UUID.randomUUID().toString().substring(0, 8);
        Funcionario f1 = usuario(new Funcionario(), clave + "A", "Alfa", "FEMENINO");
        usuario(new Funcionario(), clave + "B", "Beta", "MASCULINO");
        Paciente p = new Paciente();
        p.setRegistrado(true);
        usuario(p, clave + "C", "Gamma", "FEMENINO");

        var asc = usuarioService.listarUsuarios(new UsuarioFiltro(clave.toLowerCase(), null, null, null, null, DireccionOrden.ASC), PageRequest.of(0, 10));
        assertEquals(List.of(clave + "A", clave + "B", clave + "C"), asc.map(u -> u.apellido()).getContent());
        var desc = usuarioService.listarUsuarios(new UsuarioFiltro(clave, null, null, null, null, DireccionOrden.DESC), PageRequest.of(0, 10));
        assertEquals(clave + "C", desc.getContent().get(0).apellido());
        assertEquals(2, usuarioService.listarUsuarios(new UsuarioFiltro(clave, null, null, Genero.FEMENINO, null, null), PageRequest.of(0, 10)).getTotalElements());
        assertEquals(1, usuarioService.listarUsuarios(new UsuarioFiltro(clave, null, null, null, Perfil.PACIENTE, null), PageRequest.of(0, 10)).getTotalElements());
        assertEquals(1, usuarioService.listarUsuarios(new UsuarioFiltro(null, f1.getDni(), null, null, null, null), PageRequest.of(0, 10)).getTotalElements());
        // correo: parcial y sin distinguir mayúsculas
        String fragmentoCorreo = f1.getCorreo().substring(10, 30).toUpperCase();
        var porCorreo = usuarioService.listarUsuarios(new UsuarioFiltro(null, null, fragmentoCorreo, null, null, null), PageRequest.of(0, 10));
        assertEquals(List.of(f1.getId()), porCorreo.map(u -> u.id()).getContent());
        assertEquals(f1.getCorreo(), porCorreo.getContent().get(0).email());
        // sort inventado por el cliente: no rompe
        assertEquals(3, usuarioService.listarUsuarios(new UsuarioFiltro(clave, null, null, null, null, null),
                PageRequest.of(0, 10, Sort.by("noExiste"))).getTotalElements());
    }

    @Test
    void rf34EliminaFisicamenteYRechazaAutobajaEInexistente() {
        Funcionario admin = usuario(new Funcionario(), "Zrf34a" + UUID.randomUUID(), "Admin", "OTRO");
        Funcionario objetivo = usuario(new Funcionario(), "Zrf34b" + UUID.randomUUID(), "Objetivo", "OTRO");
        SesionDTO sesion = sesion(admin.getId(), Perfil.ADMINISTRADOR);

        assertThrows(DatosInvalidosException.class, () -> usuarioService.darBajaUsuario(sesion, admin.getId()));
        assertTrue(usuarioRepository.existsById(admin.getId()));
        assertThrows(UsuarioInexistenteException.class, () -> usuarioService.darBajaUsuario(sesion, -1L));

        assertEquals(TipoBaja.FISICA, usuarioService.darBajaUsuario(sesion, objetivo.getId()));
        assertFalse(usuarioRepository.existsById(objetivo.getId()));
        assertEquals(0, jdbc.queryForObject("select count(*) from funcionario where id = ?", Long.class, objetivo.getId()));
    }

    @Test
    void rf34PacienteConHistoriaEsBajaLogicaYConservaReservasConsultasYPases() {
        Datos d = datos();
        TurnoSemanal turno = turno(d, d.medico, d.consultorio, DiaSemana.LUNES, 9, 12, EstadoTurno.HABILITADO);
        reserva(d, turno, LocalDate.of(ANIO, 5, 4), 1, EstadoReserva.RESERVADO);
        Long reservaId = reservaRepository.findAll().stream()
                .filter(r -> r.getPaciente().getId().equals(d.paciente.getId())).findFirst().orElseThrow().getId();
        Long consultaId = jdbc.queryForObject(
                "insert into consulta (motivo, id_reserva) values ('prueba', ?) returning id", Long.class, reservaId);
        Long paseId = jdbc.queryForObject("""
                insert into pase (fecha_validez, id_consulta, id_paciente, id_especialidad)
                values (current_date + 30, ?, ?, ?) returning id
                """, Long.class, consultaId, d.paciente.getId(), d.especialidad.getId());
        jdbc.update("update reserva_orden set id_pase = ? where id = ?", paseId, reservaId);
        jdbc.update("insert into notificacion (mensaje, id_paciente, id_consulta) values ('hola', ?, ?)",
                d.paciente.getId(), consultaId);

        assertEquals(TipoBaja.LOGICA, usuarioService.darBajaUsuario(d.paciente.getId()));
        usuarioRepository.flush();

        // RN-09: la historia clínica se conserva; el usuario queda inactivo
        assertFalse(jdbc.queryForObject("select activo from usuario where id = ?", Boolean.class, d.paciente.getId()));
        for (String tabla : List.of("reserva_orden", "pase", "notificacion")) {
            assertEquals(1, jdbc.queryForObject("select count(*) from " + tabla + " where id_paciente = ?",
                    Long.class, d.paciente.getId()), tabla);
        }
        assertEquals(1, jdbc.queryForObject("select count(*) from consulta where id = ?", Long.class, consultaId));
        assertTrue(turnoRepository.existsById(turno.getId()));
    }

    @Test
    void rf34MedicoConReservasEsBajaLogicaYSinReservasSeEliminaConSusTurnos() {
        Datos d = datos();
        TurnoSemanal conReservas = turno(d, d.medico, d.consultorio, DiaSemana.LUNES, 9, 12, EstadoTurno.HABILITADO);
        reserva(d, conReservas, LocalDate.of(ANIO, 5, 4), 1, EstadoReserva.RESERVADO);
        TurnoSemanal libre = turno(d, d.otroMedico, d.otroConsultorio, DiaSemana.MARTES, 9, 12, EstadoTurno.HABILITADO);

        assertEquals(TipoBaja.LOGICA, usuarioService.darBajaUsuario(d.medico.getId()));
        usuarioRepository.flush();
        assertTrue(usuarioRepository.existsById(d.medico.getId()));
        assertFalse(jdbc.queryForObject("select activo from usuario where id = ?", Boolean.class, d.medico.getId()));
        assertTrue(turnoRepository.existsById(conReservas.getId()));

        usuarioService.darBajaUsuario(d.otroMedico.getId());
        assertFalse(usuarioRepository.existsById(d.otroMedico.getId()));
        assertFalse(turnoRepository.existsById(libre.getId()));
        assertEquals(0, jdbc.queryForObject("select count(*) from medico_especialidad where id_medico = ?",
                Long.class, d.otroMedico.getId()));
    }

    @Test
    void rf34FuncionarioConTurnosEsBajaLogica() {
        Datos d = datos();
        turno(d, d.medico, d.consultorio, DiaSemana.LUNES, 9, 12, EstadoTurno.HABILITADO);

        assertEquals(TipoBaja.LOGICA, usuarioService.darBajaUsuario(d.funcionario.getId()));
        usuarioRepository.flush();
        assertTrue(usuarioRepository.existsById(d.funcionario.getId()));
        assertFalse(jdbc.queryForObject("select activo from usuario where id = ?", Boolean.class, d.funcionario.getId()));
    }

    // ---- datos de prueba ----

    private record Datos(Funcionario funcionario, Medico medico, Medico otroMedico, Paciente paciente,
                         Especialidad especialidad, Consultorio consultorio, Consultorio otroConsultorio) {}

    private Datos datos() {
        String s = UUID.randomUUID().toString().replace("-", "");
        Funcionario funcionario = usuario(new Funcionario(), "func" + s, "Func", "OTRO");
        Paciente paciente = new Paciente();
        paciente.setRegistrado(true);
        paciente = usuario(paciente, "pac" + s, "Pac", "OTRO");
        Especialidad esp = especialidad("Integracion " + s, false);
        Medico medico = new Medico();
        medico.setEspecialidades(new HashSet<>(List.of(esp)));
        medico = usuario(medico, "meda" + s, "MedA", "OTRO");
        Medico otro = new Medico();
        otro.setEspecialidades(new HashSet<>(List.of(esp)));
        otro = usuario(otro, "medb" + s, "MedB", "OTRO");
        int n = 1000 + Math.floorMod(s.hashCode(), 1_000_000);
        return new Datos(funcionario, medico, otro, paciente, esp, consultorio(n, 17), consultorio(n + 1, 17));
    }

    private <T extends Usuario> T usuario(T u, String apellido, String nombre, String genero) {
        String id = UUID.randomUUID().toString().replace("-", "");
        u.setDni(String.valueOf(Math.floorMod(id.hashCode(), 2_000_000_000)));
        u.setNombre(nombre);
        u.setApellido(apellido.length() > 40 ? apellido.substring(0, 40) : apellido);
        u.setGenero(genero);
        u.setCorreo("delivered+" + id + "@resend.dev");
        u.setActivo(true);
        return usuarioRepository.saveAndFlush(u);
    }

    private Especialidad especialidad(String nombre, boolean pase) {
        Especialidad e = new Especialidad();
        e.setNombre(nombre);
        e.setRequierePase(pase);
        return especialidadRepository.saveAndFlush(e);
    }

    private Consultorio consultorio(int numero, int piso) {
        Consultorio c = new Consultorio();
        c.setNumero(numero);
        c.setPiso(piso);
        return consultorioRepository.saveAndFlush(c);
    }

    private TurnoSemanal turno(Datos d, Medico medico, Consultorio consultorio, DiaSemana dia,
                               int desde, int hasta, EstadoTurno estado) {
        TurnoSemanal t = new TurnoSemanal();
        t.setDia(dia);
        t.setHoraInicio(LocalTime.of(desde, 0));
        t.setHoraFin(LocalTime.of(hasta, 0));
        t.setCantidadCupos(10);
        t.setEstadoTurno(estado);
        t.setMedico(medico);
        t.setEspecialidad(d.especialidad);
        t.setConsultorio(consultorio);
        t.setFuncionario(d.funcionario);
        return turnoRepository.saveAndFlush(t);
    }

    private void reserva(Datos d, TurnoSemanal turno, LocalDate fecha, int numero, EstadoReserva estado) {
        ReservaOrden r = new ReservaOrden();
        r.setFecha(fecha);
        r.setHora(turno.getHoraInicio());
        r.setNumero(numero);
        r.setEstado(estado);
        r.setPaciente(d.paciente);
        r.setTurno(turno);
        reservaRepository.saveAndFlush(r);
    }

    private SesionDTO sesion(Long usuarioId, Perfil perfil) {
        return new SesionDTO(null, null, usuarioId.toString(), null, null, perfil);
    }
}
