import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/recipe_models.dart';

/// Builds a printer-friendly A4 recipe document and opens the native system print dialog.
class RecipePrintService {
  /// Sanitizes characters not supported by standard Latin-1 PDF fonts (e.g. emojis).
  static String _sanitizePdfText(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (rune == 0x09 ||
          rune == 0x0A ||
          rune == 0x0D ||
          (rune >= 0x20 && rune <= 0x7E) ||
          (rune >= 0xA0 && rune <= 0xFF)) {
        buffer.writeCharCode(rune);
      } else if (rune == 0x2013 || rune == 0x2014) {
        buffer.write('-');
      } else if (rune == 0x201E || rune == 0x201C || rune == 0x201D) {
        buffer.write('"');
      } else if (rune == 0x2018 || rune == 0x2019) {
        buffer.write("'");
      } else if (rune == 0x2022) {
        buffer.write('-');
      }
    }
    return buffer.toString().replaceAll(RegExp(r'[ \t]{2,}'), ' ').trim();
  }

  static Future<Uint8List> buildRecipePdfBytes(
    Recipe recipe, {
    required int activeServings,
    PdfPageFormat pageFormat = PdfPageFormat.a4,
  }) async {
    final doc = pw.Document(
      title: _sanitizePdfText(recipe.title),
      author: 'Rezeptschatz',
    );

    final accentColor = PdfColor.fromHex('#2E7D32');
    final lightBg = PdfColor.fromHex('#F1F8E9');
    final mutedText = PdfColor.fromHex('#555555');

    final metaParts = <String>[
      'Portionen: $activeServings',
      if (recipe.prepMinutes > 0) 'Vorbereitung: ${recipe.prepMinutes} Min.',
      if (recipe.cookMinutes > 0) 'Kochzeit: ${recipe.cookMinutes} Min.',
      if (recipe.restMinutes > 0) 'Ruhezeit: ${recipe.restMinutes} Min.',
    ];

    doc.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(28),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 12),
          child: pw.Text(
            'Rezeptschatz - Seite ${context.pageNumber} / ${context.pagesCount}',
            style: pw.TextStyle(fontSize: 9, color: mutedText),
          ),
        ),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 10),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: accentColor, width: 2),
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  _sanitizePdfText(recipe.title),
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                    color: accentColor,
                  ),
                ),
                if (recipe.description.trim().isNotEmpty) ...[
                  pw.SizedBox(height: 6),
                  pw.Text(
                    _sanitizePdfText(recipe.description),
                    style: pw.TextStyle(fontSize: 11, color: mutedText),
                  ),
                ],
                pw.SizedBox(height: 8),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: pw.BoxDecoration(
                    color: lightBg,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Text(
                    metaParts.join('   |   '),
                    style: pw.TextStyle(
                      fontSize: 10.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Zutaten ($activeServings Portionen)',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: accentColor,
            ),
          ),
          pw.SizedBox(height: 8),
          ...recipe.ingredients.map(
            (ing) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '-  ',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(
                      _sanitizePdfText(
                        ing.formatScaled(recipe.servings, activeServings),
                      ),
                      style: const pw.TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Zubereitung',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: accentColor,
            ),
          ),
          pw.SizedBox(height: 8),
          ...List.generate(recipe.steps.length, (i) {
            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 8),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(
                    width: 22,
                    child: pw.Text(
                      '${i + 1}.',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(
                      _sanitizePdfText(recipe.steps[i]),
                      style: const pw.TextStyle(fontSize: 11, lineSpacing: 2),
                    ),
                  ),
                ],
              ),
            );
          }),
          if (recipe.nutrition.calories > 0) ...[
            pw.SizedBox(height: 12),
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: lightBg,
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                'Naehrwerte pro Portion: ${recipe.nutrition.calories} kcal'
                '  |  Kohlenhydrate: ${recipe.nutrition.carbs} g'
                '  |  Fett: ${recipe.nutrition.fat} g'
                '  |  Eiweiss: ${recipe.nutrition.protein} g',
                style: pw.TextStyle(fontSize: 9.5, color: mutedText),
              ),
            ),
          ],
          if (recipe.notes.trim().isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Text(
              'Notizen',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: accentColor,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              _sanitizePdfText(recipe.notes),
              style: const pw.TextStyle(fontSize: 10.5),
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  /// Opens the native Android / iOS / Desktop / Web print dialog to print on a real printer.
  static Future<bool> printRecipe(
    Recipe recipe, {
    required int activeServings,
  }) async {
    final safeName = _sanitizePdfText(recipe.title)
        .replaceAll(RegExp(r'[^a-zA-Z0-9äöüÄÖÜß _-]'), '')
        .trim();
    return Printing.layoutPdf(
      name: safeName.isNotEmpty ? safeName : 'Rezept',
      onLayout: (PdfPageFormat format) => buildRecipePdfBytes(
        recipe,
        activeServings: activeServings,
        pageFormat: format,
      ),
    );
  }

  /// Generates and shares the recipe PDF (e.g. WhatsApp, Drive, Email, Save as PDF).
  static Future<void> shareRecipePdf(
    Recipe recipe, {
    required int activeServings,
  }) async {
    final bytes = await buildRecipePdfBytes(
      recipe,
      activeServings: activeServings,
    );
    final slug = _sanitizePdfText(recipe.title)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final filename = '${slug.isNotEmpty ? slug : 'rezept'}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }
}
