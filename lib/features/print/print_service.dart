import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/app_info.dart';
import '../../core/formatters.dart';
import '../../data/models/enums.dart';
import '../../data/models/measure.dart';
import '../../data/models/rule.dart';
import '../../data/models/seed_data.dart';
import '../../data/repositories/local_store.dart';
import '../../domain/publication_filter.dart';

/// Формирование PDF и системная печать. Файлы не сохраняются в галерею.
class PrintService {
  const PrintService._();

  static Future<pw.Font>? _regularFont;
  static Future<pw.Font>? _boldFont;

  static Future<pw.Font> _regular() {
    return _regularFont ??= rootBundle
        .load('assets/fonts/NotoSans-Regular.ttf')
        .then((data) => pw.Font.ttf(data));
  }

  static Future<pw.Font> _bold() {
    return _boldFont ??= rootBundle
        .load('assets/fonts/NotoSans-Bold.ttf')
        .then((data) => pw.Font.ttf(data));
  }

  static Future<pw.ThemeData> _theme() async {
    final regular = await _regular();
    final bold = await _bold();
    return pw.ThemeData.withFont(base: regular, bold: bold);
  }

  static Future<void> printMeasure(
    BuildContext context, {
    required Measure measure,
    required SeedData seed,
  }) async {
    final publication = PublicationFilter(
      seedStatus: seed.meta.status,
      today: DateTime.now(),
    ).check(measure);
    try {
      final bytes = await _buildMeasurePdf(
        measure: measure,
        seed: seed,
        publication: publication,
      );
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: 'SocGid-${measure.code}.pdf',
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось подготовить PDF. Попробуйте ещё раз.'),
          ),
        );
      }
    }
  }

  static Future<void> printChecklist(
    BuildContext context, {
    required Measure measure,
    required SeedData seed,
    required ChecklistState checklist,
  }) async {
    try {
      final bytes = await _buildChecklistPdf(
        measure: measure,
        seed: seed,
        checklist: checklist,
      );
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: 'SocGid-check-list-${measure.code}.pdf',
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось подготовить PDF. Попробуйте ещё раз.'),
          ),
        );
      }
    }
  }

  static Future<Uint8List> _buildMeasurePdf({
    required Measure measure,
    required SeedData seed,
    required PublicationCheck publication,
  }) async {
    final theme = await _theme();
    final category = seed.categoryByCode[measure.categoryCode]?.name ?? '';
    final territory = seed.territoryByCode[measure.territoryCode]?.name ?? '';
    final document = pw.Document(
      title: '${measure.title} — $appTitle',
      author: appTitle,
      subject: 'Мера социальной поддержки',
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(38, 34, 38, 34),
        theme: theme,
        header: (context) => _header(),
        footer: (context) => _footer(context),
        build: (context) => [
          pw.Text(
            measure.title,
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              lineSpacing: 3,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _pdfChip(category),
              _pdfChip(_levelLabel(measure.level)),
              if (measure.verificationStatus == VerificationStatus.training)
                _pdfChip('Учебный пример, не проверено'),
              if (publication.hasStaleWarning)
                _pdfChip('Требует повторной проверки'),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Text(measure.shortDescription, style: _bodyStyle()),
          if (measure.verificationStatus == VerificationStatus.training) ...[
            pw.SizedBox(height: 10),
            _pdfNotice(
              'Учебный пример, не проверено. Не является официальной консультацией.',
            ),
          ],
          pw.SizedBox(height: 14),
          _pdfSection('Полное описание', pw.Text(measure.fullDescription)),
          _pdfSection('Кому положено', pw.Text(measure.whoIsEligible)),
          _pdfSection(
            'Куда обращаться',
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _pdfKeyValue('Орган', measure.authority),
                _pdfKeyValue('Способ обращения', measure.applicationChannel),
                _pdfKeyValue('Срок обращения', measure.deadlineText),
                _pdfKeyValue('Срок рассмотрения', measure.processingText),
                _pdfKeyValue('Правовое основание', measure.legalBasis),
                _pdfKeyValue('Территория', territory),
              ],
            ),
          ),
          _pdfSection(
            'Документы',
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                for (final link in measure.sortedDocuments)
                  _pdfDocumentRow(link, seed),
              ],
            ),
          ),
          _pdfSection(
            'Источники',
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                for (final source in measure.sortedSources)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 6),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          source.title,
                          style: pw.TextStyle(
                            fontSize: 9.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(source.url, style: _smallStyle()),
                        pw.Text(
                          'Дата обращения: ${formatDate(source.accessedAt)}',
                          style: _smallStyle(),
                        ),
                      ],
                    ),
                  ),
                if (measure.sources.isEmpty)
                  pw.Text('Источники не указаны.', style: _bodyStyle()),
              ],
            ),
          ),
          _pdfSection(
            'Проверка сведений',
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _pdfKeyValue(
                  'Статус проверки',
                  switch (measure.verificationStatus) {
                    VerificationStatus.verified =>
                      'Проверено командой проекта по официальным источникам',
                    VerificationStatus.training => 'учебный пример',
                    VerificationStatus.unverified => 'не проверено',
                  },
                ),
                _pdfKeyValue('Дата проверки', formatDate(measure.verifiedAt)),
                _pdfKeyValue('Кто проверил', measure.verifiedBy ?? 'не указан'),
                _pdfKeyValue(
                  'Подтверждение срока',
                  measure.validityConfirmed
                      ? 'подтверждено ${formatDate(measure.validityConfirmedAt)}'
                      : 'не подтверждено',
                ),
                if (measure.manualCheckRequired)
                  _pdfKeyValue(
                    'Проверка в КСЗН',
                    measure.manualCheckNote ?? 'требуется проверка условий',
                  ),
                _pdfKeyValue(
                  'Зависимость от дохода',
                  measure.incomeDependent ? 'да, уточняется в КСЗН' : 'нет',
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          _pdfNotice(appDisclaimer),
        ],
      ),
    );

    return document.save();
  }

  static Future<Uint8List> _buildChecklistPdf({
    required Measure measure,
    required SeedData seed,
    required ChecklistState checklist,
  }) async {
    final theme = await _theme();
    final document = pw.Document(
      title: 'Чек-лист документов — ${measure.title}',
      author: appTitle,
      subject: 'Чек-лист документов',
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(38, 34, 38, 34),
        theme: theme,
        header: (context) => _header(),
        footer: (context) => _footer(context),
        build: (context) => [
          pw.Text(
            'Чек-лист документов',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(measure.title, style: _bodyStyle()),
          pw.SizedBox(height: 4),
          pw.Text(
            'Отметки: «Есть» — ${checklist.haveCount}, '
            'всего документов — ${checklist.total}.',
            style: _smallStyle(),
          ),
          pw.SizedBox(height: 10),
          if (measure.verificationStatus == VerificationStatus.training)
            _pdfNotice(
              'Учебный пример, не проверено. Не является официальной консультацией.',
            ),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: const ['Документ', 'Обязательность', 'Копии', 'Отметка'],
            data: [
              for (final link in measure.sortedDocuments)
                [
                  seed.documentByCode[link.documentCode]?.name ??
                      link.documentCode,
                  link.required ? 'обязательный' : 'по ситуации',
                  '${link.copies}',
                  checklist.markFor(link.documentCode)?.label ?? '—',
                ],
            ],
            headerStyle: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 4,
              vertical: 4,
            ),
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Отметки хранятся только на устройстве и не передаются в КСЗН.',
            style: _smallStyle(),
          ),
          pw.SizedBox(height: 8),
          _pdfNotice(appDisclaimer),
        ],
      ),
    );

    return document.save();
  }

  static pw.Widget _header() {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 8),
      margin: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            appTitle,
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text('Официальные источники', style: _smallStyle()),
        ],
      ),
    );
  }

  static pw.Widget _footer(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Сформировано ${formatDate(DateTime.now())}. '
            'Не является официальной консультацией.',
            style: _smallStyle(),
          ),
          pw.Text(
            '${context.pageNumber} / ${context.pagesCount}',
            style: _smallStyle(),
          ),
        ],
      ),
    );
  }

  static pw.Widget _pdfSection(String title, pw.Widget child) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 10),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 3),
          child,
        ],
      ),
    );
  }

  static pw.Widget _pdfKeyValue(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(
              text: '$label: ',
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.TextSpan(text: value, style: _bodyStyle()),
          ],
        ),
      ),
    );
  }

  static pw.Widget _pdfDocumentRow(MeasureDocument link, SeedData seed) {
    final name =
        seed.documentByCode[link.documentCode]?.name ?? link.documentCode;
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('${link.required ? '•' : '◦'} $name', style: _bodyStyle()),
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 10),
            child: pw.Text(
              '${link.required ? 'обязательный' : 'по ситуации'} · '
              'копий: ${link.copies} · срок: ${link.validityText}',
              style: _smallStyle(),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _pdfChip(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey200,
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Text(text, style: const pw.TextStyle(fontSize: 8)),
    );
  }

  static pw.Widget _pdfNotice(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(text, style: _smallStyle()),
    );
  }

  static pw.TextStyle _bodyStyle() {
    return const pw.TextStyle(fontSize: 9.5, lineSpacing: 2);
  }

  static pw.TextStyle _smallStyle() {
    return const pw.TextStyle(
      fontSize: 8,
      color: PdfColors.grey700,
      lineSpacing: 1.5,
    );
  }

  static String _levelLabel(TerritoryLevel level) {
    return switch (level) {
      TerritoryLevel.federal => 'Федеральная мера',
      TerritoryLevel.regional => 'Региональная мера',
      TerritoryLevel.municipal => 'Муниципальная мера',
    };
  }
}
