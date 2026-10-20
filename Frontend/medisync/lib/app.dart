import 'package:flutter/material.dart';

import 'routing/app_router.dart';
import 'ui/estilos/app_theme.dart';

class MediSyncApp extends StatefulWidget {
  const MediSyncApp({super.key});

  @override
  State<MediSyncApp> createState() => _MediSyncAppState();
}

class _MediSyncAppState extends State<MediSyncApp> {
  late final _router = crearAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'mediSync',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro,
      routerConfig: _router,
    );
  }
}
