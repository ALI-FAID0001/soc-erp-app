import "dart:typed_data";
import "package:flutter/services.dart" show rootBundle;
import "package:pdf/pdf.dart";
import "package:pdf/widgets.dart" as pw;
import "../../core/database/app_database.dart";
import "../../core/i18n/app_locale.dart";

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
            textDirection: AppLocale.isEnglish ? pw.TextDirection.ltr : pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildHeader(employee, salary),
                pw.SizedBox(height: 20),
                _buildSectionTitle(AppLocale.pick("الإيرادات", "Earnings")),
                _buildItemsTable(earnings.map((e) => _RowData(AppLocale.pick(e.labelAr, e.labelEn), e.amount)).toList()),
                pw.SizedBox(height: 16),
                _buildSectionTitle(AppLocale.pick("الاستقطاعات", "Deductions")),
                _buildItemsTable(deductions.map((d) => _RowData(AppLocale.pick(d.labelAr, d.labelEn), d.amount)).toList()),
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
      final data = await rootBundle.load("assets/fonts/Cairo-Regular.ttf");
      return pw.Font.ttf(data);
    } catch (_) {
      return null;
    }
  }

  pw.Widget _buildHeader(Employee employee, SalaryRecord salary) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(AppLocale.pick("شركة سرت لإنتاج وتصنيع النفط والغاز", "Sirte Oil Company for Production and Processing of Oil and Gas"), style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.Text(AppLocale.pick("قسيمة الراتب — Mizan", "Payslip — Mizan"), style: const pw.TextStyle(fontSize: 11)),
        pw.Divider(),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(AppLocale.isEnglish ? "Name: ${employee.fullNameEn}" : "الاسم: ${employee.fullNameAr}"),
                pw.Text(AppLocale.pick("رقم الموظف: ${employee.employeeId}", "Employee ID: ${employee.employeeId}")),
                pw.Text(AppLocale.pick("القسم: ${employee.department}", "Department: ${employee.department}")),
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
          pw.Text(AppLocale.pick("الصافي النهائي", "Net Salary"), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.Text(AppLocale.isEnglish ? "${netSalary.toStringAsFixed(3)} LYD" : "${netSalary.toStringAsFixed(3)} د.ل", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14, color: PdfColors.green900)),
        ],
      ),
    );
  }

  pw.Widget _buildFooter() {
    return pw.Text(AppLocale.pick("هذا المستند صادر آليًا من تطبيق ميزان ولا يحتاج توقيعًا.", "This document was generated automatically by the Mizan app and needs no signature."), style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600));
  }
}

class _RowData {
  final String label;
  final double amount;
  _RowData(this.label, this.amount);
}
