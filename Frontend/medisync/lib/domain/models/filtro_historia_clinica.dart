enum OrdenConsultasHistoria { ascendente, descendente }

extension OrdenConsultasHistoriaTransporte on OrdenConsultasHistoria {
  String get transporte =>
      this == OrdenConsultasHistoria.ascendente ? 'ASC' : 'DESC';
}
