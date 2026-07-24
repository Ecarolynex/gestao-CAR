import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/auth/auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Mantém um cache local maior: leituras repetidas da mesma coleção (ex.:
  // reabrir uma tela) usam o que já está em memória em vez de esperar uma
  // nova ida ao servidor.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  runApp(const GestaoCarApp());
}

class GestaoCarApp extends StatelessWidget {
  const GestaoCarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.modoTema,
      builder: (context, modo, _) {
        return MaterialApp(
          title: 'GestãoCAR',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: modo,
          home: const AuthGate(),
        );
      },
    );
  }
}
