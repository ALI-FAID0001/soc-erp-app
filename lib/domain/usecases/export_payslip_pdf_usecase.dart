import "dart:typed_data";
import "package:flutter/services.dart" show rootBundle;
import "package:pdf/pdf.dart";
import "package:pdf/widgets.dart" as pw;
import "../../core/database/app_database.dart";

class ExportPayslipPdfUseCase {
  Future<Uint8List> execute({
    required Employee employee,
    required SalaryRecord salary,
    required List<EarningItem> earnings,
    required List<DeductionItem> deductions,
  }) async {
    final font = await _loadArabicFont();
    final doc = pw.Document(theme: font != null ? pw.ThemeData.withFont(base: font, bold: font) : null);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildHeader(employee, salary),
                pw.SizedBox(height: 20),
                _buildSectionTitle("الإيرادات / Earnings"),
                _buildItemsTable(earnings.map((e) => _RowData(e.labelAr, e.amount)).toList()),
                pw.SizedBox(height: 16),
                _buildSectionTitle("الاستقطاعات / Deductions"),
                _buildItemsTable(deductions.map((d) => _RowData(d.labelAr, d.amount)).toList()),
                pw.SizedBox(height: 24),
                _buildNetSalaryBox(salary.netSalary),
                pw.Spacer(),
                _buildFooter(),
              ],
            ),
          );
        },
      ),
    );

    return doc.save();
  }

  /// خط عربي مضمّن في التطبيق (يُنزَّل أثناء البناء). إن لم يوجد نستخدم الخط الافتراضي.
  Future<pw.Font?> _loadArabicFont() async {
    try {
      final data = await rootBundle.load("assets/fonts/Cairo.ttf");
      return pw.Font.ttf(data);
    } catch (_) {
      return null;
    }
  }

  pw.Widget _buildHeader(Employee employee, SalaryRecord salary) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text("شركة سرت لإنتاج وتصنيع النفط والغاز", style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.Text("Sirte Oil Company — قسيمة الراتب / Payslip", style: const pw.TextStyle(fontSize: 11)),
        pw.Divider(),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text("الاسم: ${employee.fullNameAr}"),
                pw.Text("رقم الموظف: ${employee.employeeId}"),
                pw.Text("القسم: ${employee.department}"),
              ],
            ),
            pw.Text("${salary.month}/${salary.year}"),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildSectionTitle(String title) {
    return pw.Text(title, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold));
  }

  pw.Widget _buildItemsTable(List<_RowData> rows) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
      children: rows
          .map((row) => pw.TableRow(children: [
                pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text(row.label)),
                pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text(row.amount.toStringAsFixed(3), textAlign: pw.TextAlign.left)),
              ]))
          .toList(),
    );
  }

  pw.Widget _buildNetSalaryBox(double netSalary) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.green50,
        border: pw.Border.all(color: PdfColors.green700),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text("الصافي النهائي / Net Salary", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.Text("${netSalary.toStringAsFixed(3)} د.ل", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14, color: PdfColors.green900)),
        ],
      ),
    );
  }

  pw.Widget _buildFooter() {
    return pw.Text("هذا المستند صادر آليًا من نظام S.O.C ERP ولا يحتاج توقيعًا.", style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600));
  }
}

class _RowData {
  final String label;
  final double amount;
  _RowData(this.label, this.amount);
}
