import 'package:flutter/material.dart';

import 'app.dart';
import 'data/services/proveedor_push_firebase.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Push (FCM) solo en Android; en la web queda `null` y la app no lo usa.
  final proveedorPush = await iniciarProveedorPush();
  runApp(MediSyncApp(proveedorPush: proveedorPush));
}
