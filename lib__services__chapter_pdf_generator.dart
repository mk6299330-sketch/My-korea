import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/books_library_models.dart';
import 'data_repository.dart';

class ChapterPdfGenerator {
  ChapterPdfGenerator._internal();
  static final ChapterPdfGenerator instance = ChapterPdfGenerator._internal();

  static const int _pageWidth = 1240;
  static const int _pageHeight = 1754; // A4 @ 150 DPI

  Future<Uint8List> generateChapterPdf({
    required int bookId,
    required int chapterId,
    String language = 'en',
    ReadingChapterInfo? chapterMeta,
  }) async {
    final repo = DataRepository.instance;
    final vocabDataset = await repo.loadEpsVocab();
    final grammarDataset = await repo.loadGrammar();
    final conversationsMap = await repo.loadConversations();
    final readingDataset = await repo.loadReadingBooks();

    ReadingChapterInfo? resolvedMeta = chapterMeta;
    if (resolvedMeta == null) {
      for (final b in readingDataset.books) {
        for (final c in b.chapters) {
          if (c.chapterId == chapterId) {
            resolvedMeta = c;
            break;
          }
        }
      }
    }

    final baseTitle = grammarDataset.chapterBaseTitles[chapterId];
    final chapterKo = resolvedMeta?.ko.isNotEmpty == true
        ? resolvedMeta!.ko
        : (baseTitle?.ko ?? '제 $chapterId 과');
    final chapterEn = resolvedMeta?.en.isNotEmpty == true
        ? resolvedMeta!.en
        : (baseTitle?.en ?? 'EPS-TOPIK Chapter $chapterId');

    final vocabChapter = vocabDataset.chapters[chapterId];
    final vocabItems = <EpsVocabItem>[
      ...?vocabChapter?.tab1,
      ...?vocabChapter?.tab2,
    ].take(14).toList(growable: false);

    final langKey = (language == 'ur' || language == 'hi' || language == 'en') ? language : 'en';
    final grammarList = grammarDataset.chaptersByLang[langKey] ??
        grammarDataset.chaptersByLang['en'] ??
        const <GrammarChapter>[];
    GrammarChapter? grammarChapter;
    for (final gc in grammarList) {
      if (gc.chapterNumber == chapterId) {
        grammarChapter = gc;
        break;
      }
    }

    final dialogues = conversationsMap[chapterId] ?? const <ConversationDialogue>[];
    final dialogueLines = dialogues.isNotEmpty
        ? dialogues.first.lines.take(8).toList(growable: false)
        : const <ConversationLine>[];

    final pages = <Uint8List>[];

    // Page 1: Cover + Chapter Vocabulary
    pages.add(await _renderPage((canvas, size) {
      _drawHeaderBand(
        canvas,
        size,
        badge: 'EPS-TOPIK • BOOK $bookId • CHAPTER $chapterId',
        titleKo: chapterKo,
        titleEn: chapterEn,
      );

      double y = 340;
      y = _drawSectionTitle(canvas, '1. Key Vocabulary (핵심 어휘)', y);
      y += 12;

      if (vocabItems.isEmpty) {
        _drawText(
          canvas,
          'Vocabulary entries for Chapter $chapterId are available in the Vocabulary module.',
          const Offset(80, 410),
          maxWidth: size.width - 160,
          fontSize: 28,
          color: const Color(0xFF475569),
        );
      } else {
        for (int i = 0; i < vocabItems.length && y < _pageHeight - 150; i++) {
          final item = vocabItems[i];
          final bgPaint = Paint()
            ..color = i.isEven ? const Color(0xFFF8FAFC) : const Color(0xFFFFFFFF);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(76, y, size.width - 152, 82),
              const Radius.circular(14),
            ),
            bgPaint,
          );
          final borderPaint = Paint()
            ..color = const Color(0xFFE2E8F0)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(76, y, size.width - 152, 82),
              const Radius.circular(14),
            ),
            borderPaint,
          );

          _drawText(
            canvas,
            '${i + 1}. ${item.korean}',
            Offset(100, y + 18),
            maxWidth: 440,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F172A),
          );
          final meaning = item.meaningFor(langKey);
          _drawText(
            canvas,
            meaning.isNotEmpty ? meaning : item.phonetic,
            Offset(560, y + 22),
            maxWidth: size.width - 660,
            fontSize: 26,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF334155),
          );
          y += 92;
        }
      }
      _drawFooter(canvas, size, chapterId, 1, 4);
    }));

    // Page 2: Grammar Points
    pages.add(await _renderPage((canvas, size) {
      _drawMiniHeader(canvas, size, 'Chapter $chapterId • Grammar Focus (문법)', chapterEn);
      double y = 210;
      y = _drawSectionTitle(canvas, '2. Grammar Explanations (문법 설명)', y);
      y += 20;

      final points = <GrammarPoint>[
        if (grammarChapter?.grammar1 != null) grammarChapter!.grammar1!,
        if (grammarChapter?.grammar2 != null) grammarChapter!.grammar2!,
      ];

      if (points.isEmpty) {
        _drawText(
          canvas,
          'Grammar study cards for Chapter $chapterId can be reviewed interactively in the Grammar section.',
          Offset(80, y),
          maxWidth: size.width - 160,
          fontSize: 28,
          color: const Color(0xFF475569),
        );
      } else {
        for (int i = 0; i < points.length; i++) {
          final gp = points[i];
          final cardHeight = 560.0;
          final rect = Rect.fromLTWH(76, y, size.width - 152, cardHeight);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(20)),
            Paint()..color = const Color(0xFFF8FAFC),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(20)),
            Paint()
              ..color = const Color(0xFFCBD5E1)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );

          _drawText(
            canvas,
            'Grammar ${i + 1}: ${gp.pattern}',
            Offset(104, y + 26),
            maxWidth: size.width - 208,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1D4ED8),
          );

          double innerY = y + 92;
          innerY += _drawText(
            canvas,
            gp.explanation,
            Offset(104, innerY),
            maxWidth: size.width - 208,
            fontSize: 25,
            color: const Color(0xFF1E293B),
            maxLines: 6,
          );
          innerY += 24;

          _drawText(
            canvas,
            'Examples:',
            Offset(104, innerY),
            maxWidth: size.width - 208,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F766E),
          );
          innerY += 38;

          for (final ex in gp.examplesList.take(4)) {
            if (innerY > y + cardHeight - 54) break;
            innerY += _drawText(
              canvas,
              '• $ex',
              Offset(112, innerY),
              maxWidth: size.width - 224,
              fontSize: 24,
              color: const Color(0xFF334155),
              maxLines: 2,
            );
            innerY += 10;
          }

          y += cardHeight + 36;
        }
      }
      _drawFooter(canvas, size, chapterId, 2, 4);
    }));

    // Page 3: Conversation Dialogue
    pages.add(await _renderPage((canvas, size) {
      _drawMiniHeader(canvas, size, 'Chapter $chapterId • Conversation (대화)', chapterKo);
      double y = 210;
      y = _drawSectionTitle(canvas, '3. Textbook Dialogue (본문 대화)', y);
      y += 20;

      if (dialogueLines.isEmpty) {
        _drawText(
          canvas,
          'Listen and read along with Chapter $chapterId dialogues in the Conversation module.',
          Offset(80, y),
          maxWidth: size.width - 160,
          fontSize: 28,
          color: const Color(0xFF475569),
        );
      } else {
        for (int i = 0; i < dialogueLines.length && y < _pageHeight - 170; i++) {
          final line = dialogueLines[i];
          final rect = Rect.fromLTWH(76, y, size.width - 152, 150);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(16)),
            Paint()..color = i.isEven ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
          );
          _drawText(
            canvas,
            line.speaker,
            Offset(102, y + 18),
            maxWidth: size.width - 204,
            fontSize: 23,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1D4ED8),
          );
          _drawText(
            canvas,
            line.korean,
            Offset(102, y + 52),
            maxWidth: size.width - 204,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
            maxLines: 2,
          );
          final tr = line.translationFor(langKey);
          if (tr.isNotEmpty) {
            _drawText(
              canvas,
              tr,
              Offset(102, y + 102),
              maxWidth: size.width - 204,
              fontSize: 22,
              color: const Color(0xFF475569),
              maxLines: 2,
            );
          }
          y += 168;
        }
      }
      _drawFooter(canvas, size, chapterId, 3, 4);
    }));

    // Page 4: Study Notes & Quick Self-Check
    pages.add(await _renderPage((canvas, size) {
      _drawMiniHeader(canvas, size, 'Chapter $chapterId • Review & Notes', chapterEn);
      double y = 210;
      y = _drawSectionTitle(canvas, '4. Self-Study Checklist & Practice', y);
      y += 24;

      final checklist = [
        'Read all key Korean words aloud using the TTS audio button.',
        'Practice the 2 grammar patterns by creating 3 original sentences.',
        'Shadow the conversation dialogue at 0.8x and 1.0x speech speed.',
        'Complete Flashcards and Vocabulary Practice for Chapter $chapterId.',
        'Reach 10 minutes (600 seconds) of active chapter study to mark completed.',
      ];

      for (int i = 0; i < checklist.length; i++) {
        final rect = Rect.fromLTWH(76, y, size.width - 152, 112);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(16)),
          Paint()..color = const Color(0xFFF0FDF4),
        );
        _drawText(
          canvas,
          '✓  ${checklist[i]}',
          Offset(104, y + 32),
          maxWidth: size.width - 208,
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF166534),
          maxLines: 2,
        );
        y += 130;
      }

      y += 30;
      _drawSectionTitle(canvas, '5. Quick Vocabulary Flash Recall', y);
      y += 20;
      for (final item in vocabItems.take(4)) {
        _drawText(
          canvas,
          '• ${item.korean}  —  ${item.meaningFor(langKey)}',
          Offset(90, y),
          maxWidth: size.width - 180,
          fontSize: 26,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF1E293B),
        );
        y += 54;
      }

      _drawFooter(canvas, size, chapterId, 4, 4);
    }));

    final doc = pw.Document(
      title: 'My Korea - Chapter $chapterId',
      author: 'My Korea EPS-TOPIK',
    );
    for (final png in pages) {
      final image = pw.MemoryImage(png);
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.SizedBox.expand(
            child: pw.Image(image, fit: pw.BoxFit.fill),
          ),
        ),
      );
    }
    return doc.save();
  }

  Future<Uint8List> _renderPage(
    void Function(Canvas canvas, Size size) painter,
  ) async {
    final recorder = ui.PictureRecorder();
    const size = Size(1240, 1754);
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, size.width, size.height),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.white,
    );
    painter(canvas, size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(_pageWidth, _pageHeight);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return byteData!.buffer.asUint8List();
  }

  void _drawHeaderBand(
    Canvas canvas,
    Size size, {
    required String badge,
    required String titleKo,
    required String titleEn,
  }) {
    final rect = Rect.fromLTWH(0, 0, size.width, 290);
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size.width, 290),
        const [Color(0xFF312E81), Color(0xFF4F46E5)],
      );
    canvas.drawRect(rect, paint);

    _drawText(
      canvas,
      badge,
      const Offset(80, 56),
      maxWidth: size.width - 160,
      fontSize: 24,
      fontWeight: FontWeight.w800,
      color: const Color(0xFFC7D2FE),
    );
    _drawText(
      canvas,
      titleKo,
      const Offset(80, 108),
      maxWidth: size.width - 160,
      fontSize: 48,
      fontWeight: FontWeight.w900,
      color: Colors.white,
    );
    _drawText(
      canvas,
      titleEn,
      const Offset(80, 186),
      maxWidth: size.width - 160,
      fontSize: 32,
      fontWeight: FontWeight.w700,
      color: const Color(0xFFE0E7FF),
    );
  }

  void _drawMiniHeader(Canvas canvas, Size size, String title, String sub) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, 165),
      Paint()..color = const Color(0xFF1E293B),
    );
    _drawText(
      canvas,
      title,
      const Offset(76, 42),
      maxWidth: size.width - 152,
      fontSize: 34,
      fontWeight: FontWeight.w800,
      color: Colors.white,
    );
    _drawText(
      canvas,
      sub,
      const Offset(76, 98),
      maxWidth: size.width - 152,
      fontSize: 24,
      fontWeight: FontWeight.w600,
      color: const Color(0xFFCBD5E1),
    );
  }

  double _drawSectionTitle(Canvas canvas, String text, double y) {
    _drawText(
      canvas,
      text,
      Offset(76, y),
      maxWidth: _pageWidth - 152,
      fontSize: 34,
      fontWeight: FontWeight.w900,
      color: const Color(0xFF0F172A),
    );
    canvas.drawRect(
      Rect.fromLTWH(76, y + 48, 120, 5),
      Paint()..color = const Color(0xFF4F46E5),
    );
    return y + 66;
  }

  double _drawText(
    Canvas canvas,
    String text,
    Offset offset, {
    required double maxWidth,
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w500,
    Color color = const Color(0xFF1E293B),
    int maxLines = 3,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: 1.35,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: '...',
    );
    tp.layout(maxWidth: maxWidth);
    tp.paint(canvas, offset);
    return tp.height;
  }

  void _drawFooter(
    Canvas canvas,
    Size size,
    int chapterId,
    int pageNum,
    int totalPages,
  ) {
    canvas.drawLine(
      Offset(76, size.height - 96),
      Offset(size.width - 76, size.height - 96),
      Paint()
        ..color = const Color(0xFFE2E8F0)
        ..strokeWidth = 2,
    );
    _drawText(
      canvas,
      'My Korea • EPS-TOPIK Offline Study Companion (Chapter $chapterId)',
      Offset(76, size.height - 74),
      maxWidth: 820,
      fontSize: 20,
      color: const Color(0xFF64748B),
    );
    _drawText(
      canvas,
      'Page $pageNum / $totalPages',
      Offset(size.width - 230, size.height - 74),
      maxWidth: 160,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: const Color(0xFF334155),
    );
  }
}
