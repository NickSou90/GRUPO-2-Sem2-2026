part of 'auditoria_view.dart';

/// Pestaña «Accesos a historias clínicas» del registro de auditoría: quién
/// abrió qué historia clínica y los intentos denegados, filtrables por
/// cédula del paciente, resultado y fechas.
class AccesosHistoriaClinicaPanel extends StatefulWidget {
  const AccesosHistoriaClinicaPanel({
    super.key,
    this.repositorio,
    this.sesion,
    this.modelo,
  });

  final AccesosHistoriaClinicaRepository? repositorio;
  final SesionActual? sesion;

  /// Inyección para tests; por defecto se crea con [repositorio].
  final AccesosHistoriaClinicaViewModel? modelo;

  @override
  State<AccesosHistoriaClinicaPanel> createState() =>
      _AccesosHistoriaClinicaPanelState();
}

class _AccesosHistoriaClinicaPanelState
    extends State<AccesosHistoriaClinicaPanel> {
  late final AccesosHistoriaClinicaViewModel _modelo;
  late final bool _modeloPropio;
  final _cedulaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _modeloPropio = widget.modelo == null;
    _modelo =
        widget.modelo ??
        AccesosHistoriaClinicaViewModel(
          repositorio:
              widget.repositorio ??
              AccesosHistoriaClinicaRepositoryHttp(
                ApiClient(
                  tokenProvider: TokenProviderSesion(
                    widget.sesion ?? SesionActual(),
                  ),
                ),
              ),
        );
    _modelo.cargar();
  }

  @override
  void dispose() {
    _cedulaController.dispose();
    if (_modeloPropio) _modelo.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha({required bool desde}) async {
    final filtro = _modelo.filtro;
    final hoy = DateUtils.dateOnly(DateTime.now());
    final actual = desde ? filtro.desde : filtro.hasta;
    final elegida = await showDatePicker(
      context: context,
      initialDate: actual ?? hoy,
      firstDate: DateTime(hoy.year - 10),
      lastDate: hoy,
      helpText: desde
          ? textosActuales.admDesdeElDia
          : textosActuales.admHastaElDia,
      cancelText: textosActuales.comunCancelar,
      confirmText: textosActuales.comunAceptar,
    );
    if (elegida == null) return;
    desde ? _modelo.elegirDesde(elegida) : _modelo.elegirHasta(elegida);
  }

  void _limpiar() {
    _cedulaController.clear();
    _modelo.limpiarFiltros();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _modelo,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_filtros(), ..._resultados()],
      ),
    );
  }

  Widget _filtros() {
    final filtro = _modelo.filtro;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cedula = TextField(
          key: const ValueKey('filtro-accesos-cedula'),
          controller: _cedulaController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: textosActuales.admAccesosCedula,
            helperText: textosActuales.admAccesosCedulaAyuda,
            errorText: _modelo.cedulaIncompleta
                ? textosActuales.admAccesosCedulaAyuda
                : null,
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: _modelo.cambiarCedula,
        );
        final resultado = DropdownButtonFormField<String>(
          key: const ValueKey('filtro-accesos-resultado'),
          isExpanded: true,
          initialValue: switch (filtro.permitido) {
            null => 'todos',
            true => 'permitidos',
            false => 'denegados',
          },
          decoration: InputDecoration(
            labelText: textosActuales.admAccesosResultado,
          ),
          items: [
            DropdownMenuItem(
              value: 'todos',
              child: Text(textosActuales.admTodos),
            ),
            DropdownMenuItem(
              value: 'permitidos',
              child: Text(textosActuales.admAccesosPermitidos),
            ),
            DropdownMenuItem(
              value: 'denegados',
              child: Text(textosActuales.admAccesosDenegados),
            ),
          ],
          onChanged: (valor) => _modelo.elegirPermitido(switch (valor) {
            'permitidos' => true,
            'denegados' => false,
            _ => null,
          }),
        );
        final desde = _CampoFecha(
          key: const ValueKey('filtro-accesos-desde'),
          etiqueta: textosActuales.comunDesde,
          fecha: filtro.desde,
          onElegir: () => _elegirFecha(desde: true),
          onQuitar: () => _modelo.elegirDesde(null),
        );
        final hasta = _CampoFecha(
          key: const ValueKey('filtro-accesos-hasta'),
          etiqueta: textosActuales.comunHasta,
          fecha: filtro.hasta,
          onElegir: () => _elegirFecha(desde: false),
          onQuitar: () => _modelo.elegirHasta(null),
        );
        final limpiar = Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const ValueKey('accesos-limpiar-filtros'),
            onPressed: filtro.vacio ? null : _limpiar,
            child: Text(textosActuales.pacLimpiarFiltros),
          ),
        );

        if (constraints.maxWidth < 760) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cedula,
              const SizedBox(height: AppTheme.espacioMd),
              resultado,
              const SizedBox(height: AppTheme.espacioMd),
              desde,
              const SizedBox(height: AppTheme.espacioMd),
              hasta,
              limpiar,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: cedula),
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(flex: 2, child: resultado),
              ],
            ),
            const SizedBox(height: AppTheme.espacioMd),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: desde),
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(child: hasta),
              ],
            ),
            limpiar,
          ],
        );
      },
    );
  }

  List<Widget> _resultados() {
    final modelo = _modelo;
    final error = modelo.error;
    return [
      if (error != null) ...[
        const SizedBox(height: AppTheme.espacioSm),
        _AvisoError(texto: error),
        if (modelo.accesos.isEmpty) ...[
          const SizedBox(height: AppTheme.espacioMd),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: modelo.cargando ? null : modelo.cargar,
              icon: const Icon(Icons.refresh),
              label: Text(textosActuales.comunReintentar),
            ),
          ),
        ],
      ],
      if (modelo.cargando) ...[
        const SizedBox(height: AppTheme.espacioMd),
        const LinearProgressIndicator(),
      ],
      if (!modelo.cargando &&
          !modelo.cedulaIncompleta &&
          (error == null || modelo.accesos.isNotEmpty)) ...[
        const SizedBox(height: AppTheme.espacioMd),
        Text(
          textosActuales.admAccesosCantidad(modelo.total),
          style: AppTheme.textoAyudaCampo,
        ),
        const SizedBox(height: AppTheme.espacioSm),
        if (modelo.accesos.isEmpty)
          Tarjeta(
            padding: const EdgeInsets.all(AppTheme.espacioMd),
            child: Text(
              modelo.filtro.vacio
                  ? textosActuales.admSinAccesos
                  : textosActuales.admSinAccesosFiltros,
            ),
          )
        else
          Tarjeta(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.espacioMd,
              vertical: AppTheme.espacioSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (indice, acceso) in modelo.accesos.indexed) ...[
                  if (indice > 0) const Divider(height: 1),
                  FilaAccesoHistoriaClinica(
                    key: ValueKey('acceso-historia-${acceso.id}'),
                    acceso: acceso,
                  ),
                ],
              ],
            ),
          ),
        if (modelo.hayMas) ...[
          const SizedBox(height: AppTheme.espacioMd),
          Center(
            child: modelo.cargandoMas
                ? const CircularProgressIndicator()
                : OutlinedButton(
                    key: const ValueKey('accesos-cargar-mas'),
                    onPressed: modelo.cargarMas,
                    child: Text(textosActuales.admCargarMas),
                  ),
          ),
        ],
      ],
    ];
  }
}
