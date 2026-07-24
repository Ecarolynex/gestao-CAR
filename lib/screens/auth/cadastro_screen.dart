import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/services/auth_service.dart';

class CadastroScreen extends StatefulWidget {
  const CadastroScreen({super.key});

  @override
  State<CadastroScreen> createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();

  final _nomeOficinaController = TextEditingController();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  final _confirmarSenhaController = TextEditingController();

  bool _cadastrando = false;
  bool _senhaVisivel = false;

  @override
  void dispose() {
    _nomeOficinaController.dispose();
    _emailController.dispose();
    _senhaController.dispose();
    _confirmarSenhaController.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cadastrando = true);

    try {
      await _authService.cadastrar(
        nomeOficina: _nomeOficinaController.text,
        email: _emailController.text,
        senha: _senhaController.text,
      );
      if (!mounted) return;

      // Guarda a referência ao ScaffoldMessenger ANTES de fechar a tela,
      // pois depois do pop o context desta tela deixa de ser válido.
      final mensageiro = ScaffoldMessenger.of(context);

      // Fecha a tela de cadastro e volta pra raiz — só assim o AuthGate
      // (que já trocou para HomeScreen por trás) fica visível.
      Navigator.of(context).popUntil((route) => route.isFirst);

      mensageiro.showSnackBar(
        const SnackBar(
            content: Text('Oficina cadastrada com sucesso! Bem-vindo(a).')),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_authService.mensagemDeErro(e))),
      );
    } finally {
      if (mounted) setState(() => _cadastrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cadastrar oficina')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Crie a conta da sua oficina',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Seus dados ficam isolados — só sua oficina tem acesso.',
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _nomeOficinaController,
                      decoration:
                          const InputDecoration(labelText: 'Nome da oficina *'),
                      validator: (valor) =>
                          (valor == null || valor.trim().isEmpty)
                              ? 'Informe o nome da oficina'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(labelText: 'E-mail *'),
                      keyboardType: TextInputType.emailAddress,
                      validator: (valor) =>
                          (valor == null || valor.trim().isEmpty)
                              ? 'Informe o e-mail'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _senhaController,
                      decoration: InputDecoration(
                        labelText: 'Senha *',
                        suffixIcon: IconButton(
                          icon: Icon(_senhaVisivel
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: () =>
                              setState(() => _senhaVisivel = !_senhaVisivel),
                        ),
                      ),
                      obscureText: !_senhaVisivel,
                      validator: (valor) {
                        if (valor == null || valor.isEmpty) {
                          return 'Informe a senha';
                        }
                        if (valor.length < 6) {
                          return 'Mínimo de 6 caracteres';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirmarSenhaController,
                      decoration:
                          const InputDecoration(labelText: 'Confirmar senha *'),
                      obscureText: !_senhaVisivel,
                      validator: (valor) {
                        if (valor != _senhaController.text) {
                          return 'As senhas não coincidem';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _cadastrando ? null : _cadastrar,
                      child: _cadastrando
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Criar conta'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
