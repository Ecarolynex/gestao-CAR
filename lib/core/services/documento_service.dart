import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../models/cliente.dart';
import '../../models/veiculo.dart';

/// Um item de serviço prestado a ser impresso no PDF / mencionado na
/// mensagem de WhatsApp.
class ItemDocumento {
  final String servicoNome;
  final double valor;
  final DateTime? dataVencimentoGarantia;

  const ItemDocumento({
    required this.servicoNome,
    required this.valor,
    this.dataVencimentoGarantia,
  });
}

/// Gera o PDF da Ordem de Serviço/Orçamento (podendo conter vários serviços)
/// e o texto padrão de WhatsApp.
class DocumentoService {
  Future<Uint8List> gerarDocumentoPdf({
    required String titulo,
    required Cliente cliente,
    required Veiculo veiculo,
    required List<ItemDocumento> itens,
    required double valorTotal,
    required DateTime data,
  }) async {
    final documento = pw.Document();

    documento.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                titulo,
                style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 4),
              pw.Text('GestãoCAR', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
              pw.SizedBox(height: 20),
              _secao('Cliente', [
                'Nome: ${cliente.nome}',
                'Telefone: ${cliente.telefone}',
              ]),
              pw.SizedBox(height: 16),
              _secao('Veículo', [
                'Placa: ${veiculo.placa}',
                'Marca/Modelo: ${veiculo.marca} ${veiculo.modelo}',
                'Ano: ${veiculo.ano}',
              ]),
              pw.SizedBox(height: 16),
              pw.Text('Serviços', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 6),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                columnWidths: const {
                  0: pw.FlexColumnWidth(3),
                  1: pw.FlexColumnWidth(1.2),
                  2: pw.FlexColumnWidth(1.6),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      _celula('Serviço', negrito: true),
                      _celula('Valor', negrito: true),
                      _celula('Garantia até', negrito: true),
                    ],
                  ),
                  ...itens.map(
                    (item) => pw.TableRow(
                      children: [
                        _celula(item.servicoNome),
                        _celula('R\$ ${item.valor.toStringAsFixed(2)}'),
                        _celula(
                          item.dataVencimentoGarantia != null
                              ? _formatarData(item.dataVencimentoGarantia!)
                              : '-',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 12),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  'Total: R\$ ${valorTotal.toStringAsFixed(2)}',
                  style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text('Data: ${_formatarData(data)}', style: const pw.TextStyle(fontSize: 11)),
              pw.SizedBox(height: 50),
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Container(width: 250, child: pw.Divider()),
                    pw.SizedBox(height: 4),
                    pw.Text('Assinatura do cliente', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return documento.save();
  }

  String gerarMensagemWhatsApp({
    required String tituloDocumento,
    required Cliente cliente,
    required Veiculo veiculo,
    required List<ItemDocumento> itens,
    required double valorTotal,
  }) {
    final primeiroNome = cliente.nome.trim().split(' ').first;
    final buffer = StringBuffer();
    buffer.writeln('Olá $primeiroNome.');
    buffer.writeln('Seu veículo ${veiculo.placa} teve o $tituloDocumento concluído.');
    buffer.writeln();
    buffer.writeln('Serviços:');
    for (final item in itens) {
      buffer.writeln('- ${item.servicoNome}: R\$ ${item.valor.toStringAsFixed(2)}');
    }
    buffer.writeln();
    buffer.writeln('Total: R\$ ${valorTotal.toStringAsFixed(2)}');
    final itensComGarantia = itens.where((i) => i.dataVencimentoGarantia != null).toList();
    if (itensComGarantia.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('Garantias:');
      for (final item in itensComGarantia) {
        buffer.writeln('- ${item.servicoNome}: até ${_formatarData(item.dataVencimentoGarantia!)}');
      }
    }
    buffer.writeln();
    buffer.writeln('Segue o PDF em anexo.');
    return buffer.toString();
  }

  Uri montarLinkWhatsApp({required String telefone, required String mensagem}) {
    var digitos = telefone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitos.length <= 11) {
      digitos = '55$digitos';
    }
    return Uri.parse('https://wa.me/$digitos?text=${Uri.encodeComponent(mensagem)}');
  }

  pw.Widget _secao(String titulo, List<String> linhas) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(titulo, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        ...linhas.map((linha) => pw.Text(linha, style: const pw.TextStyle(fontSize: 11))),
      ],
    );
  }

  pw.Widget _celula(String texto, {bool negrito = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        texto,
        style: pw.TextStyle(fontSize: 10, fontWeight: negrito ? pw.FontWeight.bold : pw.FontWeight.normal),
      ),
    );
  }

  String _formatarData(DateTime data) {
    return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
  }
}
