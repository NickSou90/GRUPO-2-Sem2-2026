package com.grupo2_sem2_2026.medisync.service;

import org.springframework.stereotype.Service;

/**
 * Historia clínica del paciente (Documento de Diseño §2.1.3). La historia no
 * se persiste: es derivada del conjunto de consultas del paciente (Documento
 * de Modelo de Datos §2.2), por lo que este servicio la construye a partir de
 * ConsultaRepository. Registra consultas y expone listado y detalle. Firmas
 * según el Diagrama de Clases de Diseño(Servicios): se agregan en la pasada
 * posterior.
 */
@Service
public class HistoriaClinicaService {
}
