package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDate;

/**
 * Usuario del sistema (Documento de Modelo de Dominio §1.2 y
 * Modelo de Dominio Final.drawio.xml).
 *
 * <p>Raíz de la jerarquía de subclases (Paciente · Funcionario → Medico y
 * Administrador). En el mapeo JPA se decidirá la estrategia de herencia:
 * el Documento de Modelo de Datos usa tablas separadas por subclase
 * (usuario/paciente/funcionario/medico/administrador), lo que sugiere {@code JOINED}.</p>
 *
 * <p><b>Sobre la contraseña:</b> el Modelo de Dominio original incluía el atributo
 * {@code contrasena}, pero la tabla {@code usuario} del Documento de Modelo de Datos
 * no la almacena: la autenticación se delega al servicio de autenticación externo
 * (Supabase Auth, Documento de Arquitectura §3.3), que es quien la custodia. Por eso
 * la entidad no la lleva.</p>
 *
 * <p><b>Divergencia de nombres (a revisar al mapear):</b> el Modelo de Datos usa
 * {@code email}/{@code ci} donde el dominio dice {@code correo}/{@code dni}.</p>
 */
@Entity
@Getter
@Setter
public class Usuario {

    /** Identificador técnico. */
    private Long id;

    /** Documento de identidad (cédula). */
    private int dni;

    private String nombre;

    private String apellido;

    private LocalDate fechaNacimiento;

    private String genero;

    private String domicilio;

    private String telefono;

    private String correo;

    /** Estado de cuenta: la baja lógica usa este flag (RN-09, Documento de Requerimientos). */
    private boolean activo;
}
