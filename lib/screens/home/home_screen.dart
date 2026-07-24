import 'package:flutter/material.dart';

import '../../core/services/auth_service.dart';
import '../../core/services/servico_orquestrador.dart';
import '../../core/theme/app_theme.dart';
import 'atendimento/atendimento_screen.dart';
import 'atendimento/orcamentos_screen.dart';
import 'clientes/clientes_screen.dart';
import 'garantias/garantias_screen.dart';
import 'servicos/servicos_screen.dart';
import 'veiculos/veiculos_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ServicoOrquestrador _orquestrador = ServicoOrquestrador();
  final AuthService _authService = AuthService();
  late Future<EstatisticasHoje> _statsFuture;
  DateTimeRange? _periodoSelecionado;

  @override
  void initState() {
    super.initState();
    _statsFuture = _orquestrador.obterEstatisticasHoje();
  }

  void _recarregar() {
    setState(() {
      final periodo = _periodoSelecionado;
      _statsFuture = periodo == null
          ? _orquestrador.obterEstatisticasHoje()
          : _orquestrador.obterEstatisticasPorPeriodo(periodo.start, periodo.end);
    });
  }

  Future<void> _abrirSeletorPeriodo() async {
    final selecionado = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _periodoSelecionado,
      helpText: 'Selecione o período',
    );
    if (selecionado != null) {
      setState(() => _periodoSelecionado = selecionado);
      _recarregar();
    }
  }

  void _voltarParaHoje() {
    setState(() => _periodoSelecionado = null);
    _recarregar();
  }

  String _formatarDataCurta(DateTime data) {
    return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
  }

  Future<void> _abrirTela(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    _recarregar();
  }

  Future<void> _sair() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair'),
        content: const Text('Deseja sair da conta da oficina?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sair')),
        ],
      ),
    );
    if (confirmar == true) {
      await _authService.sair();
      // O AuthGate detecta o logout automaticamente e volta para o Login.
    }
  }

  @override
  Widget build(BuildContext context) {
    final modoAtual = AppTheme.modoTema.value;
    final estaEscuro = modoAtual == ThemeMode.dark ||
        (modoAtual == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.car_repair, color: Colors.white),
            SizedBox(width: 8),
            Text('GestãoCAR'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: estaEscuro ? 'Tema claro' : 'Tema escuro',
            icon: Icon(estaEscuro ? Icons.light_mode : Icons.dark_mode),
            onPressed: () {
              AppTheme.modoTema.value = estaEscuro ? ThemeMode.light : ThemeMode.dark;
            },
          ),
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: _sair,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirTela(const AtendimentoScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Novo Atendimento'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _recarregar(),
        child: FutureBuilder<EstatisticasHoje>(
          future: _statsFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final stats = snapshot.data!;
            final periodo = _periodoSelecionado;
            final tituloSecao = periodo == null
                ? 'Hoje'
                : '${_formatarDataCurta(periodo.start)} - ${_formatarDataCurta(periodo.end)}';
            final rotuloServicos = periodo == null ? 'Serviços hoje' : 'Serviços no período';
            final rotuloFaturamento = periodo == null ? 'Faturamento hoje' : 'Faturamento no período';

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tituloSecao,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (periodo != null)
                      TextButton(
                        onPressed: _voltarParaHoje,
                        child: const Text('Voltar para hoje'),
                      ),
                    IconButton(
                      tooltip: 'Filtrar período',
                      icon: const Icon(Icons.date_range),
                      onPressed: _abrirSeletorPeriodo,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: [
                    _CartaoIndicador(
                      titulo: rotuloServicos,
                      valor: stats.servicosHoje.toString(),
                      icone: Icons.build,
                      cor: AppTheme.corPrimaria,
                      aoTocar: () => _abrirTela(const OrcamentosScreen()),
                    ),
                    _CartaoIndicador(
                      titulo: rotuloFaturamento,
                      valor: 'R\$ ${stats.faturamentoHoje.toStringAsFixed(2)}',
                      icone: Icons.payments,
                      cor: AppTheme.corSecundaria,
                      aoTocar: () => _abrirTela(const OrcamentosScreen()),
                    ),
                    _CartaoIndicador(
                      titulo: 'Orçamentos abertos',
                      valor: stats.orcamentosAbertos.toString(),
                      icone: Icons.pending_actions,
                      cor: AppTheme.corAlerta,
                      aoTocar: () => _abrirTela(const OrcamentosScreen()),
                    ),
                    _CartaoIndicador(
                      titulo: 'Garantias ativas',
                      valor: stats.garantiasAtivas.toString(),
                      icone: Icons.verified_user,
                      cor: AppTheme.corSucesso,
                      aoTocar: () => _abrirTela(const GarantiasScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Módulos',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _ItemModulo(
                  icone: Icons.assignment,
                  titulo: 'Atendimento',
                  subtitulo: 'Registrar orçamento ou serviço (novo)',
                  aoTocar: () => _abrirTela(const AtendimentoScreen()),
                ),
                _ItemModulo(
                  icone: Icons.request_quote,
                  titulo: 'Orçamentos',
                  subtitulo: 'Acompanhar e converter em serviço',
                  aoTocar: () => _abrirTela(const OrcamentosScreen()),
                ),
                _ItemModulo(
                  icone: Icons.build,
                  titulo: 'Serviços',
                  subtitulo: 'Catálogo de serviços da oficina',
                  aoTocar: () => _abrirTela(const ServicosScreen()),
                ),
                _ItemModulo(
                  icone: Icons.verified_user,
                  titulo: 'Garantias',
                  subtitulo: 'Controle de garantias por veículo',
                  aoTocar: () => _abrirTela(const GarantiasScreen()),
                ),
                _ItemModulo(
                  icone: Icons.people,
                  titulo: 'Clientes',
                  subtitulo: 'Cadastro automático + manutenção',
                  aoTocar: () => _abrirTela(const ClientesScreen()),
                ),
                _ItemModulo(
                  icone: Icons.directions_car,
                  titulo: 'Veículos',
                  subtitulo: 'Cadastro automático + manutenção',
                  aoTocar: () => _abrirTela(const VeiculosScreen()),
                ),
                const SizedBox(height: 72),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CartaoIndicador extends StatelessWidget {
  final String titulo;
  final String valor;
  final IconData icone;
  final Color cor;
  final VoidCallback aoTocar;

  const _CartaoIndicador({
    required this.titulo,
    required this.valor,
    required this.icone,
    required this.cor,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, color: cor, size: 28),
              const SizedBox(height: 8),
              Text(
                valor,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: cor),
              ),
              Text(titulo, style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemModulo extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String subtitulo;
  final VoidCallback aoTocar;

  const _ItemModulo({
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.corPrimaria.withValues(alpha: 0.1),
          child: Icon(icone, color: AppTheme.corPrimaria),
        ),
        title: Text(titulo),
        subtitle: Text(subtitulo),
        trailing: const Icon(Icons.chevron_right),
        onTap: aoTocar,
      ),
    );
  }
}
