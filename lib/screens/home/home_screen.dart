import 'package:flutter/material.dart';

import '../../core/services/servico_orquestrador.dart';
import '../../core/theme/app_theme.dart';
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
  late Future<DashboardStats> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = _orquestrador.obterEstatisticasDashboard();
  }

  void _recarregar() {
    setState(() {
      _statsFuture = _orquestrador.obterEstatisticasDashboard();
    });
  }

  Future<void> _abrirTela(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    _recarregar();
  }

  @override
  Widget build(BuildContext context) {
    final modoAtual = AppTheme.modoTema.value;
    final estaEscuro = modoAtual == ThemeMode.dark ||
        (modoAtual == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return Scaffold(
      appBar: AppBar(
        title: const Text('GestãoCAR'),
        actions: [
          IconButton(
            tooltip: estaEscuro ? 'Tema claro' : 'Tema escuro',
            icon: Icon(estaEscuro ? Icons.light_mode : Icons.dark_mode),
            onPressed: () {
              AppTheme.modoTema.value =
                  estaEscuro ? ThemeMode.light : ThemeMode.dark;
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _recarregar(),
        child: FutureBuilder<DashboardStats>(
          future: _statsFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final stats = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Visão geral',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: [
                    _CartaoIndicador(
                      titulo: 'Clientes',
                      valor: stats.totalClientes.toString(),
                      icone: Icons.people,
                      cor: AppTheme.corPrimaria,
                      aoTocar: () => _abrirTela(const ClientesScreen()),
                    ),
                    _CartaoIndicador(
                      titulo: 'Veículos',
                      valor: stats.totalVeiculos.toString(),
                      icone: Icons.directions_car,
                      cor: AppTheme.corSecundaria,
                      aoTocar: () => _abrirTela(const VeiculosScreen()),
                    ),
                    _CartaoIndicador(
                      titulo: 'Serviços',
                      valor: stats.totalServicos.toString(),
                      icone: Icons.build,
                      cor: AppTheme.corSucesso,
                      aoTocar: () => _abrirTela(const ServicosScreen()),
                    ),
                    _CartaoIndicador(
                      titulo: 'Garantias ativas',
                      valor: '${stats.garantiasAtivas}/${stats.totalGarantias}',
                      icone: Icons.verified_user,
                      cor: AppTheme.corAlerta,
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
                  icone: Icons.people,
                  titulo: 'Clientes',
                  subtitulo: 'Cadastro e histórico de clientes',
                  aoTocar: () => _abrirTela(const ClientesScreen()),
                ),
                _ItemModulo(
                  icone: Icons.directions_car,
                  titulo: 'Veículos',
                  subtitulo: 'Cadastro de veículos por cliente',
                  aoTocar: () => _abrirTela(const VeiculosScreen()),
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
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold, color: cor),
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
