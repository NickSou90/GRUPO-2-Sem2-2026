/**
 * Interfaces de acceso a datos (Spring Data JPA) de MediSync.
 *
 * <p>Repositorios 1:1 con las tablas del MER. Las subclases de Usuario
 * (Paciente, Medico, Funcionario, Administrador) no tienen repositorio propio:
 * carecen de atributos propios que justifiquen interfaces separadas, se consultan
 * por el discriminador de tipo a través de UsuarioRepository (herencia JPA)
 * y cada repositorio extra duplicaría el acceso a datos sin aportar trazabilidad.
 * La historia clínica tampoco tiene repositorio porque no se persiste
 * (concepto derivado de Consulta, según Documento de Modelo de Datos §2.2).</p>
 */
package com.grupo2_sem2_2026.medisync.repository;
