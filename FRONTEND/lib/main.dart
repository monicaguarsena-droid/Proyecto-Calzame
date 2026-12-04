import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:frontend/firebase_options.dart';
import 'package:frontend/pantallas/splash.dart';
import 'package:frontend/servicios/notificaciones_app.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await NotificacionesApp.inicializar();

  await Supabase.initialize(
    url: 'TU_SUPABASE_URL',
    anonKey: 'TU_SUPABASE_ANON_KEY',
  );

  runApp(const MyApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    NotificacionesApp.procesarNotificacionPendiente();
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: NotificacionesApp.navigatorKey,
      scaffoldMessengerKey: NotificacionesApp.scaffoldMessengerKey,
      home: PantallaInicio(),
    );
  }
}
