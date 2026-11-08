package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AnuncioDTO;
import com.grupo2_sem2_2026.medisync.dto.PublicarAnuncioRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioStorageException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.Anuncio;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.AnuncioRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.dao.DataAccessResourceFailureException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.web.multipart.MultipartFile;

import java.time.LocalDateTime;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.doNothing;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** RF-06 y RF-19 — CarteleraService. */
@ExtendWith(MockitoExtension.class)
class CarteleraServiceTest {

    private static final SesionDTO FUNCIONARIO =
            new SesionDTO("jwt", null, "3", "lucia@medisync.uy", "Lucía Pérez", Perfil.FUNCIONARIO);
    private static final byte[] JPG = {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, (byte) 0xE0, 1, 2};
    private static final byte[] PNG = {(byte) 0x89, 'P', 'N', 'G', 0x0D, 0x0A, 0x1A, 0x0A};
    private static final byte[] WEBP = {'R', 'I', 'F', 'F', 0, 0, 0, 0, 'W', 'E', 'B', 'P'};

    @Mock
    private AnuncioRepository anuncioRepository;
    @Mock
    private GuardadorDeAnuncios guardadorDeAnuncios;
    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private SupabaseStorageIntegration supabaseStorageIntegration;

    @InjectMocks
    private CarteleraService carteleraService;

    // ---------------------------------------------------------------- RF-06

    @Test
    void listarAnuncios_armaElDtoConAutorFechaLocalYUrlsPublicasOrdenadas() {
        when(supabaseStorageIntegration.urlPublica(anyString())).thenAnswer(ruta -> "https://cdn/" + ruta.getArgument(0));
        Anuncio anuncio = anuncio(7L, Set.of("b.png", "a.jpg"));
        PageRequest pagina = PageRequest.of(0, 20);
        when(anuncioRepository.findAllByOrderByFechaPublicacionDescIdDesc(pagina))
                .thenReturn(new PageImpl<>(List.of(anuncio), pagina, 1));

        Page<AnuncioDTO> resultado = carteleraService.listarAnuncios(pagina);

        AnuncioDTO dto = resultado.getContent().get(0);
        assertEquals(7L, dto.id());
        assertEquals("Vacunación antigripal", dto.titulo());
        assertEquals("Desde el lunes en planta baja.", dto.texto());
        assertEquals("Lucía Pérez", dto.autorNombre());
        // 13:30 UTC son las 10:30 en Montevideo (UTC-3)
        assertEquals(LocalDateTime.of(2026, 10, 30, 10, 30), dto.fechaPublicacion());
        assertEquals(List.of("https://cdn/a.jpg", "https://cdn/b.png"), dto.urlsImagenes());
        assertEquals(1, resultado.getTotalElements());
    }

    @Test
    void listarAnuncios_sinImagenesDevuelveListaVacia() {
        PageRequest pagina = PageRequest.of(0, 20);
        when(anuncioRepository.findAllByOrderByFechaPublicacionDescIdDesc(pagina))
                .thenReturn(new PageImpl<>(List.of(anuncio(8L, Set.of())), pagina, 1));

        AnuncioDTO dto = carteleraService.listarAnuncios(pagina).getContent().get(0);

        assertTrue(dto.urlsImagenes().isEmpty());
    }

    // ---------------------------------------------------------------- RF-19

    @Test
    void publicarAnuncio_subeLasImagenesEnOrdenYGuardaElAnuncioDelFuncionario() {
        when(usuarioRepository.findById(3L)).thenReturn(Optional.<Usuario>of(autor()));
        when(supabaseStorageIntegration.urlPublica(anyString())).thenAnswer(ruta -> "https://cdn/" + ruta.getArgument(0));
        when(guardadorDeAnuncios.guardar(any(Anuncio.class))).thenAnswer(invocacion -> guardado(invocacion.getArgument(0)));

        AnuncioDTO dto = carteleraService.publicarAnuncio(FUNCIONARIO, new PublicarAnuncioRequest(
                "  Vacunación antigripal ", "  ", List.of(imagen(PNG), imagen(JPG), imagen(WEBP))));

        ArgumentCaptor<String> rutas = ArgumentCaptor.forClass(String.class);
        ArgumentCaptor<MediaType> tipos = ArgumentCaptor.forClass(MediaType.class);
        verify(supabaseStorageIntegration, times(3))
                .subirImagenAnuncio(rutas.capture(), any(), tipos.capture());
        String carpeta = rutas.getAllValues().get(0).split("/")[0];
        assertEquals(List.of(carpeta + "/0.png", carpeta + "/1.jpg", carpeta + "/2.webp"), rutas.getAllValues());
        assertEquals(List.of(MediaType.IMAGE_PNG, MediaType.IMAGE_JPEG, MediaType.parseMediaType("image/webp")),
                tipos.getAllValues());

        ArgumentCaptor<Anuncio> anuncio = ArgumentCaptor.forClass(Anuncio.class);
        verify(guardadorDeAnuncios).guardar(anuncio.capture());
        assertEquals("Vacunación antigripal", anuncio.getValue().getTitulo());
        assertNull(anuncio.getValue().getTexto());
        assertEquals(Set.copyOf(rutas.getAllValues()), anuncio.getValue().getRutasImagen());
        assertEquals(3L, anuncio.getValue().getFuncionario().getId());

        assertEquals(99L, dto.id());
        assertEquals("Lucía Pérez", dto.autorNombre());
        assertEquals(List.of("https://cdn/" + carpeta + "/0.png", "https://cdn/" + carpeta + "/1.jpg",
                "https://cdn/" + carpeta + "/2.webp"), dto.urlsImagenes());
    }

    @Test
    void publicarAnuncio_soloConTextoNoSubeImagenesEIgnoraPartesVacias() {
        when(usuarioRepository.findById(3L)).thenReturn(Optional.<Usuario>of(autor()));
        when(guardadorDeAnuncios.guardar(any(Anuncio.class))).thenAnswer(invocacion -> guardado(invocacion.getArgument(0)));

        AnuncioDTO dto = carteleraService.publicarAnuncio(FUNCIONARIO, new PublicarAnuncioRequest(
                "Horario de feriado", "El viernes se atiende hasta las 12.",
                List.of(new MockMultipartFile("imagenes", new byte[0]))));

        assertEquals("El viernes se atiende hasta las 12.", dto.texto());
        assertTrue(dto.urlsImagenes().isEmpty());
        verify(supabaseStorageIntegration, never()).subirImagenAnuncio(anyString(), any(), any());
    }

    @Test
    void publicarAnuncio_quienNoEsFuncionarioNoPuedePublicar() {
        when(usuarioRepository.findById(3L)).thenReturn(Optional.<Usuario>of(new Paciente()));

        assertThrows(AccesoNoAutorizadoException.class, () -> carteleraService.publicarAnuncio(
                FUNCIONARIO, new PublicarAnuncioRequest("Título", "Texto", null)));
        verifyNoInteractions(anuncioRepository, guardadorDeAnuncios, supabaseStorageIntegration);
    }

    @Test
    void publicarAnuncio_datosInvalidosNoSubenNiGuardanNada() {
        when(usuarioRepository.findById(3L)).thenReturn(Optional.<Usuario>of(autor()));
        List<PublicarAnuncioRequest> invalidos = List.of(
                new PublicarAnuncioRequest(" ", "Texto", null),
                new PublicarAnuncioRequest("a".repeat(201), "Texto", null),
                new PublicarAnuncioRequest("Sin contenido", " ", List.of()),
                new PublicarAnuncioRequest("Demasiadas", null, List.of(
                        imagen(JPG), imagen(JPG), imagen(JPG), imagen(JPG), imagen(JPG), imagen(JPG))),
                // un PNG primero y después un texto con extensión .jpg: no se sube ninguno
                new PublicarAnuncioRequest("Tipo inválido", null, List.of(
                        imagen(PNG), new MockMultipartFile("imagenes", "foto.jpg", "image/jpeg", "hola".getBytes()))),
                new PublicarAnuncioRequest("Muy pesada", null, List.of(
                        new MockMultipartFile("imagenes", "foto.jpg", "image/jpeg", new byte[5 * 1024 * 1024 + 1]))));

        for (PublicarAnuncioRequest request : invalidos) {
            assertThrows(DatosInvalidosException.class, () -> carteleraService.publicarAnuncio(FUNCIONARIO, request));
        }
        verifyNoInteractions(anuncioRepository, guardadorDeAnuncios, supabaseStorageIntegration);
    }

    @Test
    void publicarAnuncio_siFallaElGuardadoBorraLasImagenesYaSubidas() {
        when(usuarioRepository.findById(3L)).thenReturn(Optional.<Usuario>of(autor()));
        when(guardadorDeAnuncios.guardar(any(Anuncio.class))).thenThrow(new DataAccessResourceFailureException("caída"));

        assertThrows(DataAccessResourceFailureException.class, () -> carteleraService.publicarAnuncio(
                FUNCIONARIO, new PublicarAnuncioRequest("Título", null, List.of(imagen(JPG), imagen(PNG)))));

        ArgumentCaptor<String> ruta = ArgumentCaptor.forClass(String.class);
        verify(supabaseStorageIntegration, times(2)).subirImagenAnuncio(ruta.capture(), any(), any());
        verify(supabaseStorageIntegration).borrarImagenesAnuncio(ruta.getAllValues());
    }

    @Test
    void publicarAnuncio_siFallaUnaSubidaBorraSoloLasAnterioresYNoGuarda() {
        when(usuarioRepository.findById(3L)).thenReturn(Optional.<Usuario>of(autor()));
        // la primera subida anda y la segunda falla
        doNothing().doThrow(new FallaServicioStorageException("caída"))
                .when(supabaseStorageIntegration).subirImagenAnuncio(anyString(), any(), any());

        assertThrows(FallaServicioStorageException.class, () -> carteleraService.publicarAnuncio(
                FUNCIONARIO, new PublicarAnuncioRequest("Título", null, List.of(imagen(JPG), imagen(PNG)))));

        ArgumentCaptor<List<String>> borradas = ArgumentCaptor.captor();
        verify(supabaseStorageIntegration).borrarImagenesAnuncio(borradas.capture());
        assertEquals(1, borradas.getValue().size());
        assertTrue(borradas.getValue().get(0).endsWith("/0.jpg"));
        verify(guardadorDeAnuncios, never()).guardar(any());
    }

    private static MultipartFile imagen(byte[] contenido) {
        return new MockMultipartFile("imagenes", "imagen", "application/octet-stream", contenido);
    }

    private static Funcionario autor() {
        Funcionario autor = new Funcionario();
        autor.setId(3L);
        autor.setNombre("Lucía");
        autor.setApellido("Pérez");
        return autor;
    }

    /** Lo que hace la base al guardar: id generado y fecha de publicación. */
    private static Anuncio guardado(Anuncio anuncio) {
        anuncio.setId(99L);
        anuncio.setFechaPublicacion(OffsetDateTime.of(2026, 10, 30, 13, 30, 0, 0, ZoneOffset.UTC));
        return anuncio;
    }

    private static Anuncio anuncio(Long id, Set<String> rutas) {
        Anuncio anuncio = new Anuncio();
        anuncio.setId(id);
        anuncio.setTitulo("Vacunación antigripal");
        anuncio.setTexto("Desde el lunes en planta baja.");
        anuncio.setFechaPublicacion(OffsetDateTime.of(2026, 10, 30, 13, 30, 0, 0, ZoneOffset.UTC));
        anuncio.setRutasImagen(rutas);
        anuncio.setFuncionario(autor());
        return anuncio;
    }
}
