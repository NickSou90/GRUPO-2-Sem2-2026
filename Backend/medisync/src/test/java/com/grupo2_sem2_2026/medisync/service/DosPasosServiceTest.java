package com.grupo2_sem2_2026.medisync.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyBoolean;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CodigoDosPasosInvalidoException;
import com.grupo2_sem2_2026.medisync.exception.CredencialesInvalidasException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.DemasiadosMensajesException;
import com.grupo2_sem2_2026.medisync.exception.PasswordActualIncorrectaException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.model.CodigoDosPasos;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.PropositoCodigo;
import com.grupo2_sem2_2026.medisync.model.SesionDosPasos;
import com.grupo2_sem2_2026.medisync.repository.CodigoDosPasosRepository;
import com.grupo2_sem2_2026.medisync.repository.SesionDosPasosRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import java.time.Clock;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

/** Tests unitarios de {@link DosPasosService} (verificación en dos pasos por correo, V13). */
@ExtendWith(MockitoExtension.class)
class DosPasosServiceTest {

    private static final Instant AHORA = Instant.parse("2026-11-21T15:00:00Z");
    private static final OffsetDateTime AHORA_ODT = OffsetDateTime.ofInstant(AHORA, ZoneOffset.UTC);
    private static final UUID SESION_ID = UUID.fromString("5f0c2d1e-7a3b-4c9d-8e1f-2a3b4c5d6e7f");
    private static final SesionDTO SESION =
            new SesionDTO("access-jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);

    @Mock
    private CodigoDosPasosRepository codigoRepository;
    @Mock
    private SesionDosPasosRepository sesionRepository;
    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private SupabaseAuthIntegration supabaseAuthIntegration;
    @Mock
    private NotificacionService notificacionService;

    @InjectMocks
    private DosPasosService service;

    private Paciente ana;

    @BeforeEach
    void preparar() {
        service.setReloj(Clock.fixed(AHORA, ZoneOffset.UTC));
        ana = new Paciente();
        ana.setId(42L);
        ana.setCorreo("ana@example.uy");
    }

    // ------------------------------------------------------------ activación

    @Test
    void solicitarActivacionConfirmaLaPasswordCierraEsaSesionYMandaElCodigo() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(ana));
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "Clave-2026")).thenReturn(SESION_VERIFICACION);

        String correo = service.solicitarActivacion(SESION, "Clave-2026");

        assertThat(correo).isEqualTo("a***@example.uy");
        verify(supabaseAuthIntegration).cerrarSesion("verificacion-jwt");
        ArgumentCaptor<CodigoDosPasos> guardado = ArgumentCaptor.forClass(CodigoDosPasos.class);
        verify(codigoRepository).save(guardado.capture());
        ArgumentCaptor<String> codigo = ArgumentCaptor.forClass(String.class);
        verify(notificacionService).enviarCodigoDosPasos(eq("ana@example.uy"), codigo.capture(),
                eq(DosPasosService.MINUTOS_VIGENCIA), eq(true));

        assertThat(codigo.getValue()).matches("\\d{6}");
        assertThat(guardado.getValue().getProposito()).isEqualTo(PropositoCodigo.ACTIVACION);
        assertThat(guardado.getValue().getCodigoHash())
                .isEqualTo(DosPasosService.hash(42L, codigo.getValue()))
                .doesNotContain(codigo.getValue());
        assertThat(guardado.getValue().getVenceEn()).isEqualTo(AHORA_ODT.plusMinutes(10));
        verify(codigoRepository).borrarAnteriores(42L, AHORA_ODT.minusDays(1));
    }

    @Test
    void solicitarActivacionConPasswordIncorrectaNoMandaNada() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(ana));
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "otra"))
                .thenThrow(new CredencialesInvalidasException("x"));

        PasswordActualIncorrectaException error = assertThrows(PasswordActualIncorrectaException.class,
                () -> service.solicitarActivacion(SESION, "otra"));

        assertThat(error.getMessage()).isEqualTo("La contraseña es incorrecta.");
        verify(notificacionService, never()).enviarCodigoDosPasos(anyString(), anyString(), anyInt(), anyBoolean());
    }

    @Test
    void solicitarActivacionSinPasswordEsDatoInvalido() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(ana));

        assertThrows(DatosInvalidosException.class, () -> service.solicitarActivacion(SESION, " "));
    }

    @Test
    void solicitarActivacionConLaVerificacionYaActivaEsDatoInvalido() {
        ana.setDosPasosActivo(true);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(ana));

        assertThrows(DatosInvalidosException.class, () -> service.solicitarActivacion(SESION, "Clave-2026"));
    }

    @Test
    void superadoElLimiteDeCodigosPorHoraNoMandaOtro() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(ana));
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "Clave-2026")).thenReturn(SESION_VERIFICACION);
        when(codigoRepository.countByUsuarioIdAndCreadoEnAfter(42L, AHORA_ODT.minusHours(1)))
                .thenReturn((long) DosPasosService.MAX_ENVIOS_POR_HORA);

        assertThrows(DemasiadosMensajesException.class, () -> service.solicitarActivacion(SESION, "Clave-2026"));
        verify(codigoRepository, never()).save(any());
    }

    @Test
    void activarConElCodigoCorrectoLaDejaActivaYRegistraLaSesionActual() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(ana));
        CodigoDosPasos vigente = codigo(PropositoCodigo.ACTIVACION, "123456", AHORA_ODT.plusMinutes(5), 0);
        when(codigoRepository.findFirstByUsuarioIdAndPropositoOrderByIdDesc(42L, PropositoCodigo.ACTIVACION))
                .thenReturn(Optional.of(vigente));
        when(supabaseAuthIntegration.idDeSesion("access-jwt")).thenReturn(SESION_ID);

        service.activar(SESION, " 123456 ");

        assertThat(ana.isDosPasosActivo()).isTrue();
        assertThat(vigente.isUsado()).isTrue();
        verify(usuarioRepository).save(ana);
        ArgumentCaptor<SesionDosPasos> sesion = ArgumentCaptor.forClass(SesionDosPasos.class);
        verify(sesionRepository).save(sesion.capture());
        assertThat(sesion.getValue().getSesionId()).isEqualTo(SESION_ID);
        assertThat(sesion.getValue().getUsuarioId()).isEqualTo(42L);
        verify(sesionRepository).borrarSesionesCerradas(42L);
    }

    @Test
    void codigoIncorrectoSumaUnIntentoYDiceCuantosQuedan() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(ana));
        CodigoDosPasos vigente = codigo(PropositoCodigo.ACTIVACION, "123456", AHORA_ODT.plusMinutes(5), 0);
        when(codigoRepository.findFirstByUsuarioIdAndPropositoOrderByIdDesc(42L, PropositoCodigo.ACTIVACION))
                .thenReturn(Optional.of(vigente));

        CodigoDosPasosInvalidoException error = assertThrows(CodigoDosPasosInvalidoException.class,
                () -> service.activar(SESION, "654321"));

        assertThat(error.getMessage()).isEqualTo("El código es incorrecto. Le quedan 4 intentos.");
        assertThat(vigente.getIntentos()).isEqualTo(1);
        verify(codigoRepository).save(vigente);
        assertThat(ana.isDosPasosActivo()).isFalse();
    }

    @Test
    void elQuintoIntentoFallidoAgotaElCodigo() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(ana));
        CodigoDosPasos vigente = codigo(PropositoCodigo.ACTIVACION, "123456", AHORA_ODT.plusMinutes(5), 4);
        when(codigoRepository.findFirstByUsuarioIdAndPropositoOrderByIdDesc(42L, PropositoCodigo.ACTIVACION))
                .thenReturn(Optional.of(vigente));

        CodigoDosPasosInvalidoException error = assertThrows(CodigoDosPasosInvalidoException.class,
                () -> service.activar(SESION, "654321"));

        assertThat(error.getMessage()).isEqualTo("El código es incorrecto y se agotaron los intentos. Pida uno nuevo.");
    }

    @Test
    void codigoVencidoUsadoOSinIntentosNoSirveAunqueSeaElCorrecto() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(ana));
        CodigoDosPasos vencido = codigo(PropositoCodigo.ACTIVACION, "123456", AHORA_ODT.minusSeconds(1), 0);
        CodigoDosPasos agotado = codigo(PropositoCodigo.ACTIVACION, "123456", AHORA_ODT.plusMinutes(5),
                DosPasosService.MAX_INTENTOS);
        CodigoDosPasos usado = codigo(PropositoCodigo.ACTIVACION, "123456", AHORA_ODT.plusMinutes(5), 0);
        usado.setUsado(true);
        when(codigoRepository.findFirstByUsuarioIdAndPropositoOrderByIdDesc(42L, PropositoCodigo.ACTIVACION))
                .thenReturn(Optional.of(vencido), Optional.of(agotado), Optional.of(usado), Optional.empty());

        for (int i = 0; i < 4; i++) {
            CodigoDosPasosInvalidoException error = assertThrows(CodigoDosPasosInvalidoException.class,
                    () -> service.activar(SESION, "123456"));
            assertThat(error.getMessage()).isEqualTo("El código venció o ya no es válido. Pida uno nuevo.");
        }
        assertThat(ana.isDosPasosActivo()).isFalse();
    }

    @Test
    void codigoConFormatoInvalidoNoConsultaLaBase() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(ana));

        CodigoDosPasosInvalidoException error = assertThrows(CodigoDosPasosInvalidoException.class,
                () -> service.activar(SESION, "12ab56"));

        assertThat(error.getMessage()).isEqualTo("Ingrese el código de 6 dígitos que le enviamos por correo.");
        verify(codigoRepository, never()).findFirstByUsuarioIdAndPropositoOrderByIdDesc(any(), any());
    }

    @Test
    void desactivarConLaPasswordCorrectaLaApagaYBorraSusSesiones() {
        ana.setDosPasosActivo(true);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(ana));
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "Clave-2026")).thenReturn(SESION_VERIFICACION);

        service.desactivar(SESION, "Clave-2026");

        assertThat(ana.isDosPasosActivo()).isFalse();
        verify(usuarioRepository).save(ana);
        verify(sesionRepository).borrarDelUsuario(42L);
    }

    @Test
    void desactivarSinTenerlaActivaEsDatoInvalido() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(ana));

        assertThrows(DatosInvalidosException.class, () -> service.desactivar(SESION, "Clave-2026"));
        verify(supabaseAuthIntegration, never()).iniciarSesion(anyString(), anyString());
    }

    // ------------------------------------------------------------ login

    @Test
    void enviarCodigoLoginGuardaUnCodigoDeLoginYMandaElCorreo() {
        String correo = service.enviarCodigoLogin(ana);

        assertThat(correo).isEqualTo("a***@example.uy");
        ArgumentCaptor<CodigoDosPasos> guardado = ArgumentCaptor.forClass(CodigoDosPasos.class);
        verify(codigoRepository).save(guardado.capture());
        assertThat(guardado.getValue().getProposito()).isEqualTo(PropositoCodigo.LOGIN);
        verify(notificacionService).enviarCodigoDosPasos(eq("ana@example.uy"), anyString(),
                eq(DosPasosService.MINUTOS_VIGENCIA), eq(false));
    }

    @Test
    void verificarCodigoLoginRegistraLaSesionNueva() {
        CodigoDosPasos vigente = codigo(PropositoCodigo.LOGIN, "000123", AHORA_ODT.plusMinutes(1), 2);
        when(codigoRepository.findFirstByUsuarioIdAndPropositoOrderByIdDesc(42L, PropositoCodigo.LOGIN))
                .thenReturn(Optional.of(vigente));

        service.verificarCodigoLogin(ana, "000123", SESION_ID);

        assertThat(vigente.isUsado()).isTrue();
        verify(sesionRepository).save(any(SesionDosPasos.class));
    }

    @Test
    void sesionVerificadaConsultaLaTabla() {
        when(sesionRepository.existsById(SESION_ID)).thenReturn(true);

        assertThat(service.sesionVerificada(SESION_ID)).isTrue();
        assertThat(service.sesionVerificada(null)).isFalse();
    }

    @Test
    void enmascaraElCorreo() {
        assertThat(DosPasosService.enmascararCorreo("juan.perez@gmail.com")).isEqualTo("j***@gmail.com");
        assertThat(DosPasosService.enmascararCorreo("sin-arroba")).isEqualTo("su correo");
        assertThat(DosPasosService.enmascararCorreo(null)).isEqualTo("su correo");
    }

    // ------------------------------------------------------------ auxiliares

    private static final SesionDTO SESION_VERIFICACION =
            new SesionDTO("verificacion-jwt", null, UUID.randomUUID().toString(), "ana@example.uy", null, null);

    private static CodigoDosPasos codigo(PropositoCodigo proposito, String codigo, OffsetDateTime vence, int intentos) {
        CodigoDosPasos c = new CodigoDosPasos();
        c.setId(1L);
        c.setUsuarioId(42L);
        c.setProposito(proposito);
        c.setCodigoHash(DosPasosService.hash(42L, codigo));
        c.setVenceEn(vence);
        c.setIntentos(intentos);
        c.setCreadoEn(AHORA_ODT.minusMinutes(1));
        return c;
    }
}
