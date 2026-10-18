import 'package:flutter/material.dart';

import 'ui/compartidas/inicio/inicio_view.dart';
import 'ui/estilos/app_theme.dart';

class MediSyncApp extends StatelessWidget {
  const MediSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'mediSync',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro,
      home: const InicioView(),
    );
  }
}
