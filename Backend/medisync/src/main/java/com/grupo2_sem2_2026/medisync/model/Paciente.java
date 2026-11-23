package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Column;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

/**
 * Paciente del sistema (Modelo de Dominio Final.drawio.xml).
 *
 * <p>Subclase de {@link Usuario} sin atributos propios en el modelo de dominio.
 * Único rol con acceso por los dos canales (web y app móvil, CU de inicio de sesión).</p>
 *
 * <p><b>⚠ Divergencia documental (TODO de revisión):</b> el Modelo de Datos agrega el
 * atributo {@code registrado} (indica si el paciente completó el registro), que no
 * figura en el Modelo de Dominio.</p>
 *
 * <p>La historia clínica del paciente NO se persiste: es el conjunto de sus
 * consultas (Documento de Modelo de Datos §2.2/2.3.8). HistoriaClinicaService
 * la consulta vía ConsultaRepository.</p>
 */
@Entity
@Table(name = "paciente", schema = "public")
@Getter
@Setter
public class Paciente extends Usuario {

    /** El paciente completó registro (Modelo de Datos §3.2, tabla paciente). */
    @Column(nullable = false)
    private boolean registrado;

    /** Preferencia para correos de avisos automáticos; no incluye correos de acceso a la cuenta. */
    @Column(name = "notificaciones_email", nullable = false)
    private boolean notificacionesEmail = true;

    /** Inició sesión al menos una vez desde la web (estadística de uso de canales). */
    @Column(name = "usa_web", nullable = false)
    private boolean usaWeb;

    /** Inició sesión al menos una vez desde la app móvil (estadística de uso de canales). */
    @Column(name = "usa_movil", nullable = false)
    private boolean usaMovil;
}
