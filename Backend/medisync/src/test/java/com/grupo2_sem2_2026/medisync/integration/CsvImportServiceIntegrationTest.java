package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.EsquemaCsv;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.repository.ConsultorioRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.service.CsvImportService;
import com.grupo2_sem2_2026.medisync.service.ProcesadorConsultoriosCsv;
import com.grupo2_sem2_2026.medisync.service.ProcesadorEspecialidadesCsv;
import com.grupo2_sem2_2026.medisync.service.ProcesadorPacientesCsv;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.springframework.test.annotation.DirtiesContext;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.context.annotation.Import;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.UUID;
import java.util.stream.IntStream;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

// La auditoría (V5) rechaza escrituras sin actor. Este test escribe en transacciones propias
// (REQUIRES_NEW, hilos), así que cada conexión del pool del test arranca con el actor de sistema.
// Sin el aspecto de auditoría en el slice, nadie lo pisa; @DirtiesContext descarta el pool al final.
@DataJpaTest(properties = {
        "spring.jpa.hibernate.ddl-auto=validate",
        "spring.datasource.hikari.connection-init-sql=select set_config('app.actor_sistema', 'FIXTURE_TEST', false)"
})
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@Transactional(propagation = Propagation.NOT_SUPPORTED)
@EnabledIfSystemProperty(named = "medisync.integration", matches = "true")
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS) // libera el pool: Supabase limita las conexiones
@Import({
        CsvImportService.class,
        ProcesadorEspecialidadesCsv.class,
        ProcesadorPacientesCsv.class,
        ProcesadorConsultoriosCsv.class
})
class CsvImportServiceIntegrationTest {

    @Autowired
    private CsvImportService csvImportService;

    @Autowired
    private ProcesadorEspecialidadesCsv procesadorEspecialidadesCsv;

    @Autowired
    private ProcesadorPacientesCsv procesadorPacientesCsv;

    @Autowired
    private ProcesadorConsultoriosCsv procesadorConsultoriosCsv;

    @Autowired
    private EspecialidadRepository especialidadRepository;

    @Autowired
    private UsuarioRepository usuarioRepository;

    @Autowired
    private ConsultorioRepository consultorioRepository;

    @Test
    void importaTresEntidadesDeCadaTipoYRechazaDuplicadosDeLaMismaCarga() {
        String sufijo = UUID.randomUUID().toString();
        List<String> nombresEspecialidad = IntStream.range(0, 3)
                .mapToObj(i -> "csv-import-" + sufijo + "-" + i)
                .toList();
        List<String> cedulas = IntStream.range(0, 3)
                .mapToObj(i -> String.format("%08d", Math.floorMod(sufijo.hashCode() + i, 100_000_000)))
                .toList();
        List<String> emails = IntStream.range(0, 3)
                .mapToObj(i -> "delivered+" + sufijo + "-" + i + "@resend.dev")
                .toList();
        int numeroConsultorioBase = 100_000 + Math.floorMod(sufijo.hashCode(), 1_000_000);
        int pisoBase = 900 + Math.floorMod(sufijo.hashCode(), 100);
        List<Integer> numerosConsultorio = IntStream.range(0, 3)
                .mapToObj(i -> numeroConsultorioBase + i)
                .toList();
        List<Integer> pisos = IntStream.range(0, 3)
                .mapToObj(i -> pisoBase + i)
                .toList();

        try {
            StringBuilder csvEspecialidades = new StringBuilder("nombre,descripcion,requierePase\n");
            StringBuilder csvPacientes = new StringBuilder("cedula,nombre,apellido,email\n");
            StringBuilder csvConsultorios = new StringBuilder("numero,piso\n");
            for (int i = 0; i < 3; i++) {
                csvEspecialidades.append(nombresEspecialidad.get(i))
                        .append(",Descripción ").append(i).append(",true\n");
                csvPacientes.append(cedulas.get(i))
                        .append(",Paciente").append(i).append(",Prueba,").append(emails.get(i)).append('\n');
                csvConsultorios.append(numerosConsultorio.get(i))
                        .append(',').append(pisos.get(i)).append('\n');
            }
            csvEspecialidades.append(nombresEspecialidad.getFirst()).append(",,false\n");
            csvPacientes.append(cedulas.getFirst()).append(",Duplicado,Prueba,")
                    .append(emails.getFirst()).append('\n');
            csvConsultorios.append(numerosConsultorio.getFirst())
                    .append(',').append(pisos.getFirst()).append('\n');

            var especialidades = csvImportService.importar(
                    csv("especialidades.csv", csvEspecialidades.toString()),
                    new EsquemaCsv("especialidad", List.of("nombre", "descripcion", "requierePase")),
                    procesadorEspecialidadesCsv
            );
            var pacientes = csvImportService.importar(
                    csv("pacientes.csv", csvPacientes.toString()),
                    new EsquemaCsv("paciente", List.of("cedula", "nombre", "apellido", "email")),
                    procesadorPacientesCsv
            );
            var consultorios = csvImportService.importar(
                    csv("consultorios.csv", csvConsultorios.toString()),
                    new EsquemaCsv("consultorio", List.of("numero", "piso")),
                    procesadorConsultoriosCsv
            );

            assertEquals(4, especialidades.totalFilas());
            assertEquals(3, especialidades.filasDadasDeAlta());
            assertEquals(1, especialidades.rechazos().size());
            assertEquals(4, pacientes.totalFilas());
            assertEquals(3, pacientes.filasDadasDeAlta());
            assertEquals(1, pacientes.rechazos().size());
            assertEquals(4, consultorios.totalFilas());
            assertEquals(3, consultorios.filasDadasDeAlta());
            assertEquals(1, consultorios.rechazos().size());

            List<Especialidad> especialidadesCreadas = especialidadRepository.findAll().stream()
                    .filter(item -> nombresEspecialidad.contains(item.getNombre()))
                    .toList();
            assertEquals(3, especialidadesCreadas.size());
            assertTrue(especialidadesCreadas.stream().allMatch(Especialidad::isRequierePase));
            Paciente paciente = usuarioRepository.buscarPacientePorCi(cedulas.getFirst()).orElseThrow();
            assertFalse(paciente.isRegistrado());
            assertEquals(emails.getFirst(), paciente.getCorreo());
            assertEquals(3, cedulas.stream()
                    .filter(cedula -> usuarioRepository.buscarPacientePorCi(cedula).isPresent())
                    .count());
            assertEquals(3, IntStream.range(0, 3)
                    .filter(i -> consultorioRepository.existsByNumeroAndPiso(
                            numerosConsultorio.get(i), pisos.get(i)))
                    .count());
        } finally {
            especialidadRepository.findAll().stream()
                    .filter(item -> nombresEspecialidad.contains(item.getNombre()))
                    .forEach(especialidadRepository::delete);
            cedulas.forEach(cedula -> usuarioRepository.buscarPacientePorCi(cedula).ifPresent(usuarioRepository::delete));
            consultorioRepository.findAll().stream()
                    .filter(item -> numerosConsultorio.contains(item.getNumero()) && pisos.contains(item.getPiso()))
                    .forEach(consultorioRepository::delete);
        }

        nombresEspecialidad.forEach(nombre -> assertFalse(especialidadRepository.existsByNombre(nombre)));
        cedulas.forEach(cedula -> assertTrue(usuarioRepository.buscarPacientePorCi(cedula).isEmpty()));
        IntStream.range(0, 3).forEach(i -> assertFalse(
                consultorioRepository.existsByNumeroAndPiso(numerosConsultorio.get(i), pisos.get(i))
        ));
    }

    private MockMultipartFile csv(String nombre, String contenido) {
        return new MockMultipartFile(
                "archivo", nombre, "text/csv", contenido.getBytes(StandardCharsets.UTF_8)
        );
    }
}
