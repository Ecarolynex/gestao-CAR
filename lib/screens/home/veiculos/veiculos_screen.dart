import 'package:flutter/material.dart';

import '../../../models/cliente.dart';
import '../../../models/veiculo.dart';
import '../../../repositories/cliente_repository.dart';
import '../../../repositories/veiculo_repository.dart';

class VeiculosScreen extends StatefulWidget {
  const VeiculosScreen({super.key});

  @override
  State<VeiculosScreen> createState() => _VeiculosScreenState();
}

class _VeiculosScreenState extends State<VeiculosScreen> {
  final VeiculoRepository _veiculoRepository = VeiculoRepository();
  final ClienteRepository _clienteRepository = ClienteRepository();
  final TextEditingController _pesquisaController = TextEditingController();

  List<Veiculo> _todosVeiculos = [];
  List<Veiculo> _veiculos = [];
  Map<String, Cliente> _clientesPorId = {};
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  @override
  void dispose() {
    _pesquisaController.dispose();
    super.dispose();
  }

  Future<void> _carregarDados() async {
    setState(() => _carregando = true);
    final veiculos = await _veiculoRepository.listarTodos();
    final clientes = await _clienteRepository.listarTodos();

    if (!mounted) return;
    setState(() {
      _todosVeiculos = veiculos;
      _clientesPorId = {for (final c in clientes) if (c.id != null) c.id!: c};
      _carregando = false;
    });
    _filtrarLocalmente();
  }

  /// Filtra a lista já carregada, sem ir ao Firestore de novo — é o que
  /// mantém a busca instantânea enquanto a pessoa digita.
  void _filtrarLocalmente() {
    final termo = _pesquisaController.text.trim().toLowerCase();
    setState(() {
      _veiculos = termo.isEmpty
          ? _todosVeiculos
          : _todosVeiculos
              .where((v) =>
                  v.placa.toLowerCase().contains(termo) ||
                  v.marca.toLowerCase().contains(termo) ||
                  v.modelo.toLowerCase().contains(termo))
              .toList();
    });
  }

  Future<void> _abrirFormulario({Veiculo? veiculoExistente}) async {
    if (_clientesPorId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cadastre um cliente antes de cadastrar um veículo.')),
      );
      return;
    }
    final resultado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _FormularioVeiculo(
        veiculoExistente: veiculoExistente,
        clientes: _clientesPorId.values.toList(),
      ),
    );
    if (resultado == true) {
      _carregarDados();
    }
  }

  Future<void> _confirmarExclusao(Veiculo veiculo) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir veículo'),
        content: Text('Deseja excluir o veículo "${veiculo.placa}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (confirmar == true && veiculo.id != null) {
      await _veiculoRepository.excluir(veiculo.id!);
      _carregarDados();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Veículos')),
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
              decoration: const InputDecoration(
                hintText: 'Pesquisar por placa, marca ou modelo',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => _filtrarLocalmente(),
            ),
          ),
          Expanded(
            child: _carregando
                ? const Center(child: CircularProgressIndicator())
                : _veiculos.isEmpty
                    ? const Center(child: Text('Nenhum veículo cadastrado'))
                    : ListView.builder(
                        itemCount: _veiculos.length,
                        itemBuilder: (context, index) {
                          final veiculo = _veiculos[index];
                          final cliente = _clientesPorId[veiculo.clienteId];
                          return Card(
                            child: ListTile(
                              leading: const CircleAvatar(child: Icon(Icons.directions_car)),
                              title: Text('${veiculo.placa} • ${veiculo.marca} ${veiculo.modelo}'),
                              subtitle: Text(
                                'Ano ${veiculo.ano} • ${cliente?.nome ?? "Cliente não encontrado"}',
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (valor) {
                                  if (valor == 'editar') {
                                    _abrirFormulario(veiculoExistente: veiculo);
                                  } else if (valor == 'excluir') {
                                    _confirmarExclusao(veiculo);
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

class _FormularioVeiculo extends StatefulWidget {
  final Veiculo? veiculoExistente;
  final List<Cliente> clientes;

  const _FormularioVeiculo({this.veiculoExistente, required this.clientes});

  @override
  State<_FormularioVeiculo> createState() => _FormularioVeiculoState();
}

class _FormularioVeiculoState extends State<_FormularioVeiculo> {
  final _formKey = GlobalKey<FormState>();
  final VeiculoRepository _repository = VeiculoRepository();

  late TextEditingController _placaController;
  late TextEditingController _marcaController;
  late TextEditingController _modeloController;
  late TextEditingController _anoController;

  Cliente? _clienteSelecionado;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final v = widget.veiculoExistente;
    _placaController = TextEditingController(text: v?.placa ?? '');
    _marcaController = TextEditingController(text: v?.marca ?? '');
    _modeloController = TextEditingController(text: v?.modelo ?? '');
    _anoController = TextEditingController(text: v?.ano.toString() ?? '');

    if (v != null) {
      for (final c in widget.clientes) {
        if (c.id == v.clienteId) {
          _clienteSelecionado = c;
          break;
        }
      }
    } else if (widget.clientes.length == 1) {
      _clienteSelecionado = widget.clientes.first;
    }
  }

  @override
  void dispose() {
    _placaController.dispose();
    _marcaController.dispose();
    _modeloController.dispose();
    _anoController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_clienteSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione o cliente do veículo')),
      );
      return;
    }
    setState(() => _salvando = true);

    final veiculo = Veiculo(
      id: widget.veiculoExistente?.id,
      clienteId: _clienteSelecionado!.id!,
      placa: _placaController.text.trim().toUpperCase(),
      marca: _marcaController.text.trim(),
      modelo: _modeloController.text.trim(),
      ano: int.parse(_anoController.text.trim()),
    );

    if (veiculo.id == null) {
      await _repository.inserir(veiculo);
    } else {
      await _repository.atualizar(veiculo);
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final editando = widget.veiculoExistente != null;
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
              editando ? 'Editar veículo' : 'Novo veículo',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<Cliente>(
              initialValue: _clienteSelecionado,
              decoration: const InputDecoration(labelText: 'Cliente *'),
              items: widget.clientes
                  .map((c) => DropdownMenuItem(value: c, child: Text(c.nome)))
                  .toList(),
              onChanged: (valor) => setState(() => _clienteSelecionado = valor),
              validator: (valor) => valor == null ? 'Selecione um cliente' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _placaController,
              decoration: const InputDecoration(labelText: 'Placa *'),
              textCapitalization: TextCapitalization.characters,
              validator: (valor) => (valor == null || valor.trim().isEmpty) ? 'Informe a placa' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _marcaController,
              decoration: const InputDecoration(labelText: 'Marca *'),
              validator: (valor) => (valor == null || valor.trim().isEmpty) ? 'Informe a marca' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _modeloController,
              decoration: const InputDecoration(labelText: 'Modelo *'),
              validator: (valor) => (valor == null || valor.trim().isEmpty) ? 'Informe o modelo' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _anoController,
              decoration: const InputDecoration(labelText: 'Ano *'),
              keyboardType: TextInputType.number,
              validator: (valor) {
                if (valor == null || valor.trim().isEmpty) return 'Informe o ano';
                if (int.tryParse(valor.trim()) == null) return 'Ano inválido';
                return null;
              },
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
