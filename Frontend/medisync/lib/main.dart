import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'app.dart';
import 'data/services/proveedor_push_firebase.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Push (FCM) solo en Android; en la web queda `null` y la app no lo usa.
  final proveedorPush = await iniciarProveedorPush();
  // E2E Playwright (brief PW1 §4.4): con `--dart-define=E2E_SEMANTICS=1` el
  // árbol de semántica queda siempre activo; sin el define, nada cambia.
  if (const bool.fromEnvironment('E2E_SEMANTICS')) {
    SemanticsBinding.instance.ensureSemantics();
  }
  runApp(MediSyncApp(proveedorPush: proveedorPush));
}
