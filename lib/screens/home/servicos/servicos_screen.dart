import 'package:flutter/material.dart';

import '../../../models/servico.dart';
import '../../../repositories/servico_repository.dart';

class ServicosScreen extends StatefulWidget {
  const ServicosScreen({super.key});

  @override
  State<ServicosScreen> createState() => _ServicosScreenState();
}

class _ServicosScreenState extends State<ServicosScreen> {
  final ServicoRepository _repository = ServicoRepository();
  final TextEditingController _pesquisaController = TextEditingController();

  List<Servico> _todosServicos = [];
  List<Servico> _servicos = [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregarServicos();
  }

  @override
  void dispose() {
    _pesquisaController.dispose();
    super.dispose();
  }

  Future<void> _carregarServicos() async {
    setState(() => _carregando = true);
    final lista = await _repository.listarTodos();
    if (!mounted) return;
    setState(() {
      _todosServicos = lista;
      _carregando = false;
    });
    _filtrarLocalmente();
  }

  /// Filtra a lista já carregada, sem ir ao Firestore de novo — é o que
  /// mantém a busca instantânea enquanto a pessoa digita.
  void _filtrarLocalmente() {
    final termo = _pesquisaController.text.trim().toLowerCase();
    setState(() {
      _servicos = termo.isEmpty
          ? _todosServicos
          : _todosServicos.where((s) => s.nome.toLowerCase().contains(termo)).toList();
    });
  }

  Future<void> _abrirFormulario({Servico? servicoExistente}) async {
    final resultado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _FormularioServico(servicoExistente: servicoExistente),
    );
    if (resultado == true) {
      _carregarServicos();
    }
  }

  Future<void> _confirmarExclusao(Servico servico) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir serviço'),
        content: Text('Deseja excluir "${servico.nome}" do catálogo?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (confirmar == true && servico.id != null) {
      await _repository.excluir(servico.id!);
      _carregarServicos();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Serviços')),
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
                hintText: 'Pesquisar serviço',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => _filtrarLocalmente(),
            ),
          ),
          Expanded(
            child: _carregando
                ? const Center(child: CircularProgressIndicator())
                : _servicos.isEmpty
                    ? const Center(child: Text('Nenhum serviço cadastrado'))
                    : ListView.builder(
                        itemCount: _servicos.length,
                        itemBuilder: (context, index) {
                          final servico = _servicos[index];
                          return Card(
                            child: ListTile(
                              leading: const CircleAvatar(child: Icon(Icons.build)),
                              title: Text(servico.nome),
                              subtitle: Text(
                                'R\$ ${servico.valorPadrao.toStringAsFixed(2)}'
                                '${servico.descricao != null && servico.descricao!.isNotEmpty ? " • ${servico.descricao}" : ""}',
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (valor) {
                                  if (valor == 'editar') {
                                    _abrirFormulario(servicoExistente: servico);
                                  } else if (valor == 'excluir') {
                                    _confirmarExclusao(servico);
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

class _FormularioServico extends StatefulWidget {
  final Servico? servicoExistente;

  const _FormularioServico({this.servicoExistente});

  @override
  State<_FormularioServico> createState() => _FormularioServicoState();
}

class _FormularioServicoState extends State<_FormularioServico> {
  final _formKey = GlobalKey<FormState>();
  final ServicoRepository _repository = ServicoRepository();

  late TextEditingController _nomeController;
  late TextEditingController _descricaoController;
  late TextEditingController _valorController;

  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final s = widget.servicoExistente;
    _nomeController = TextEditingController(text: s?.nome ?? '');
    _descricaoController = TextEditingController(text: s?.descricao ?? '');
    _valorController = TextEditingController(text: s?.valorPadrao.toStringAsFixed(2) ?? '');
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _descricaoController.dispose();
    _valorController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _salvando = true);

    final valorNormalizado = _valorController.text.trim().replaceAll(',', '.');

    final servico = Servico(
      id: widget.servicoExistente?.id,
      nome: _nomeController.text.trim(),
      descricao: _descricaoController.text.trim().isEmpty ? null : _descricaoController.text.trim(),
      valorPadrao: double.parse(valorNormalizado),
    );

    if (servico.id == null) {
      await _repository.inserir(servico);
    } else {
      await _repository.atualizar(servico);
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final editando = widget.servicoExistente != null;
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
              editando ? 'Editar serviço' : 'Novo serviço',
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
              controller: _descricaoController,
              decoration: const InputDecoration(labelText: 'Descrição'),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _valorController,
              decoration: const InputDecoration(labelText: 'Valor padrão (R\$) *', prefixText: 'R\$ '),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (valor) {
                if (valor == null || valor.trim().isEmpty) return 'Informe o valor';
                final normalizado = valor.trim().replaceAll(',', '.');
                if (double.tryParse(normalizado) == null) return 'Valor inválido';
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
