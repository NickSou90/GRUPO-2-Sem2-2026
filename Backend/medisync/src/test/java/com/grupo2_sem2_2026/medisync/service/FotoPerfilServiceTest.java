package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.FotoPerfilDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioStorageException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InOrder;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.inOrder;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** Foto de perfil: autorización por sesión, almacenamiento, reemplazo y compensaciones. */
@ExtendWith(MockitoExtension.class)
class FotoPerfilServiceTest {

    private static final SesionDTO SESION =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    private static final String FIRMADA = "https://proyecto.supabase.co/storage/v1/object/sign/perfiles/x?token=t";

    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private GuardadorDeFotoPerfil guardador;
    @Mock
    private SupabaseStorageIntegration storage;
    @InjectMocks
    private FotoPerfilService service;

    private static MockMultipartFile png() {
        return new MockMultipartFile("foto", "yo.png", "image/png", ImagenesDePrueba.png());
    }

    // ---------------------------------------------------------------- cargar

    @Test
    void cargaExitosaGuardaLaRutaDelUsuarioAutenticadoYDevuelveUrlFirmada() {
        when(guardador.asignarRuta(eq(42L), anyString())).thenReturn(Optional.empty());
        when(storage.urlFirmadaFotoPerfil(anyString(), anyInt())).thenReturn(FIRMADA);

        FotoPerfilDTO respuesta = service.cargar(SESION, png());

        ArgumentCaptor<String> ruta = ArgumentCaptor.forClass(String.class);
        verify(storage).subirFotoPerfil(ruta.capture(), any(), eq(MediaType.IMAGE_PNG));
        assertTrue(ruta.getValue().matches("usuarios/42/[0-9a-f-]{36}\\.png"), ruta.getValue());
        verify(guardador).asignarRuta(42L, ruta.getValue());
        verify(storage, never()).borrarFotoPerfil(anyString());
        assertEquals(FIRMADA, respuesta.url());
        // se persiste la ruta, no la URL firmada
        assertTrue(!ruta.getValue().startsWith("http"));
    }

    @Test
    void aceptaJpegYWebpConSuExtensionReal() {
        when(guardador.asignarRuta(eq(42L), anyString())).thenReturn(Optional.empty());

        service.cargar(SESION, new MockMultipartFile("foto", "x.jpeg", "image/jpeg", ImagenesDePrueba.jpeg()));
        service.cargar(SESION, new MockMultipartFile("foto", "x.webp", "image/webp", ImagenesDePrueba.webp()));

        ArgumentCaptor<String> rutas = ArgumentCaptor.forClass(String.class);
        verify(storage, org.mockito.Mockito.times(2)).subirFotoPerfil(rutas.capture(), any(), any());
        assertTrue(rutas.getAllValues().get(0).endsWith(".jpg"));
        assertTrue(rutas.getAllValues().get(1).endsWith(".webp"));
    }

    @Test
    void rechazaArchivosInvalidosSinTocarStorageNiBase() {
        assertThrows(DatosInvalidosException.class, () -> service.cargar(SESION, null));
        assertThrows(DatosInvalidosException.class,
                () -> service.cargar(SESION, new MockMultipartFile("foto", "a.png", "image/png", new byte[0])));
        assertThrows(DatosInvalidosException.class,
                () -> service.cargar(SESION, new MockMultipartFile("foto", "a.png", "image/png", new byte[]{1, 2, 3})));
        assertThrows(DatosInvalidosException.class,
                () -> service.cargar(SESION, new MockMultipartFile("foto", "a.jpg", "image/jpeg", ImagenesDePrueba.png())));

        verifyNoInteractions(storage, guardador);
    }

    @Test
    void sinIdentidadNumericaEnLaSesionNoSeHaceNada() {
        SesionDTO invalida = new SesionDTO("jwt", null, "no-numerico", "x@x.uy", "X", Perfil.PACIENTE);

        assertThrows(AccesoNoAutorizadoException.class, () -> service.cargar(invalida, png()));
        assertThrows(AccesoNoAutorizadoException.class, () -> service.obtener(invalida));
        assertThrows(AccesoNoAutorizadoException.class, () -> service.eliminar(invalida));

        verifyNoInteractions(storage, guardador, usuarioRepository);
    }

    // ------------------------------------------------------------- reemplazo

    @Test
    void reemplazoBorraLaAnteriorSoloDespuesDeGuardarLaNueva() {
        when(guardador.asignarRuta(eq(42L), anyString())).thenReturn(Optional.of("usuarios/42/vieja.png"));

        service.cargar(SESION, png());

        InOrder orden = inOrder(storage, guardador);
        orden.verify(storage).subirFotoPerfil(anyString(), any(), any());
        orden.verify(guardador).asignarRuta(eq(42L), anyString());
        orden.verify(storage).borrarFotoPerfil("usuarios/42/vieja.png");
    }

    @Test
    void siFallaLaSubidaSeConservaLaFotoAnterior() {
        doThrow(new FallaServicioStorageException("Storage caído"))
                .when(storage).subirFotoPerfil(anyString(), any(), any());

        FallaServicioStorageException error =
                assertThrows(FallaServicioStorageException.class, () -> service.cargar(SESION, png()));

        assertEquals("Storage caído", error.getMessage());
        verifyNoInteractions(guardador);
        verify(storage, never()).borrarFotoPerfil(anyString());
    }

    @Test
    void siFallaElGuardadoEnBaseSeBorraElObjetoNuevoYNoLaAnterior() {
        when(guardador.asignarRuta(eq(42L), anyString())).thenThrow(new DataIntegrityViolationException("falló"));

        assertThrows(DataIntegrityViolationException.class, () -> service.cargar(SESION, png()));

        ArgumentCaptor<String> subida = ArgumentCaptor.forClass(String.class);
        ArgumentCaptor<String> borrada = ArgumentCaptor.forClass(String.class);
        verify(storage).subirFotoPerfil(subida.capture(), any(), any());
        verify(storage).borrarFotoPerfil(borrada.capture());
        assertEquals(subida.getValue(), borrada.getValue());
        verify(storage, org.mockito.Mockito.times(1)).borrarFotoPerfil(anyString());
    }

    @Test
    void siNoSePuedeBorrarLaAnteriorLaCargaIgualEsExitosa() {
        when(guardador.asignarRuta(eq(42L), anyString())).thenReturn(Optional.of("usuarios/42/vieja.png"));
        when(storage.borrarFotoPerfil("usuarios/42/vieja.png")).thenReturn(false); // queda huérfana, registrada

        service.cargar(SESION, png());

        verify(storage).borrarFotoPerfil("usuarios/42/vieja.png");
    }

    @Test
    void siNoSePuedeFirmarTrasGuardarLaCargaNoSeReportaComoFallida() {
        when(guardador.asignarRuta(eq(42L), anyString())).thenReturn(Optional.empty());
        when(storage.urlFirmadaFotoPerfil(anyString(), anyInt())).thenThrow(new FallaServicioStorageException("x"));

        assertNull(service.cargar(SESION, png()).url());
    }

    // ----------------------------------------------------------------- leer

    @Test
    void obtenerFirmaLaRutaGuardadaDelPropioUsuario() {
        Usuario usuario = new Paciente();
        usuario.setRutaFotoPerfil("usuarios/42/a.png");
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(usuario));
        when(storage.urlFirmadaFotoPerfil("usuarios/42/a.png", FotoPerfilService.VIGENCIA_URL_SEGUNDOS))
                .thenReturn(FIRMADA);

        assertEquals(FIRMADA, service.obtener(SESION).url());
        assertTrue(FotoPerfilService.VIGENCIA_URL_SEGUNDOS <= 600, "la URL debe ser de corta duración");
    }

    @Test
    void obtenerSinFotoDevuelveUrlNulaSinLlamarAStorage() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(new Paciente()));

        assertNull(service.obtener(SESION).url());
        verifyNoInteractions(storage);
    }

    // -------------------------------------------------------------- eliminar

    @Test
    void eliminarQuitaLaRutaDeLaBaseYLuegoBorraElObjeto() {
        when(guardador.asignarRuta(42L, null)).thenReturn(Optional.of("usuarios/42/a.png"));

        service.eliminar(SESION);

        InOrder orden = inOrder(guardador, storage);
        orden.verify(guardador).asignarRuta(42L, null);
        orden.verify(storage).borrarFotoPerfil("usuarios/42/a.png");
    }

    @Test
    void eliminarSinFotoNoLlamaAStorage() {
        when(guardador.asignarRuta(42L, null)).thenReturn(Optional.empty());

        service.eliminar(SESION);

        verifyNoInteractions(storage);
    }

    @Test
    void siFallaLaBaseAlEliminarNoSeBorraElObjeto() {
        when(guardador.asignarRuta(42L, null)).thenThrow(new DataIntegrityViolationException("falló"));

        assertThrows(DataIntegrityViolationException.class, () -> service.eliminar(SESION));

        verifyNoInteractions(storage);
    }
}
