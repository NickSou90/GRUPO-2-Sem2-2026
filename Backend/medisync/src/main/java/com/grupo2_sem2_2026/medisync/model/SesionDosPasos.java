package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.OffsetDateTime;
import java.util.UUID;

/**
 * Sesión de Supabase (claim {@code session_id}) que completó la verificación en dos
 * pasos (V13 · tabla sesion_dos_pasos). Si el usuario tiene la verificación activa,
 * solo autentican los tokens de sesiones registradas acá.
 */
@Entity
@Table(name = "sesion_dos_pasos", schema = "public")
@Getter
@Setter
@NoArgsConstructor
public class SesionDosPasos {

    @Id
    @Column(name = "id_sesion")
    private UUID sesionId;

    @Column(name = "id_usuario", nullable = false)
    private Long usuarioId;

    @Column(name = "verificada_en", nullable = false)
    private OffsetDateTime verificadaEn;

    public SesionDosPasos(UUID sesionId, Long usuarioId, OffsetDateTime verificadaEn) {
        this.sesionId = sesionId;
        this.usuarioId = usuarioId;
        this.verificadaEn = verificadaEn;
    }
}
