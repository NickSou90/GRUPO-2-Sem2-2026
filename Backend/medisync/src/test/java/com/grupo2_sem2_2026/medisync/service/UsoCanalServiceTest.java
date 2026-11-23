package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.model.CanalAcceso;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;

@ExtendWith(MockitoExtension.class)
class UsoCanalServiceTest {

    @Mock
    private UsuarioRepository usuarioRepository;

    @InjectMocks
    private UsoCanalService usoCanalService;

    @Test
    void loginWebMarcaUsoWeb() {
        usoCanalService.registrarAcceso(5L, CanalAcceso.WEB);

        verify(usuarioRepository).marcarUsoWeb(5L);
        verify(usuarioRepository, never()).marcarUsoMovil(5L);
    }

    @Test
    void loginMovilMarcaUsoMovil() {
        usoCanalService.registrarAcceso(5L, CanalAcceso.MOVIL);

        verify(usuarioRepository).marcarUsoMovil(5L);
        verify(usuarioRepository, never()).marcarUsoWeb(5L);
    }

    @Test
    void sinPacienteOCanalNoEscribe() {
        usoCanalService.registrarAcceso(null, CanalAcceso.WEB);
        usoCanalService.registrarAcceso(5L, null);

        verifyNoInteractions(usuarioRepository);
    }
}
