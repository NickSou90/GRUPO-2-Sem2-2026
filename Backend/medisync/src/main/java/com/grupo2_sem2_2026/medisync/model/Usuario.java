package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Column;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Inheritance;
import jakarta.persistence.InheritanceType;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Usuario del sistema (Documento de Modelo de Dominio §1.2 y
 * Modelo de Dominio Final.drawio.xml).
 *
 * <p>Raíz de la jerarquía de entidades mapeada con tablas unidas. Cada rol
 * mantiene su propia tabla relacionada directamente con {@code usuario}.</p>
 *
 * <p><b>Sobre la contraseña:</b> el Modelo de Dominio original incluía el atributo
 * {@code contrasena}, pero la tabla {@code usuario} del Documento de Modelo de Datos
 * no la almacena: la autenticación se delega al servicio de autenticación externo
 * (Supabase Auth, Documento de Arquitectura §3.3), que es quien la custodia. Por eso
 * la entidad no la lleva.</p>
 *
 */
@Entity
@Table(name = "usuario", schema = "public")
@Inheritance(strategy = InheritanceType.JOINED)
@Getter
@Setter
public class Usuario {

    /** Identificador técnico. */
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Documento de identidad (cédula). */
    @Column(name = "ci", nullable = false, columnDefinition = "character varying")
    private String dni;

    @Column(nullable = false, columnDefinition = "character varying")
    private String nombre;

    @Column(nullable = false, columnDefinition = "character varying")
    private String apellido;

    @Column(name = "fecha_nacimiento")
    private LocalDate fechaNacimiento;

    @Column(columnDefinition = "character varying")
    private String genero;

    @Column(columnDefinition = "character varying")
    private String domicilio;

    @Column(columnDefinition = "character varying")
    private String telefono;

    @Column(name = "email", nullable = false, columnDefinition = "character varying")
    private String correo;

    /** Estado de cuenta: la baja lógica usa este flag (RN-09, Documento de Requerimientos). */
    @Column(nullable = false)
    private boolean activo = true;

    @Column(name = "auth_id", unique = true)
    private UUID authId;

    /** Ruta del objeto en el bucket privado "perfiles" (nunca una URL); nula si no tiene foto. */
    @Column(name = "ruta_foto_perfil")
    private String rutaFotoPerfil;

    /** Verificación en dos pasos por correo (V13): opcional, la activa el propio usuario. */
    @Column(name = "dos_pasos_activo", nullable = false)
    private boolean dosPasosActivo = false;

    @Enumerated(EnumType.STRING)
    @Column(name = "tipo", nullable = false, columnDefinition = "character varying")
    private Perfil tipo;

    @PrePersist
    private void asignarTipoDeUsuario() {
        if (this instanceof Paciente) {
            tipo = Perfil.PACIENTE;
        } else if (this instanceof Medico) {
            tipo = Perfil.MEDICO;
        } else if (this instanceof Administrador) {
            tipo = Perfil.ADMINISTRADOR;
        } else if (this instanceof Funcionario) {
            tipo = Perfil.FUNCIONARIO;
        }
    }

    public void setDni(String dni) {
        this.dni = dni;
    }

    public void setDni(int dni) {
        this.dni = Integer.toString(dni);
    }
}
