import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../preferences/user_preferences.dart';

/// One row in a clinical summary grid.
class DoctorKv {
  const DoctorKv(this.label, this.value);
  final String label;
  final String value;
}

/// Tone for a paragraph line in a doctor PDF section.
enum DoctorLineTone { normal, alert }

/// One text line in a doctor PDF section (alert = red).
class DoctorLine {
  const DoctorLine(this.text, {this.tone = DoctorLineTone.normal});

  final String text;
  final DoctorLineTone tone;
}

/// A titled block: paragraphs, styled lines, and/or a table.
class DoctorSection {
  const DoctorSection({
    required this.title,
    this.paragraphs = const [],
    this.lines = const [],
    this.tableHeaders,
    this.tableRows,
  });

  final String title;
  final List<String> paragraphs;
  /// Preferred over [paragraphs] when you need red / alert styling.
  final List<DoctorLine> lines;
  final List<String>? tableHeaders;
  final List<List<String>>? tableRows;
}

/// Structured clinical report used to build a PDF document.
class DoctorReport {
  const DoctorReport({
    required this.title,
    this.clinicalFocus,
    this.summary = const [],
    this.sections = const [],
    this.pregnancyWeek,
    this.patientNote,
  });

  final String title;
  final String? clinicalFocus;
  final List<DoctorKv> summary;
  final List<DoctorSection> sections;
  final int? pregnancyWeek;
  final String? patientNote;

  bool get hasContent =>
      summary.isNotEmpty ||
      sections.any(
        (s) =>
            s.paragraphs.isNotEmpty ||
            s.lines.isNotEmpty ||
            (s.tableRows != null && s.tableRows!.isNotEmpty),
      );

  /// True when there is tabular / summary data worth sending clinically.
  bool get hasMeasurableData =>
      summary.isNotEmpty ||
      sections.any((s) => s.tableRows != null && s.tableRows!.isNotEmpty);
}

/// Builds and shares clinician-ready PDF documents (with text backup).
abstract final class DoctorShare {
  static int? get pregnancyWeek {
    try {
      return UserPreferences.instance.currentPregnancyWeek;
    } catch (_) {
      return null;
    }
  }

  static String nowStamp() {
    final n = DateTime.now();
    return '${date(n)} · ${clock(n)}';
  }

  static String date(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  static String clock(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m ${d.hour >= 12 ? 'PM' : 'AM'}';
  }

  static String mmss(Duration duration) {
    final total = duration.inSeconds.clamp(0, 99 * 60 + 59);
    return '${(total ~/ 60).toString().padLeft(2, '0')}:'
        '${(total % 60).toString().padLeft(2, '0')}';
  }

  /// Kept for older call sites that still assemble plain text.
  static String header({
    required String title,
    int? pregnancyWeek,
    String? patientNote,
  }) {
    final week = pregnancyWeek ?? DoctorShare.pregnancyWeek;
    final buf = StringBuffer()
      ..writeln(title.toUpperCase())
      ..writeln('Patient self-tracking report for my doctor / midwife')
      ..writeln('Generated: ${nowStamp()}');
    if (week != null) {
      buf.writeln('Pregnancy week (app estimate): $week');
    }
    if (patientNote != null && patientNote.trim().isNotEmpty) {
      buf.writeln('Note from me: ${patientNote.trim()}');
    }
    buf.writeln('');
    return buf.toString();
  }

  static String footer() =>
      '\n---\n'
      'This report was generated from my pregnancy app tracking tools. '
      'It is for clinical conversation support only and is not a diagnosis '
      'or substitute for professional assessment.\n';

  static String textFromReport(DoctorReport report) {
    final buf = StringBuffer(
      header(
        title: report.title,
        pregnancyWeek: report.pregnancyWeek,
        patientNote: report.patientNote,
      ),
    );
    if (report.clinicalFocus != null &&
        report.clinicalFocus!.trim().isNotEmpty) {
      buf.writeln('Focus: ${report.clinicalFocus!.trim()}');
      buf.writeln('');
    }
    if (report.summary.isNotEmpty) {
      buf.writeln('SUMMARY');
      for (final kv in report.summary) {
        buf.writeln('- ${kv.label}: ${kv.value}');
      }
      buf.writeln('');
    }
    for (final section in report.sections) {
      buf.writeln(section.title.toUpperCase());
      if (section.lines.isNotEmpty) {
        for (final line in section.lines) {
          buf.writeln(line.text);
        }
      } else {
        for (final p in section.paragraphs) {
          buf.writeln(p);
        }
      }
      final headers = section.tableHeaders;
      final rows = section.tableRows;
      if (headers != null && rows != null && rows.isNotEmpty) {
        buf.writeln(headers.join(' | '));
        for (final row in rows) {
          buf.writeln(row.join(' | '));
        }
      }
      buf.writeln('');
    }
    buf.write(footer());
    return buf.toString();
  }

  static Future<Uint8List> buildPdfBytes(DoctorReport report) async {
    final week = report.pregnancyWeek ?? pregnancyWeek;
    final doc = pw.Document(
      title: report.title,
      author: 'Pregnancy app patient report',
      subject: 'Self-monitoring report for clinical review',
    );

    const ink = PdfColor.fromInt(0xFF1F2A37);
    const muted = PdfColor.fromInt(0xFF5B6470);
    const line = PdfColor.fromInt(0xFFD7DEE7);
    const band = PdfColor.fromInt(0xFFF3F6FA);
    const accent = PdfColor.fromInt(0xFF2F5D8C);

    pw.Widget sectionTitle(String text) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 14, bottom: 6),
          padding: const pw.EdgeInsets.only(bottom: 4),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: line, width: 1)),
          ),
          child: pw.Text(
            text,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: accent,
            ),
          ),
        );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 40),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: band,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: line),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'PATIENT SELF-MONITORING REPORT',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: accent,
                      letterSpacing: 0.6,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    report.title,
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: ink,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Generated: ${nowStamp()}'
                    '${week == null ? '' : '   ·   Pregnancy week (app estimate): $week'}',
                    style: const pw.TextStyle(fontSize: 9.5, color: muted),
                  ),
                  if (report.clinicalFocus != null &&
                      report.clinicalFocus!.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Clinical focus: ${report.clinicalFocus!.trim()}',
                      style: const pw.TextStyle(fontSize: 9.5, color: muted),
                    ),
                  ],
                  if (report.patientNote != null &&
                      report.patientNote!.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Patient note: ${report.patientNote!.trim()}',
                      style: const pw.TextStyle(fontSize: 9.5, color: muted),
                    ),
                  ],
                ],
              ),
            ),
            pw.SizedBox(height: 8),
          ],
        ),
        footer: (context) => pw.Column(
          children: [
            pw.Divider(color: line, thickness: 0.8),
            pw.SizedBox(height: 4),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Text(
                    'For clinical conversation support only — not a diagnosis.',
                    style: const pw.TextStyle(fontSize: 8, color: muted),
                  ),
                ),
                pw.Text(
                  'Page ${context.pageNumber} of ${context.pagesCount}',
                  style: const pw.TextStyle(fontSize: 8, color: muted),
                ),
              ],
            ),
          ],
        ),
        build: (context) {
          final widgets = <pw.Widget>[];

          if (report.summary.isNotEmpty) {
            widgets.add(sectionTitle('Summary'));
            widgets.add(
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: line),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Table(
                  columnWidths: {
                    0: const pw.FlexColumnWidth(1.2),
                    1: const pw.FlexColumnWidth(2),
                  },
                  children: [
                    for (final kv in report.summary)
                      pw.TableRow(
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.only(
                              bottom: 5,
                              right: 8,
                            ),
                            child: pw.Text(
                              kv.label,
                              style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: ink,
                              ),
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.only(bottom: 5),
                            child: pw.Text(
                              kv.value,
                              style: const pw.TextStyle(
                                fontSize: 10,
                                color: ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          }

          if (!report.hasContent) {
            widgets.add(sectionTitle('Data'));
            widgets.add(
              pw.Text(
                'No entries were available when this report was generated.',
                style: const pw.TextStyle(fontSize: 10, color: muted),
              ),
            );
          }

          for (final section in report.sections) {
            widgets.add(sectionTitle(section.title));
            final styledLines = section.lines.isNotEmpty
                ? section.lines
                : section.paragraphs
                    .map((p) => DoctorLine(p))
                    .toList(growable: false);
            for (final line in styledLines) {
              final isAlert = line.tone == DoctorLineTone.alert;
              widgets.add(
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 6),
                  child: pw.Text(
                    line.text,
                    style: pw.TextStyle(
                      fontSize: 10,
                      height: 1.35,
                      color: isAlert ? PdfColors.red700 : ink,
                      fontWeight:
                          isAlert ? pw.FontWeight.bold : pw.FontWeight.normal,
                    ),
                  ),
                ),
              );
            }
            final headers = section.tableHeaders;
            final rows = section.tableRows;
            if (headers != null &&
                rows != null &&
                headers.isNotEmpty &&
                rows.isNotEmpty) {
              widgets.add(
                pw.TableHelper.fromTextArray(
                  headers: headers,
                  data: rows,
                  headerStyle: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: ink,
                  ),
                  cellStyle: const pw.TextStyle(fontSize: 8.5, color: ink),
                  headerDecoration: const pw.BoxDecoration(color: band),
                  border: pw.TableBorder.all(color: line, width: 0.6),
                  cellPadding: const pw.EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 5,
                  ),
                  columnWidths: {
                    for (var i = 0; i < headers.length; i++)
                      i: const pw.FlexColumnWidth(1),
                  },
                ),
              );
            }
          }

          widgets.add(pw.SizedBox(height: 16));
          widgets.add(
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: band,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Text(
                'Disclaimer: This document was generated from patient '
                'self-tracking in a pregnancy wellness app. Values and labels '
                'are not validated medical devices or diagnoses. Please '
                'interpret in clinical context.',
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  height: 1.35,
                  color: muted,
                ),
              ),
            ),
          );

          return widgets;
        },
      ),
    );

    return doc.save();
  }

  static Future<File> _writeTempPdf({
    required String fileStem,
    required Uint8List bytes,
  }) async {
    // Use Dart's system temp (no path_provider / JNI) to avoid Android
    // libdartjni.so load failures on some devices/emulators.
    final safe = fileStem
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final name = '${safe.isEmpty ? 'report' : safe}_$stamp.pdf';
    final file = File('${Directory.systemTemp.path}${Platform.pathSeparator}$name');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static Future<void> sharePdf({
    required DoctorReport report,
    required String subject,
  }) async {
    final bytes = await buildPdfBytes(report);
    final fileName =
        '${report.title.replaceAll(RegExp(r'[\\\\/:*?"<>|]'), '_')}.pdf';
    final message =
        'Please find my ${report.title} PDF attached for your review.';

    // Write with Dart IO only (avoids path_provider → libdartjni.so crashes).
    final file = await _writeTempPdf(fileStem: report.title, bytes: bytes);
    try {
      await Share.shareXFiles(
        [
          XFile(
            file.path,
            mimeType: 'application/pdf',
            name: fileName,
          ),
        ],
        subject: subject,
        text: message,
      );
      return;
    } catch (_) {
      // Some Android builds still fail file share; try in-memory XFile.
    }

    await Share.shareXFiles(
      [
        XFile.fromData(
          bytes,
          mimeType: 'application/pdf',
          name: fileName,
        ),
      ],
      subject: subject,
      text: message,
    );
  }

  static Future<void> shareText({
    required String subject,
    required String body,
  }) {
    return Share.share(body, subject: subject);
  }

  static Future<void> copyText(
    BuildContext context, {
    required String body,
  }) async {
    await Clipboard.setData(ClipboardData(text: body));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied — paste into a message or email for your doctor'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Prefer [report] (PDF). [body] is only used as a text backup if provided.
  static Future<void> present(
    BuildContext context, {
    required String subject,
    DoctorReport? report,
    String? body,
    String emptyMessage =
        'Nothing to share yet. Log a few entries first, then try again.',
  }) async {
    final resolvedReport = report;
    final textBody = body ??
        (resolvedReport == null ? '' : textFromReport(resolvedReport));

    if (resolvedReport == null && textBody.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(emptyMessage)),
      );
      return;
    }

    if (resolvedReport != null && !resolvedReport.hasMeasurableData) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(emptyMessage)),
      );
      return;
    }

    var sharing = false;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFF9F5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD2C2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Share with your care team',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF4A2A24),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Creates a clear PDF document your doctor or midwife can open and review quickly.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: Color(0xFF8A6A62),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: sharing
                          ? null
                          : () async {
                              setModalState(() => sharing = true);
                              try {
                                if (resolvedReport != null) {
                                  await sharePdf(
                                    report: resolvedReport,
                                    subject: subject,
                                  );
                                } else {
                                  // Legacy text-only callers: wrap into a simple PDF.
                                  final wrapped = DoctorReport(
                                    title: subject,
                                    sections: [
                                      DoctorSection(
                                        title: 'Report details',
                                        paragraphs: textBody
                                            .split('\n')
                                            .where((l) => l.trim().isNotEmpty)
                                            .toList(),
                                      ),
                                    ],
                                  );
                                  await sharePdf(
                                    report: wrapped,
                                    subject: subject,
                                  );
                                }
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                              } catch (_) {
                                // Native share/JNI failures on some Android builds:
                                // still let the user send the report as text.
                                try {
                                  await shareText(
                                    subject: subject,
                                    body: textBody,
                                  );
                                  if (sheetContext.mounted) {
                                    Navigator.pop(sheetContext);
                                  }
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'PDF share isn’t available on this device — sent as text instead.',
                                        ),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                } catch (e2) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Couldn’t share right now. Try Copy text backup. ($e2)',
                                        ),
                                      ),
                                    );
                                  }
                                }
                              } finally {
                                if (context.mounted) {
                                  setModalState(() => sharing = false);
                                }
                              }
                            },
                      icon: sharing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.picture_as_pdf_rounded),
                      label: Text(
                        sharing ? 'Preparing PDF…' : 'Share PDF document',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFC24D7F),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: sharing
                          ? null
                          : () async {
                              Navigator.pop(sheetContext);
                              await copyText(context, body: textBody);
                            },
                      icon: const Icon(Icons.copy_all_rounded),
                      label: const Text('Copy text backup'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4A2A24),
                        side: const BorderSide(color: Color(0xFFFFD2C2)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: sharing
                          ? null
                          : () => Navigator.pop(sheetContext),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(color: Color(0xFF8A6A62)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  static Widget appBarIcon({
    required VoidCallback? onPressed,
    Color? color,
  }) {
    return IconButton(
      tooltip: 'Share PDF with doctor',
      onPressed: onPressed,
      icon: Icon(Icons.picture_as_pdf_outlined, color: color),
    );
  }
}
