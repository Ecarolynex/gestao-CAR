import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Autenticação da oficina. Cada oficina é uma conta (e-mail + senha) no
/// Firebase Auth; ao cadastrar, também criamos o documento da oficina no
/// Firestore (oficinas/{uid}), onde ficam todos os dados daquela oficina.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> get mudancasDeAutenticacao => _auth.authStateChanges();

  User? get usuarioAtual => _auth.currentUser;

  Future<void> entrar({required String email, required String senha}) async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: senha);
  }

  Future<void> cadastrar({
    required String nomeOficina,
    required String email,
    required String senha,
  }) async {
    final credencial = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: senha,
    );

    final uid = credencial.user!.uid;
    await FirebaseFirestore.instance.collection('oficinas').doc(uid).set({
      'nome': nomeOficina.trim(),
      'email': email.trim(),
      'criadoEm': FieldValue.serverTimestamp(),
    });

    await credencial.user!.updateDisplayName(nomeOficina.trim());
  }

  Future<void> recuperarSenha({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> sair() async {
    await _auth.signOut();
  }

  /// Traduz os códigos de erro do Firebase Auth para mensagens em
  /// português, compreensíveis para quem está usando o app.
  String mensagemDeErro(FirebaseAuthException excecao) {
    switch (excecao.code) {
      case 'invalid-email':
        return 'E-mail inválido.';
      case 'user-disabled':
        return 'Esta conta foi desativada.';
      case 'user-not-found':
        return 'Não existe conta com esse e-mail.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-mail ou senha incorretos.';
      case 'email-already-in-use':
        return 'Já existe uma oficina cadastrada com esse e-mail.';
      case 'weak-password':
        return 'A senha precisa ter pelo menos 6 caracteres.';
      case 'network-request-failed':
        return 'Falha de conexão. Verifique sua internet.';
      case 'too-many-requests':
        return 'Muitas tentativas. Aguarde um pouco e tente de novo.';
      default:
        return 'Ocorreu um erro (${excecao.code}). Tente novamente.';
    }
  }
}
