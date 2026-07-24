import 'package:flutter/material.dart';

import '../../../models/cliente.dart';
import '../../../repositories/cliente_repository.dart';

class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  final ClienteRepository _repository = ClienteRepository();
  final TextEditingController _pesquisaController = TextEditingController();

  List<Cliente> _todosClientes = [];
  List<Cliente> _clientes = [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregarClientes();
  }

  @override
  void dispose() {
    _pesquisaController.dispose();
    super.dispose();
  }

  Future<void> _carregarClientes() async {
    setState(() => _carregando = true);
    final lista = await _repository.listarTodos();
    if (!mounted) return;
    setState(() {
      _todosClientes = lista;
      _carregando = false;
    });
    _filtrarLocalmente();
  }

  /// Filtra a lista já carregada, sem ir ao Firestore de novo — é o que
  /// mantém a busca instantânea enquanto a pessoa digita.
  void _filtrarLocalmente() {
    final termo = _pesquisaController.text.trim().toLowerCase();
    setState(() {
      _clientes = termo.isEmpty
          ? _todosClientes
          : _todosClientes
              .where((c) => c.nome.toLowerCase().contains(termo) || c.telefone.contains(termo))
              .toList();
    });
  }

  Future<void> _abrirFormulario({Cliente? clienteExistente}) async {
    final resultado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _FormularioCliente(clienteExistente: clienteExistente),
    );
    if (resultado == true) {
      _carregarClientes();
    }
  }

  Future<void> _confirmarExclusao(Cliente cliente) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir cliente'),
        content: Text('Deseja excluir "${cliente.nome}"? Os veículos vinculados também serão removidos.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (confirmar == true && cliente.id != null) {
      await _repository.excluir(cliente.id!);
      _carregarClientes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clientes')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _abrirFormulario(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _pesquisaController,
              decoration: InputDecoration(
                hintText: 'Pesquisar por nome ou telefone',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _pesquisaController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _pesquisaController.clear();
                          _filtrarLocalmente();
                        },
                      ),
              ),
              onChanged: (_) => _filtrarLocalmente(),
            ),
          ),
          Expanded(
            child: _carregando
                ? const Center(child: CircularProgressIndicator())
                : _clientes.isEmpty
                    ? const Center(child: Text('Nenhum cliente cadastrado'))
                    : ListView.builder(
                        itemCount: _clientes.length,
                        itemBuilder: (context, index) {
                          final cliente = _clientes[index];
                          return Card(
                            child: ListTile(
                              leading: const CircleAvatar(child: Icon(Icons.person)),
                              title: Text(cliente.nome),
                              subtitle: Text(cliente.telefone),
                              trailing: PopupMenuButton<String>(
                                onSelected: (valor) {
                                  if (valor == 'editar') {
                                    _abrirFormulario(clienteExistente: cliente);
                                  } else if (valor == 'excluir') {
                                    _confirmarExclusao(cliente);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'editar', child: Text('Editar')),
                                  PopupMenuItem(value: 'excluir', child: Text('Excluir')),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _FormularioCliente extends StatefulWidget {
  final Cliente? clienteExistente;

  const _FormularioCliente({this.clienteExistente});

  @override
  State<_FormularioCliente> createState() => _FormularioClienteState();
}

class _FormularioClienteState extends State<_FormularioCliente> {
  final _formKey = GlobalKey<FormState>();
  final ClienteRepository _repository = ClienteRepository();

  late TextEditingController _nomeController;
  late TextEditingController _telefoneController;
  late TextEditingController _emailController;
  late TextEditingController _observacoesController;

  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final c = widget.clienteExistente;
    _nomeController = TextEditingController(text: c?.nome ?? '');
    _telefoneController = TextEditingController(text: c?.telefone ?? '');
    _emailController = TextEditingController(text: c?.email ?? '');
    _observacoesController = TextEditingController(text: c?.observacoes ?? '');
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _telefoneController.dispose();
    _emailController.dispose();
    _observacoesController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _salvando = true);

    final cliente = Cliente(
      id: widget.clienteExistente?.id,
      nome: _nomeController.text.trim(),
      telefone: _telefoneController.text.trim(),
      email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
      observacoes:
          _observacoesController.text.trim().isEmpty ? null : _observacoesController.text.trim(),
    );

    if (cliente.id == null) {
      await _repository.inserir(cliente);
    } else {
      await _repository.atualizar(cliente);
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final editando = widget.clienteExistente != null;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              editando ? 'Editar cliente' : 'Novo cliente',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nomeController,
              decoration: const InputDecoration(labelText: 'Nome *'),
              validator: (valor) => (valor == null || valor.trim().isEmpty) ? 'Informe o nome' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _telefoneController,
              decoration: const InputDecoration(labelText: 'Telefone *'),
              keyboardType: TextInputType.phone,
              validator: (valor) => (valor == null || valor.trim().isEmpty) ? 'Informe o telefone' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'E-mail'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _observacoesController,
              decoration: const InputDecoration(labelText: 'Observações'),
              maxLines: 2,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _salvando ? null : _salvar,
                child: _salvando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Salvar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
