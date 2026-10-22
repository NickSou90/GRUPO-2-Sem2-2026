package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.mockito.ArgumentMatchers.any;

@ExtendWith(MockitoExtension.class)
class CatalogoServiceTest {

    @Mock
    private AuthService authService;

    @Mock
    private EspecialidadRepository especialidadRepository;

    @InjectMocks
    private CatalogoService catalogoService;

    @Test
    void configuraPasePrevioYDevuelveLaEspecialidadActualizada() {
        Especialidad especialidad = especialidad();
        when(authService.validarSesion("token")).thenReturn(sesionAdministrador());
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(especialidad));
        when(especialidadRepository.save(especialidad)).thenReturn(especialidad);

        EspecialidadDTO response = catalogoService.configurarPasePrevio("token", 3L, true);

        assertEquals(new EspecialidadDTO(3L, "Cardiología", "Descripción", true), response);
        assertEquals(true, especialidad.isRequierePase());
        verify(especialidadRepository).save(especialidad);
    }

    @Test
    void rechazaCambiosDeUsuariosQueNoSonAdministradores() {
        when(authService.validarSesion("token"))
                .thenReturn(new SesionDTO("token", null, "42", null, null, Perfil.FUNCIONARIO));

        assertThrows(AccesoNoAutorizadoException.class,
                () -> catalogoService.configurarPasePrevio("token", 3L, true));

        verify(especialidadRepository, never()).bloquearPorId(3L);
        verify(especialidadRepository, never()).save(org.mockito.ArgumentMatchers.any(Especialidad.class));
    }

    @Test
    void rechazaUnValorDePasePrevioAusenteSinModificarLaEspecialidad() {
        when(authService.validarSesion("token")).thenReturn(sesionAdministrador());

        assertThrows(DatosInvalidosException.class,
                () -> catalogoService.configurarPasePrevio("token", 3L, null));

        verify(especialidadRepository, never()).bloquearPorId(3L);
        verify(especialidadRepository, never()).save(org.mockito.ArgumentMatchers.any(Especialidad.class));
    }

    @Test
    void informaCuandoLaEspecialidadNoExiste() {
        when(authService.validarSesion("token")).thenReturn(sesionAdministrador());
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.empty());

        assertThrows(EspecialidadInexistenteException.class,
                () -> catalogoService.configurarPasePrevio("token", 3L, true));

        verify(especialidadRepository, never()).save(org.mockito.ArgumentMatchers.any(Especialidad.class));
    }

    @Test
    void listaEspecialidadesConSuIndicadorDePaseParaElAdministrador() {
        Especialidad especialidad = especialidad();
        when(authService.validarSesion("token")).thenReturn(sesionAdministrador());
        when(especialidadRepository.buscar(null, null, Pageable.unpaged(org.springframework.data.domain.Sort.by(
                org.springframework.data.domain.Sort.Direction.ASC, "nombre"
        )))).thenReturn(new PageImpl<>(java.util.List.of(especialidad)));

        var response = catalogoService.listarEspecialidades(
                "token", new com.grupo2_sem2_2026.medisync.dto.EspecialidadFiltro(null, null, DireccionOrden.ASC),
                Pageable.unpaged()
        );

        assertEquals(1, response.getTotalElements());
        assertEquals(new EspecialidadDTO(3L, "Cardiología", "Descripción", false), response.getContent().getFirst());
    }

    @Test
    void listadoDeEspecialidadesRechazaUsuariosQueNoSonAdministradores() {
        when(authService.validarSesion("token"))
                .thenReturn(new SesionDTO("token", null, "42", null, null, Perfil.FUNCIONARIO));

        assertThrows(AccesoNoAutorizadoException.class, () -> catalogoService.listarEspecialidades(
                "token", null, Pageable.unpaged()
        ));

        verify(especialidadRepository, never()).buscar(
                org.mockito.ArgumentMatchers.any(), org.mockito.ArgumentMatchers.any(),
                org.mockito.ArgumentMatchers.any(Pageable.class)
        );
    }

    private Especialidad especialidad() {
        Especialidad especialidad = new Especialidad();
        especialidad.setId(3L);
        especialidad.setNombre("Cardiología");
        especialidad.setDescripcion("Descripción");
        especialidad.setRequierePase(false);
        return especialidad;
    }

    private SesionDTO sesionAdministrador() {
        return new SesionDTO("token", null, "1", null, null, Perfil.ADMINISTRADOR);
    }
}
