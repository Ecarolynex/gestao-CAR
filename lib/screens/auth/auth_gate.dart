import 'package:flutter/material.dart';

import '../../core/services/auth_service.dart';
import '../home/home_screen.dart';
import 'login_screen.dart';

/// Escuta o estado de autenticação e mostra a tela certa: Login (se
/// deslogado) ou a Home do app (se já logado). Esta é a raiz de navegação
/// do app, usada como "home" do MaterialApp.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder(
      stream: authService.mudancasDeAutenticacao,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasData) {
          return const HomeScreen();
        }
        return const LoginScreen();
      },
    );
  }
}
