/**
 * Entidades JPA y tipos básicos de dominio de MediSync.
 *
 * <p>Contiene las entidades definidas en el Modelo de Dominio Final
 * (Modelo de Dominio Final.drawio.xml) y los enums cuyos valores se
 * documentan en el Documento de Modelo de Dominio (§2.4 restricciones
 * de estado y §2.5 acotamiento de dominio).</p>
 *
 * <p><b>Alcance del esqueleto:</b> atributos documentados, sin mapeo de
 * columnas ni relaciones técnicas — las referencias entre entidades llegan
 * con el mapeo JPA, donde también se decidirá la estrategia de herencia.</p>
 * <p>La historia clínica NO es una entidad: es un concepto calculado
 * (el conjunto de consultas del paciente), tal como lo aclara el Documento
 * de Modelo de Datos §2.2/2.3.8.</p>
 */
package com.grupo2_sem2_2026.medisync.model;
