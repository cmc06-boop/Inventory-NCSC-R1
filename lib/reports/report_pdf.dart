import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../format.dart';

/// Official Appendix 66 and Appendix 58 sheets.
///
/// The layout follows the NCSC Excel forms: grouped column headers, ruled
/// rows, and the signature blocks. A download reprints the saved snapshot.
class ReportPdf {
  static Future<List<int>> build(Map<String, dynamic> report) async {
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'));
    final italic = report['kind'] == 'rpci'
        ? pw.Font.ttf(await rootBundle.load('assets/fonts/Carlito-Italic.ttf'))
        : regular;
    final theme = pw.ThemeData.withFont(base: regular, bold: bold, italic: italic);
    final document = pw.Document(theme: theme);
    if (report['kind'] == 'stock') {
      _stock(document, report, theme);
    } else {
      _rpci(document, report, theme);
    }
    return document.save();
  }

  static void _rpci(pw.Document document, Map<String, dynamic> report, pw.ThemeData theme) {
    final settings = Map<String, dynamic>.from(report['settings'] as Map);
    final rows = (report['rows'] as List).map((row) => Map<String, dynamic>.from(row as Map)).toList();
    final verified = report['verified'] == true;
    final asOf = _formDate('${report['asOf'] ?? ''}');

    document.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(36),
          theme: theme,
        ),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(verified ? '' : 'DRAFT', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
              pw.Text('Appendix 66', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Center(child: pw.Text('REPORT ON THE PHYSICAL COUNT OF INVENTORIES', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold))),
          pw.SizedBox(height: 3),
          pw.Center(child: pw.Text(_text(settings['inventoryType'] ?? 'Office Supply'), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold))),
          pw.Center(child: pw.Text('(Type of Inventory Item)', style: const pw.TextStyle(fontSize: 8))),
          pw.SizedBox(height: 3),
          pw.Center(child: pw.Text('As at ${asOf.isEmpty ? '________________' : asOf}', style: const pw.TextStyle(fontSize: 8.5))),
          pw.SizedBox(height: 8),
          pw.RichText(
            text: pw.TextSpan(
              style: const pw.TextStyle(fontSize: 9),
              children: [
                const pw.TextSpan(text: 'Fund Cluster :  '),
                pw.TextSpan(
                  text: _blank(settings['fundCluster']),
                  style: const pw.TextStyle(decoration: pw.TextDecoration.underline),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 6),
          _accountability(settings),
          pw.SizedBox(height: 8),
          _rpciTable(rows, verified),
          pw.SizedBox(height: 10),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _signature('Certified Correct by:', settings['committee'], 'Signature over Printed Name of Inventory Committee Chair and Members'),
              _signature('Approved by:', settings['head'], 'Signature over Printed Name of Head of Agency/Entity or Authorized Representative'),
              _signature('Verified by:', settings['coa'], 'Signature over Printed Name of COA Representative'),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _rpciTable(List<Map<String, dynamic>> rows, bool verified) {
    const flex = <int, pw.FlexColumnWidth>{
      // Appendix-66-RPCI(2).xls, columns B:K (group I:J).
      0: pw.FlexColumnWidth(2841),
      1: pw.FlexColumnWidth(7808),
      2: pw.FlexColumnWidth(3046),
      3: pw.FlexColumnWidth(2611),
      4: pw.FlexColumnWidth(2278),
      5: pw.FlexColumnWidth(3712),
      6: pw.FlexColumnWidth(3558),
      7: pw.FlexColumnWidth(7628),
      8: pw.FlexColumnWidth(9830),
    };
    final body = <pw.TableRow>[
      for (final row in rows) _rpciData(row, verified),
      for (var index = rows.length; index < 21; index++) _rpciData(const {}, verified, blank: true),
    ];
    return pw.Table(
      border: pw.TableBorder.all(width: 0.7),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      columnWidths: flex,
      children: [
        pw.TableRow(
          repeat: true,
          verticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: [
            _label('Article'),
            _label('Description'),
            _label('Stock Number'),
            _label('Unit of\nMeasure'),
            _label('Unit Value'),
            _group('Balance Per Card', '(Quantity)'),
            _group('On Hand Per Count', '(Quantity)'),
            _pairHeader('Shortage/Overage', 'Quantity', 'Value', leftFlex: 3123, rightFlex: 4505),
            _label('Remarks'),
          ],
        ),
        ...body,
      ],
    );
  }

  static pw.TableRow _rpciData(Map<String, dynamic> row, bool verified, {bool blank = false}) {
    final actual = blank || !verified ? '' : _whole(row['actual']);
    final delta = blank || !verified ? '' : _whole(row['delta']);
    final variance = blank || !verified || row['varianceValue'] == null ? '' : _money(row['varianceValue'] as num);
    return pw.TableRow(
      children: [
        _value(blank ? '' : _text(row['article']), height: 10),
        _value(blank ? '' : _text(row['description']), align: pw.Alignment.centerLeft, height: 10),
        _value(blank ? '' : _text(row['stockNo']), height: 10),
        _value(blank ? '' : _text(row['unit']), height: 10),
        _value(blank ? '' : _money((row['unitValue'] as num?) ?? 0), height: 10),
        _groupValue(blank ? '' : '${row['book'] ?? ''}', height: 10),
        _groupValue(actual, height: 10),
        _pair(delta, variance, alignRight: pw.Alignment.center, leftFlex: 3123, rightFlex: 4505, height: 10),
        _value(blank || !verified ? '' : _text(row['remarks']), align: pw.Alignment.centerLeft),
      ],
    );
  }

  static void _stock(pw.Document document, Map<String, dynamic> report, pw.ThemeData theme) {
    final settings = Map<String, dynamic>.from(report['settings'] as Map);
    final sections = (report['sections'] as List).map((row) => Map<String, dynamic>.from(row as Map)).toList();
    for (final section in sections) {
      final lines = (section['rows'] as List).map((row) => Map<String, dynamic>.from(row as Map)).toList();
      document.addPage(
        pw.MultiPage(
          pageTheme: pw.PageTheme(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(36),
            theme: theme,
          ),
            build: (context) => [
            pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text('Appendix 58', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold))),
            pw.SizedBox(height: 16),
            pw.Center(child: pw.Text('STOCK CARD', style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold))),
            pw.SizedBox(height: 16),
            pw.Row(children: [
              pw.Expanded(child: _field('Entity Name', _text(settings['entity']))),
              pw.SizedBox(width: 18),
              pw.Expanded(child: _field('Fund Cluster', _text(settings['fundCluster']))),
            ]),
            pw.SizedBox(height: 8),
            pw.Row(children: [
              pw.Expanded(child: _field('Item', _text(section['article']))),
              pw.SizedBox(width: 18),
              pw.Expanded(child: _field('Stock No.', _text(section['stockNo']))),
            ]),
            pw.SizedBox(height: 6),
            pw.Row(children: [
              pw.Expanded(flex: 3, child: _field('Description', _text(section['description']))),
              pw.SizedBox(width: 18),
              pw.Expanded(child: _field('Re-order Point', '${section['reorder'] ?? ''}')),
            ]),
            pw.SizedBox(height: 6),
            _field('Unit of Measurement', _text(section['unit'])),
            pw.SizedBox(height: 10),
            _stockTable(lines),
          ],
        ),
      );
    }
  }

  static pw.Widget _stockTable(List<Map<String, dynamic>> rows) {
    final padded = [
      ...rows,
      for (var index = rows.length; index < 30; index++) <String, dynamic>{},
    ];
    return pw.Table(
      border: pw.TableBorder.all(width: 0.7),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      columnWidths: const {
        // Appendix-58-SC(2).xls, columns A:G (group D:E).
        0: pw.FlexColumnWidth(2841),
        1: pw.FlexColumnWidth(3584),
        2: pw.FlexColumnWidth(2995),
        3: pw.FlexColumnWidth(9036),
        4: pw.FlexColumnWidth(4019),
        5: pw.FlexColumnWidth(5504),
      },
      children: [
        pw.TableRow(
          repeat: true,
          verticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: [
            _label('Date'),
            _label('Reference'),
            _group('Receipt', 'Qty.'),
            _pairHeader('Issue', 'Qty.', 'Office', leftFlex: 2995, rightFlex: 6041),
            _group('Balance', 'Qty.'),
            _label('No. of Days\nto Consume'),
          ],
        ),
        for (final row in padded)
          pw.TableRow(
            children: [
              _value(row.isEmpty ? '' : formatDate('${row['date'] ?? ''}')),
              _value(row.isEmpty ? '' : _text(row['reference']), align: pw.Alignment.centerLeft),
              _groupValue(row.isEmpty ? '' : '${row['receipt'] ?? ''}'),
              _pair(row.isEmpty ? '' : '${row['issue'] ?? ''}', row.isEmpty ? '' : _text(row['office']), alignRight: pw.Alignment.centerLeft, leftFlex: 2995, rightFlex: 6041),
              _groupValue(row.isEmpty ? '' : '${row['balance'] ?? ''}'),
              _value(row.isEmpty ? '' : '${row['days'] ?? ''}'),
            ],
          ),
      ],
    );
  }

  static pw.Widget _label(String text) {
    return pw.Container(
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      child: pw.Text(text, textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
    );
  }

  static pw.Widget _group(String title, String subtitle) {
    return pw.Column(
      children: [
        pw.Container(
          alignment: pw.Alignment.center,
          padding: const pw.EdgeInsets.fromLTRB(3, 4, 3, 2),
          child: pw.Text(title, textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
        ),
        pw.Container(
          alignment: pw.Alignment.center,
          padding: const pw.EdgeInsets.fromLTRB(3, 0, 3, 3),
          decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(width: 0.5))),
          child: pw.Text(subtitle, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 7)),
        ),
      ],
    );
  }

  static pw.Widget _pairHeader(String title, String left, String right, {int leftFlex = 1, int rightFlex = 1}) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          alignment: pw.Alignment.center,
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Text(title, textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
        ),
        pw.Container(
          decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(width: 0.5))),
          child: pw.Row(
            children: [
              pw.Expanded(flex: leftFlex, child: pw.Container(
                alignment: pw.Alignment.center,
                padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                decoration: const pw.BoxDecoration(border: pw.Border(right: pw.BorderSide(width: 0.6))),
                child: pw.Text(left, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 7)),
              )),
              pw.Expanded(flex: rightFlex, child: pw.Container(
                alignment: pw.Alignment.center,
                padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                child: pw.Text(right, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 7)),
              )),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _groupValue(String text, {double height = 17}) {
    return pw.Container(
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 1),
      height: height,
      child: pw.Text(text, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 7.5)),
    );
  }

  static pw.Widget _pair(String left, String right, {pw.Alignment alignRight = pw.Alignment.center, int leftFlex = 1, int rightFlex = 1, double height = 17}) {
    final rightText = alignRight == pw.Alignment.centerLeft ? pw.TextAlign.left : pw.TextAlign.center;
    return pw.Container(
      height: height,
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Expanded(flex: leftFlex, child: pw.Container(
            alignment: pw.Alignment.center,
            padding: const pw.EdgeInsets.symmetric(horizontal: 2),
            decoration: const pw.BoxDecoration(border: pw.Border(right: pw.BorderSide(width: 0.6))),
            child: pw.Text(left, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 7.5)),
          )),
          pw.Expanded(flex: rightFlex, child: pw.Container(
            alignment: alignRight,
            padding: const pw.EdgeInsets.symmetric(horizontal: 3),
            child: pw.Text(right, textAlign: rightText, style: const pw.TextStyle(fontSize: 7)),
          )),
        ],
      ),
    );
  }

  static pw.Widget _value(String text, {pw.Alignment align = pw.Alignment.center, double height = 17}) {
    return pw.Container(
      alignment: align,
      padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 1),
      constraints: pw.BoxConstraints(minHeight: height),
      child: pw.Text(text, textAlign: align == pw.Alignment.centerLeft ? pw.TextAlign.left : pw.TextAlign.center, style: const pw.TextStyle(fontSize: 7.5)),
    );
  }

  static pw.Widget _field(String label, String value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Text('$label:  ', style: const pw.TextStyle(fontSize: 9)),
        pw.Expanded(
          child: pw.Container(
            decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(width: 0.6))),
            padding: const pw.EdgeInsets.only(left: 4, bottom: 1),
            child: pw.Text(value.isEmpty ? ' ' : value, style: const pw.TextStyle(fontSize: 9)),
          ),
        ),
      ],
    );
  }

  static pw.Widget _signature(String role, dynamic name, String caption) {
    final printed = _text(name);
    return pw.Expanded(
      child: pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(role, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.Center(child: pw.Text(printed.isEmpty ? ' ' : printed, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))),
            pw.Container(margin: const pw.EdgeInsets.symmetric(horizontal: 8), height: 0.7, color: PdfColors.black),
            pw.SizedBox(height: 3),
            pw.Text(caption, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 7)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _accountability(Map<String, dynamic> settings) {
    final officer = _blank(settings['accountableOfficer']);
    final designation = _blank(settings['designation']);
    final entity = _blank(settings['entity']);
    final assumption = (settings['assumptionDate'] as String?)?.isNotEmpty == true ? _formDate(settings['assumptionDate'] as String) : '____________________';
    const valueStyle = pw.TextStyle(
      fontStyle: pw.FontStyle.italic,
      decoration: pw.TextDecoration.underline,
    );
    return pw.RichText(
      text: pw.TextSpan(
        style: const pw.TextStyle(fontSize: 8),
        children: [
          const pw.TextSpan(text: 'For which '),
          pw.TextSpan(text: officer, style: valueStyle),
          const pw.TextSpan(text: ', '),
          pw.TextSpan(text: designation, style: valueStyle),
          const pw.TextSpan(text: ', '),
          pw.TextSpan(text: entity, style: valueStyle),
          const pw.TextSpan(text: ' is accountable, having assumed such accountability on '),
          pw.TextSpan(text: assumption, style: valueStyle),
          const pw.TextSpan(text: '.'),
        ],
      ),
    );
  }

  static String _formDate(String iso) {
    if (iso.isEmpty) return '';
    final date = parseIsoDate(iso);
    if (date == null) return iso;
    return DateFormat('d MMMM yyyy').format(date);
  }

  static String _text(Object? value) => '${value ?? ''}'.trim();

  static String _blank(Object? value) {
    final text = _text(value);
    return text.isEmpty ? '____________________' : text;
  }

  static String _whole(Object? value) {
    if (value == null) return '';
    if (value is num) return '${value.toInt()}';
    return '$value';
  }

  static String _money(num value) {
    final negative = value < 0;
    final parts = value.abs().toStringAsFixed(2).split('.');
    final whole = parts[0].replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]},');
    return '${negative ? '-' : ''}$whole.${parts[1]}';
  }
}
