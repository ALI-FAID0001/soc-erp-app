import "package:flutter/material.dart";
import "package:flutter/services.dart" show rootBundle;

import "../../core/constants/app_colors.dart";
import "../../core/i18n/app_locale.dart";

/// دليل المعدلات المستخدمة في حساب الرواتب، يُعرض من ملف markdown داخل التطبيق.
class RatesGuideScreen extends StatefulWidget {
  const RatesGuideScreen({super.key});

  @override
  State<RatesGuideScreen> createState() => _RatesGuideScreenState();
}

class _RatesGuideScreenState extends State<RatesGuideScreen> {
  late final Future<String> _text = rootBundle.loadString("assets/guide/rates_guide.md");

  static String _clean(String s) => s.replaceAll("**", "").replaceAll(r"\*", "*").replaceAll(r"\_", "_").trim();

  List<Widget> _parse(String md) {
    final lines = md.split("\n");
    final out = <Widget>[];
    var i = 0;
    while (i < lines.length) {
      final line = lines[i].trimRight();
      if (line.trim().isEmpty) {
        i++;
        continue;
      }
      if (line.startsWith("|")) {
        final rows = <List<String>>[];
        while (i < lines.length && lines[i].trimLeft().startsWith("|")) {
          final raw = lines[i].trim();
          i++;
          if (RegExp(r"^\|[\s\-:|]+\|$").hasMatch(raw)) continue;
          final cells = raw.substring(1, raw.length - 1).split("|").map((c) => _clean(c)).toList();
          rows.add(cells);
        }
        out.add(_table(rows));
        continue;
      }
      if (line.startsWith("#")) {
        out.add(Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Text(_clean(line.replaceFirst(RegExp(r"^#+\s*"), "")), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primaryBlueLight)),
        ));
        i++;
        continue;
      }
      if (RegExp(r"^-\s+").hasMatch(line)) {
        out.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.only(top: 7), child: Icon(Icons.circle, size: 6, color: AppColors.accentCyan)),
            const SizedBox(width: 8),
            Expanded(child: Text(_clean(line.replaceFirst(RegExp(r"^-\s+"), "")), style: TextStyle(fontSize: 13.5, height: 1.6, color: AppColors.textPrimary))),
          ]),
        ));
        i++;
        continue;
      }
      final bold = line.startsWith("**") && line.endsWith("**");
      out.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(_clean(line), style: TextStyle(fontSize: 13.5, height: 1.7, fontWeight: bold ? FontWeight.w800 : FontWeight.w400, color: AppColors.textPrimary)),
      ));
      i++;
    }
    return out;
  }

  Widget _table(List<List<String>> rows) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final cols = rows.first.length;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Table(
          border: TableBorder(horizontalInside: BorderSide(color: AppColors.divider)),
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            for (var r = 0; r < rows.length; r++)
              TableRow(
                decoration: BoxDecoration(color: r == 0 ? AppColors.primaryBlue.withOpacity(0.25) : null),
                children: [
                  for (var c = 0; c < cols; c++)
                    Padding(
                      padding: const EdgeInsets.all(9),
                      child: Text(
                        c < rows[r].length ? rows[r][c] : "",
                        style: TextStyle(fontSize: 12.5, height: 1.5, fontWeight: r == 0 ? FontWeight.w800 : FontWeight.w400, color: AppColors.textPrimary),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("دليل المعدلات")),
      body: FutureBuilder<String>(
        future: _text,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              if (AppLocale.isEnglish)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text("This guide is written in Arabic, the language of the payroll regulations.", style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                ),
              ..._parse(snapshot.data!),
            ],
          );
        },
      ),
    );
  }
}
