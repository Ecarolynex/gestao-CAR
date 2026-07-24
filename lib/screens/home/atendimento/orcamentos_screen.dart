import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/services/servico_orquestrador.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/atendimento.dart';
import '../../../repositories/atendimento_repository.dart';

class OrcamentosScreen extends StatefulWidget {
  const OrcamentosScreen({super.key});

  @override
  State<OrcamentosScreen> createState() => _OrcamentosScreenState();
}

class _OrcamentosScreenState extends State<OrcamentosScreen> {
  final AtendimentoRepository _repository = AtendimentoRepository();
  final ServicoOrquestrador _orquestrador = ServicoOrquestrador();

  List<Atendimento> _orcamentos = [];
  bool _carregando = true;
  String? _convertendoId;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _carregando = true);
    final lista = await _repository.listarOrcamentos();
    if (!mounted) return;
    setState(() {
      _orcamentos = lista;
      _carregando = false;
    });
  }

  Future<void> _converter(Atendimento orcamento) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Converter em Serviço'),
        content: Text(
          'Converter o orçamento de ${orcamento.veiculoDescricao ?? "este veículo"} '
          '(${orcamento.servicosResumo ?? "serviços"}) em serviço executado?\n\n'
          'As garantias marcadas em cada serviço serão criadas agora.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Converter')),
        ],
      ),
    );

    if (confirmar != true) return;

    setState(() => _convertendoId = orcamento.id);
    try {
      await _orquestrador.converterOrcamentoEmServico(orcamento.id!).timeout(const Duration(seconds: 30));
      _carregar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is TimeoutException
                ? 'A internet está muito lenta e a conversão não terminou a tempo. Tente de novo.'
                : 'Não foi possível converter: $e',
          ),
          duration: const Duration(seconds: 6),
        ),
      );
    } finally {
      if (mounted) setState(() => _convertendoId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orçamentos')),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : _orcamentos.isEmpty
              ? const Center(child: Text('Nenhum orçamento registrado'))
              : ListView.builder(
                  itemCount: _orcamentos.length,
                  itemBuilder: (context, index) {
                    final orcamento = _orcamentos[index];
                    final aberto = orcamento.status == StatusAtendimento.aberto;
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              (aberto ? AppTheme.corAlerta : AppTheme.corSucesso).withValues(alpha: 0.15),
                          child: Icon(
                            aberto ? Icons.pending_actions : Icons.check_circle,
                            color: aberto ? AppTheme.corAlerta : AppTheme.corSucesso,
                          ),
                        ),
                        title: Text(orcamento.veiculoDescricao ?? 'Veículo'),
                        subtitle: Text(
                          '${orcamento.clienteNome ?? ""} • ${orcamento.servicosResumo ?? "sem serviços"} • '
                          'R\$ ${(orcamento.valorTotal ?? 0).toStringAsFixed(2)}',
                        ),
                        isThreeLine: true,
                        trailing: aberto
                            ? (_convertendoId == orcamento.id
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : TextButton(
                                    onPressed: _convertendoId == null ? () => _converter(orcamento) : null,
                                    child: const Text('Converter'),
                                  ))
                            : const Text('Convertido', style: TextStyle(color: AppTheme.corSucesso)),
                      ),
                    );
                  },
                ),
    );
  }
}
