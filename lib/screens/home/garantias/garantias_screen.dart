import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/garantia.dart';
import '../../../models/servico.dart';
import '../../../models/veiculo.dart';
import '../../../repositories/garantia_repository.dart';
import '../../../repositories/servico_repository.dart';
import '../../../repositories/veiculo_repository.dart';

class GarantiasScreen extends StatefulWidget {
  const GarantiasScreen({super.key});

  @override
  State<GarantiasScreen> createState() => _GarantiasScreenState();
}

class _GarantiasScreenState extends State<GarantiasScreen> {
  final GarantiaRepository _repository = GarantiaRepository();
  final VeiculoRepository _veiculoRepository = VeiculoRepository();
  final ServicoRepository _servicoRepository = ServicoRepository();
  final TextEditingController _pesquisaController = TextEditingController();

  List<Garantia> _todasGarantias = [];
  List<Garantia> _garantias = [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregarGarantias();
  }

  @override
  void dispose() {
    _pesquisaController.dispose();
    super.dispose();
  }

  Future<void> _carregarGarantias() async {
    setState(() => _carregando = true);
    final lista = await _repository.listarTodas();
    if (!mounted) return;
    setState(() {
      _todasGarantias = lista;
      _carregando = false;
    });
    _filtrarLocalmente();
  }

  /// Filtra a lista já carregada, sem ir ao Firestore de novo — é o que
  /// mantém a busca instantânea enquanto a pessoa digita.
  void _filtrarLocalmente() {
    final termo = _pesquisaController.text.trim().toLowerCase();
    setState(() {
      _garantias = termo.isEmpty
          ? _todasGarantias
          : _todasGarantias
              .where((g) =>
                  (g.veiculoDescricao ?? '').toLowerCase().contains(termo) ||
                  (g.servicoNome ?? '').toLowerCase().contains(termo) ||
                  g.descricao.toLowerCase().contains(termo))
              .toList();
    });
  }

  Future<void> _abrirFormulario() async {
    final veiculos = await _veiculoRepository.listarTodos();
    final servicos = await _servicoRepository.listarTodos();

    if (veiculos.isEmpty || servicos.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cadastre ao menos um veículo e um serviço antes de registrar uma garantia.'),
        ),
      );
      return;
    }

    if (!mounted) return;
    final resultado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _FormularioGarantia(veiculos: veiculos, servicos: servicos),
    );
    if (resultado == true) {
      _carregarGarantias();
    }
  }

  Future<void> _confirmarExclusao(Garantia garantia) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir garantia'),
        content: const Text('Deseja excluir esta garantia?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (confirmar == true && garantia.id != null) {
      await _repository.excluir(garantia.id!);
      _carregarGarantias();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Garantias')),
      floatingActionButton: FloatingActionButton(
        onPressed: _abrirFormulario,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _pesquisaController,
              decoration: InputDecoration(
                hintText: 'Pesquisar por placa, cliente ou serviço',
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
                : _garantias.isEmpty
                    ? const Center(child: Text('Nenhuma garantia encontrada'))
                    : ListView.builder(
                        itemCount: _garantias.length,
                        itemBuilder: (context, index) {
                          final garantia = _garantias[index];
                          final config = _configVisualStatus(garantia.status);
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: config.cor.withValues(alpha: 0.15),
                                child: Icon(config.icone, color: config.cor),
                              ),
                              title: Text(garantia.veiculoDescricao ?? 'Veículo #${garantia.veiculoId}'),
                              subtitle: Text(
                                '${garantia.servicoNome ?? "Serviço"} • Vence em '
                                '${_formatarData(garantia.dataVencimento)}',
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: config.cor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      config.rotulo,
                                      style: TextStyle(
                                        color: config.cor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 20),
                                    onPressed: () => _confirmarExclusao(garantia),
                                  ),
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

  String _formatarData(DateTime data) {
    return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
  }

  _ConfigStatus _configVisualStatus(StatusGarantia status) {
    switch (status) {
      case StatusGarantia.ativa:
        return _ConfigStatus('Ativa', AppTheme.corSucesso, Icons.check_circle);
      case StatusGarantia.proximaVencimento:
        return _ConfigStatus('A vencer', AppTheme.corAlerta, Icons.schedule);
      case StatusGarantia.vencida:
        return _ConfigStatus('Vencida', AppTheme.corErro, Icons.cancel);
    }
  }
}

class _ConfigStatus {
  final String rotulo;
  final Color cor;
  final IconData icone;

  _ConfigStatus(this.rotulo, this.cor, this.icone);
}

class _FormularioGarantia extends StatefulWidget {
  final List<Veiculo> veiculos;
  final List<Servico> servicos;

  const _FormularioGarantia({required this.veiculos, required this.servicos});

  @override
  State<_FormularioGarantia> createState() => _FormularioGarantiaState();
}

class _FormularioGarantiaState extends State<_FormularioGarantia> {
  final _formKey = GlobalKey<FormState>();
  final GarantiaRepository _repository = GarantiaRepository();

  late TextEditingController _descricaoController;
  late TextEditingController _prazoController;

  Veiculo? _veiculoSelecionado;
  Servico? _servicoSelecionado;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _descricaoController = TextEditingController();
    _prazoController = TextEditingController(text: '90');
    if (widget.veiculos.length == 1) _veiculoSelecionado = widget.veiculos.first;
    if (widget.servicos.length == 1) {
      _servicoSelecionado = widget.servicos.first;
      _descricaoController.text = widget.servicos.first.nome;
    }
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _prazoController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_veiculoSelecionado == null || _servicoSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione o veículo e o serviço')),
      );
      return;
    }
    setState(() => _salvando = true);

    final prazoValidadeDias = int.parse(_prazoController.text.trim());
    final dataInicio = DateTime.now();
    final dataVencimento = dataInicio.add(Duration(days: prazoValidadeDias));

    await _repository.inserir(
      Garantia(
        veiculoId: _veiculoSelecionado!.id!,
        servicoId: _servicoSelecionado!.id!,
        descricao: _descricaoController.text.trim(),
        dataInicio: dataInicio,
        prazoValidadeDias: prazoValidadeDias,
        dataVencimento: dataVencimento,
      ),
    );

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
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
            const Text(
              'Nova garantia',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<Veiculo>(
              initialValue: _veiculoSelecionado,
              decoration: const InputDecoration(labelText: 'Veículo *'),
              items: widget.veiculos
                  .map((v) => DropdownMenuItem(value: v, child: Text('${v.placa} - ${v.marca} ${v.modelo}')))
                  .toList(),
              onChanged: (valor) => setState(() => _veiculoSelecionado = valor),
              validator: (valor) => valor == null ? 'Selecione o veículo' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Servico>(
              initialValue: _servicoSelecionado,
              decoration: const InputDecoration(labelText: 'Serviço executado *'),
              items: widget.servicos
                  .map((s) => DropdownMenuItem(value: s, child: Text(s.nome)))
                  .toList(),
              onChanged: (valor) => setState(() {
                _servicoSelecionado = valor;
                if (valor != null && _descricaoController.text.trim().isEmpty) {
                  _descricaoController.text = valor.nome;
                }
              }),
              validator: (valor) => valor == null ? 'Selecione o serviço' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descricaoController,
              decoration: const InputDecoration(labelText: 'Descrição da garantia *'),
              maxLines: 2,
              validator: (valor) => (valor == null || valor.trim().isEmpty) ? 'Informe a descrição' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _prazoController,
              decoration: const InputDecoration(labelText: 'Prazo de validade (dias) *'),
              keyboardType: TextInputType.number,
              validator: (valor) {
                if (valor == null || valor.trim().isEmpty) return 'Informe o prazo';
                if (int.tryParse(valor.trim()) == null) return 'Prazo inválido';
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
