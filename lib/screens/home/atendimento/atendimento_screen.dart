import 'dart:async';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/documento_service.dart';
import '../../../core/services/servico_orquestrador.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/atendimento.dart';
import '../../../models/cliente.dart';
import '../../../models/servico.dart';
import '../../../models/veiculo.dart';
import '../../../repositories/servico_repository.dart';

/// Um serviço já adicionado ao atendimento, ainda no formulário (não salvo).
class _ItemFormulario {
  final Servico servico;
  final double valor;
  final bool geraGarantia;
  final int? prazoGarantiaDias;

  const _ItemFormulario({
    required this.servico,
    required this.valor,
    this.geraGarantia = false,
    this.prazoGarantiaDias,
  });
}

class AtendimentoScreen extends StatefulWidget {
  const AtendimentoScreen({super.key});

  @override
  State<AtendimentoScreen> createState() => _AtendimentoScreenState();
}

class _AtendimentoScreenState extends State<AtendimentoScreen> {
  final _formKey = GlobalKey<FormState>();
  final ServicoOrquestrador _orquestrador = ServicoOrquestrador();
  final ServicoRepository _servicoRepository = ServicoRepository();
  final DocumentoService _documentoService = DocumentoService();

  final _placaController = TextEditingController();
  final _clienteController = TextEditingController();
  final _telefoneController = TextEditingController();
  final _marcaController = TextEditingController();
  final _modeloController = TextEditingController();
  final _anoController = TextEditingController();

  List<Servico> _servicos = [];
  final List<_ItemFormulario> _itens = [];
  TipoAtendimento _tipo = TipoAtendimento.servico;
  DateTime _dataAtendimento = DateTime.now();

  bool _veiculoEncontrado = false;
  bool _buscandoPlaca = false;
  bool _salvando = false;
  Timer? _debouncePlaca;

  double get _valorTotal => _itens.fold(0, (total, item) => total + item.valor);

  @override
  void initState() {
    super.initState();
    _carregarServicos();
  }

  @override
  void dispose() {
    _debouncePlaca?.cancel();
    _placaController.dispose();
    _clienteController.dispose();
    _telefoneController.dispose();
    _marcaController.dispose();
    _modeloController.dispose();
    _anoController.dispose();
    super.dispose();
  }

  Future<void> _carregarServicos() async {
    final lista = await _servicoRepository.listarTodos();
    if (!mounted) return;
    setState(() => _servicos = lista);
  }

  /// Espera a pessoa parar de digitar por um instante antes de consultar o
  /// Firestore — sem isso, cada letra digitada na placa disparava uma
  /// consulta nova.
  void _aoDigitarPlaca(String valor) {
    _debouncePlaca?.cancel();
    _debouncePlaca = Timer(const Duration(milliseconds: 500), _buscarPorPlaca);
  }

  Future<void> _buscarPorPlaca() async {
    final placa = _placaController.text.trim();
    if (placa.length < 5) return;

    setState(() => _buscandoPlaca = true);
    final resultado = await _orquestrador.buscarVeiculoPorPlaca(placa);
    if (!mounted) return;

    if (resultado != null) {
      setState(() {
        _clienteController.text = resultado.cliente.nome;
        _telefoneController.text = resultado.cliente.telefone;
        _marcaController.text = resultado.veiculo.marca;
        _modeloController.text = resultado.veiculo.modelo;
        _anoController.text = resultado.veiculo.ano.toString();
        _veiculoEncontrado = true;
        _buscandoPlaca = false;
      });
    } else {
      setState(() {
        _veiculoEncontrado = false;
        _buscandoPlaca = false;
      });
    }
  }

  void _limparVeiculoEncontrado() {
    setState(() {
      _veiculoEncontrado = false;
      _clienteController.clear();
      _telefoneController.clear();
      _marcaController.clear();
      _modeloController.clear();
      _anoController.clear();
    });
  }

  Future<void> _selecionarData() async {
    final selecionada = await showDatePicker(
      context: context,
      initialDate: _dataAtendimento,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selecionada != null) {
      setState(() {
        _dataAtendimento = DateTime(
          selecionada.year,
          selecionada.month,
          selecionada.day,
          _dataAtendimento.hour,
          _dataAtendimento.minute,
        );
      });
    }
  }

  String _formatarData(DateTime data) {
    return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
  }

  Future<void> _abrirAdicionarItem() async {
    final resultado = await showModalBottomSheet<_ItemFormulario>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _FormularioItemServico(servicosIniciais: _servicos),
    );

    if (resultado != null) {
      setState(() => _itens.add(resultado));
    }
    // Garante que qualquer serviço novo criado durante a adição
    // apareça também da próxima vez que o dropdown for aberto.
    _carregarServicos();
  }

  void _removerItem(int index) {
    setState(() => _itens.removeAt(index));
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_itens.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Adicione pelo menos um serviço')),
      );
      return;
    }
    setState(() => _salvando = true);

    final tipoSalvo = _tipo;
    final dataSalva = _dataAtendimento;
    final itensSalvos = List<_ItemFormulario>.from(_itens);
    final valorTotalSalvo = _valorTotal;

    final clienteParaDocumento = Cliente(
      nome: _clienteController.text.trim(),
      telefone: _telefoneController.text.trim(),
    );
    final veiculoParaDocumento = Veiculo(
      clienteId: '',
      placa: _placaController.text.trim().toUpperCase(),
      marca: _marcaController.text.trim(),
      modelo: _modeloController.text.trim(),
      ano: int.parse(_anoController.text.trim()),
    );

    try {
      await _orquestrador
          .registrarAtendimento(
            placa: _placaController.text.trim(),
            nomeCliente: _clienteController.text.trim(),
            telefoneCliente: _telefoneController.text.trim(),
            marca: _marcaController.text.trim(),
            modelo: _modeloController.text.trim(),
            ano: int.parse(_anoController.text.trim()),
            tipo: tipoSalvo,
            data: dataSalva,
            itens: itensSalvos
                .map((item) => ItemAtendimentoEntrada(
                      servicoId: item.servico.id!,
                      valor: item.valor,
                      geraGarantia: item.geraGarantia,
                      prazoGarantiaDias: item.prazoGarantiaDias,
                    ))
                .toList(),
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is TimeoutException
                ? 'A internet está muito lenta e o salvamento não terminou a tempo. Verifique a conexão e tente de novo.'
                : 'Não foi possível salvar: $e',
          ),
          duration: const Duration(seconds: 6),
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _salvando = false);

    _limparFormulario();

    if (!mounted) return;
    await _mostrarOpcoesPosSalvar(
      tipo: tipoSalvo,
      cliente: clienteParaDocumento,
      veiculo: veiculoParaDocumento,
      itens: itensSalvos,
      valorTotal: valorTotalSalvo,
      data: dataSalva,
    );
  }

  void _limparFormulario() {
    _formKey.currentState!.reset();
    _placaController.clear();
    _limparVeiculoEncontrado();
    setState(() {
      _itens.clear();
      _tipo = TipoAtendimento.servico;
      _dataAtendimento = DateTime.now();
    });
  }

  Future<void> _mostrarOpcoesPosSalvar({
    required TipoAtendimento tipo,
    required Cliente cliente,
    required Veiculo veiculo,
    required List<_ItemFormulario> itens,
    required double valorTotal,
    required DateTime data,
  }) async {
    final tituloDocumento = tipo == TipoAtendimento.servico ? 'Ordem de Serviço' : 'Orçamento';
    final dataAtendimento = data;

    final itensDocumento = itens
        .map(
          (item) => ItemDocumento(
            servicoNome: item.servico.nome,
            valor: item.valor,
            dataVencimentoGarantia: (tipo == TipoAtendimento.servico &&
                    item.geraGarantia &&
                    item.prazoGarantiaDias != null)
                ? dataAtendimento.add(Duration(days: item.prazoGarantiaDias!))
                : null,
          ),
        )
        .toList();

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (bottomSheetContext) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.check_circle, color: AppTheme.corSucesso),
                  const SizedBox(width: 8),
                  Text(
                    tipo == TipoAtendimento.servico
                        ? 'Serviço registrado com sucesso!'
                        : 'Orçamento registrado com sucesso!',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.picture_as_pdf),
                  label: Text('Gerar PDF ($tituloDocumento)'),
                  onPressed: () => _gerarEAbrirPdf(
                    titulo: tituloDocumento,
                    cliente: cliente,
                    veiculo: veiculo,
                    itens: itensDocumento,
                    valorTotal: valorTotal,
                    data: dataAtendimento,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.chat),
                  label: const Text('Enviar no WhatsApp'),
                  onPressed: () => _abrirWhatsApp(
                    tituloDocumento: tituloDocumento,
                    cliente: cliente,
                    veiculo: veiculo,
                    itens: itensDocumento,
                    valorTotal: valorTotal,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(bottomSheetContext),
                  child: const Text('Concluir'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _gerarEAbrirPdf({
    required String titulo,
    required Cliente cliente,
    required Veiculo veiculo,
    required List<ItemDocumento> itens,
    required double valorTotal,
    required DateTime data,
  }) async {
    try {
      final bytes = await _documentoService.gerarDocumentoPdf(
        titulo: titulo,
        cliente: cliente,
        veiculo: veiculo,
        itens: itens,
        valorTotal: valorTotal,
        data: data,
      );
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: '$titulo - ${veiculo.placa}.pdf',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível gerar o PDF: $e')),
      );
    }
  }

  Future<void> _abrirWhatsApp({
    required String tituloDocumento,
    required Cliente cliente,
    required Veiculo veiculo,
    required List<ItemDocumento> itens,
    required double valorTotal,
  }) async {
    final mensagem = _documentoService.gerarMensagemWhatsApp(
      tituloDocumento: tituloDocumento,
      cliente: cliente,
      veiculo: veiculo,
      itens: itens,
      valorTotal: valorTotal,
    );
    final link = _documentoService.montarLinkWhatsApp(telefone: cliente.telefone, mensagem: mensagem);

    final abriu = await launchUrl(link, mode: LaunchMode.externalApplication);
    if (!abriu && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o WhatsApp.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Novo Atendimento')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Veículo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _placaController,
                      decoration: InputDecoration(
                        labelText: 'Placa *',
                        suffixIcon: _buscandoPlaca
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                            : (_veiculoEncontrado
                                ? const Icon(Icons.check_circle, color: AppTheme.corSucesso)
                                : null),
                      ),
                      textCapitalization: TextCapitalization.characters,
                      onChanged: _aoDigitarPlaca,
                      validator: (valor) =>
                          (valor == null || valor.trim().isEmpty) ? 'Informe a placa' : null,
                    ),
                    if (_veiculoEncontrado)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Veículo e cliente encontrados automaticamente',
                                style: TextStyle(color: AppTheme.corSucesso, fontSize: 12),
                              ),
                            ),
                            TextButton(
                              onPressed: _limparVeiculoEncontrado,
                              child: const Text('Trocar'),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _clienteController,
                      readOnly: _veiculoEncontrado,
                      decoration: const InputDecoration(labelText: 'Cliente *'),
                      validator: (valor) =>
                          (valor == null || valor.trim().isEmpty) ? 'Informe o cliente' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _telefoneController,
                      readOnly: _veiculoEncontrado,
                      decoration: const InputDecoration(labelText: 'Telefone *'),
                      keyboardType: TextInputType.phone,
                      validator: (valor) =>
                          (valor == null || valor.trim().isEmpty) ? 'Informe o telefone' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _marcaController,
                            readOnly: _veiculoEncontrado,
                            decoration: const InputDecoration(labelText: 'Marca *'),
                            validator: (valor) =>
                                (valor == null || valor.trim().isEmpty) ? 'Obrigatório' : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _modeloController,
                            readOnly: _veiculoEncontrado,
                            decoration: const InputDecoration(labelText: 'Modelo *'),
                            validator: (valor) =>
                                (valor == null || valor.trim().isEmpty) ? 'Obrigatório' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _anoController,
                      readOnly: _veiculoEncontrado,
                      decoration: const InputDecoration(labelText: 'Ano *'),
                      keyboardType: TextInputType.number,
                      validator: (valor) {
                        if (valor == null || valor.trim().isEmpty) return 'Informe o ano';
                        if (int.tryParse(valor.trim()) == null) return 'Ano inválido';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tipo de atendimento',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    RadioGroup<TipoAtendimento>(
                      groupValue: _tipo,
                      onChanged: (valor) => setState(() => _tipo = valor!),
                      child: Row(
                        children: const [
                          Expanded(
                            child: RadioListTile<TipoAtendimento>(
                              contentPadding: EdgeInsets.zero,
                              title: Text('Serviço'),
                              value: TipoAtendimento.servico,
                            ),
                          ),
                          Expanded(
                            child: RadioListTile<TipoAtendimento>(
                              contentPadding: EdgeInsets.zero,
                              title: Text('Orçamento'),
                              value: TipoAtendimento.orcamento,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _selecionarData,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today, size: 20, color: AppTheme.corPrimaria),
                            const SizedBox(width: 12),
                            Text(
                              'Data do serviço: ${_formatarData(_dataAtendimento)}',
                              style: const TextStyle(fontSize: 14),
                            ),
                            const Spacer(),
                            const Icon(Icons.edit, size: 16, color: Colors.black45),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Serviços', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ),
                        OutlinedButton.icon(
                          onPressed: _abrirAdicionarItem,
                          icon: const Icon(Icons.add),
                          label: const Text('Adicionar'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_itens.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Nenhum serviço adicionado ainda',
                          style: TextStyle(color: Colors.black54),
                        ),
                      )
                    else ...[
                      ..._itens.asMap().entries.map((entrada) {
                        final index = entrada.key;
                        final item = entrada.value;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.build_circle_outlined, color: AppTheme.corPrimaria),
                          title: Text(item.servico.nome),
                          subtitle: Text(
                            'R\$ ${item.valor.toStringAsFixed(2)}'
                            '${item.geraGarantia ? " • Garantia ${item.prazoGarantiaDias} dias" : ""}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _removerItem(index),
                          ),
                        );
                      }),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total', style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                            'R\$ ${_valorTotal.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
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
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet para adicionar um serviço ao atendimento. Permite escolher
/// um serviço já cadastrado ou criar um novo na hora (sem sair da tela).
class _FormularioItemServico extends StatefulWidget {
  final List<Servico> servicosIniciais;

  const _FormularioItemServico({required this.servicosIniciais});

  @override
  State<_FormularioItemServico> createState() => _FormularioItemServicoState();
}

class _FormularioItemServicoState extends State<_FormularioItemServico> {
  final ServicoRepository _servicoRepository = ServicoRepository();
  final _valorController = TextEditingController();

  late List<Servico> _servicosDisponiveis;
  Servico? _servicoSelecionado;
  bool _geraGarantia = false;
  int _prazoGarantiaDias = 90;

  static const List<int> _opcoesValidade = [30, 60, 90, 180, 365];

  @override
  void initState() {
    super.initState();
    _servicosDisponiveis = List<Servico>.from(widget.servicosIniciais);
  }

  @override
  void dispose() {
    _valorController.dispose();
    super.dispose();
  }

  Future<void> _abrirNovoServicoInline() async {
    final nomeController = TextEditingController();
    final valorPadraoController = TextEditingController();

    final criado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Novo serviço no catálogo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nomeController,
              decoration: const InputDecoration(labelText: 'Nome do serviço *'),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: valorPadraoController,
              decoration: const InputDecoration(labelText: 'Valor padrão (R\$)', prefixText: 'R\$ '),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Criar')),
        ],
      ),
    );

    if (criado != true) return;
    if (nomeController.text.trim().isEmpty) return;

    final valorPadrao =
        double.tryParse(valorPadraoController.text.trim().replaceAll(',', '.')) ?? 0.0;

    final novoId = await _servicoRepository.inserir(
      Servico(nome: nomeController.text.trim(), valorPadrao: valorPadrao),
    );
    final novoServico = Servico(id: novoId, nome: nomeController.text.trim(), valorPadrao: valorPadrao);

    if (!mounted) return;
    setState(() {
      _servicosDisponiveis = [..._servicosDisponiveis, novoServico];
      _servicoSelecionado = novoServico;
      _valorController.text = valorPadrao.toStringAsFixed(2);
    });
  }

  void _confirmar() {
    if (_servicoSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione o serviço')),
      );
      return;
    }
    final valor = double.tryParse(_valorController.text.trim().replaceAll(',', '.'));
    if (valor == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um valor válido')),
      );
      return;
    }

    Navigator.pop(
      context,
      _ItemFormulario(
        servico: _servicoSelecionado!,
        valor: valor,
        geraGarantia: _geraGarantia,
        prazoGarantiaDias: _geraGarantia ? _prazoGarantiaDias : null,
      ),
    );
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Adicionar serviço', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: DropdownButtonFormField<Servico>(
                  initialValue: _servicoSelecionado,
                  decoration: const InputDecoration(labelText: 'Serviço *'),
                  items: _servicosDisponiveis
                      .map((s) => DropdownMenuItem(value: s, child: Text(s.nome)))
                      .toList(),
                  onChanged: (valor) => setState(() {
                    _servicoSelecionado = valor;
                    if (valor != null && _valorController.text.trim().isEmpty) {
                      _valorController.text = valor.valorPadrao.toStringAsFixed(2);
                    }
                  }),
                ),
              ),
              IconButton(
                tooltip: 'Novo serviço no catálogo',
                icon: const Icon(Icons.add_circle_outline, color: AppTheme.corPrimaria),
                onPressed: _abrirNovoServicoInline,
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _valorController,
            decoration: const InputDecoration(labelText: 'Valor (R\$) *', prefixText: 'R\$ '),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _geraGarantia,
            title: const Text('Gerar garantia'),
            onChanged: (valor) => setState(() => _geraGarantia = valor ?? false),
          ),
          if (_geraGarantia)
            DropdownButtonFormField<int>(
              initialValue: _prazoGarantiaDias,
              decoration: const InputDecoration(labelText: 'Validade da garantia'),
              items: _opcoesValidade
                  .map((dias) => DropdownMenuItem(value: dias, child: Text('$dias dias')))
                  .toList(),
              onChanged: (valor) => setState(() => _prazoGarantiaDias = valor ?? 90),
            ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _confirmar,
              child: const Text('Adicionar'),
            ),
          ),
        ],
      ),
    );
  }
}
