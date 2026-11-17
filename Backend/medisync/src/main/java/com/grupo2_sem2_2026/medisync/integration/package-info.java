/**
 * Integraciones con servicios externos de MediSync.
 *
 * <p>Supabase Auth (autenticación), Resend (correo), Firebase Cloud Messaging
 * (notificaciones push) y Supabase Storage (archivos), según Documento de Arquitectura §3.3.
 * El backup diario (RF-36) no corre en el backend: lo hace el workflow
 * .github/workflows/backup-diario.yml.</p>
 * <p>Las clases están vacías en el esqueleto: sin clientes HTTP ni configuración.
 * La generación de la orden en PDF y las clases de seguridad se agregan más
 * adelante, cuando se cableen los servicios que las necesitan.</p>
 */
package com.grupo2_sem2_2026.medisync.integration;
