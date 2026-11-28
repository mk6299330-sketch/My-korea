import 'package:flutter/material.dart';
import '../services/pdf_storage_service.dart';
import '../widgets/in_app_pdf_reader.dart';
import '../core/app_themes.dart';
import '../models/books_library_models.dart';
import '../services/data_repository.dart';
import '../services/reading_progress_service.dart';
import '../widgets/app_icon_image.dart';
import '../widgets/themed_header.dart';

class ReadingBooksScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final VoidCallback onBack;
  final void Function(String subScreen, int chapterId) onOpenModuleForChapter;

  const ReadingBooksScreen({
    super.key,
    required this.theme,
    required this.onBack,
    required this.onOpenModuleForChapter,
  });

  @override
  State<ReadingBooksScreen> createState() => _ReadingBooksScreenState();
}

class _ReadingBooksScreenState extends State<ReadingBooksScreen> {
  late Future<ReadingBooksDataset> _booksFuture;
  int _selectedBookId = 1;
  int? _activeChapterId;
  bool _progressReady = false;

  @override
  void initState() {
    super.initState();
    _booksFuture = DataRepository.instance.loadReadingBooks();
    _initProgress();
  }

  Future<void> _initProgress() async {
    await ReadingProgressService.instance.ensureLoaded();
    await PdfStorageService.instance.ensureLoaded();
    if (!mounted) return;
    setState(() {
      _selectedBookId = ReadingProgressService.instance.lastBook;
      _progressReady = true;
    });
  }

  Future<void> _openChapterPdf(
    ReadingChapterInfo chapter,
    List<ReadingChapterInfo> allChapters,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _InAppPdfRouteWrapper(
          theme: widget.theme,
          initialChapter: chapter,
          allChapters: allChapters,
          onProgressUpdated: () {
            if (mounted) setState(() {});
          },
          onChapterChanged: (nextCh) {
            ReadingProgressService.instance.setLastVisited(nextCh.bookId, nextCh.chapterId);
            if (mounted) {
              setState(() {
                _selectedBookId = nextCh.bookId;
                _activeChapterId = nextCh.chapterId;
              });
            }
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  void _openChapterStudy(ReadingChapterInfo ch) {
    ReadingProgressService.instance.setLastVisited(ch.bookId, ch.chapterId);
    setState(() {
      _selectedBookId = ch.bookId;
      _activeChapterId = ch.chapterId;
    });
  }

  void _openChapterPicker(List<ReadingBookInfo> books) {
    final allChapters = books.expand((b) => b.chapters).toList(growable: false);
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: cardBg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, controller) {
            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'All Chapters (1–60)',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                    itemCount: allChapters.length,
                    itemBuilder: (_, index) {
                      final ch = allChapters[index];
                      final isSelected = _activeChapterId == ch.chapterId;
                      final done = ReadingProgressService.instance.isCompleted(ch.chapterId);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          tileColor: isSelected
                              ? widget.theme.accentSolidColor
                              : Colors.transparent,
                          leading: CircleAvatar(
                            radius: 15,
                            backgroundColor: isSelected
                                ? Colors.white.withValues(alpha: 0.22)
                                : widget.theme.accentSolidColor.withValues(alpha: 0.14),
                            child: Text(
                              '${ch.chapterId}',
                              style: TextStyle(
                                color: isSelected ? Colors.white : widget.theme.accentSolidColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          title: Text(
                            ch.ko,
                            style: TextStyle(
                              color: isSelected ? Colors.white : textColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            'Book ${ch.bookId} • ${ch.en}',
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white.withValues(alpha: 0.85)
                                  : Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                          trailing: done
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: isSelected
                                      ? Colors.white
                                      : const Color(0xFF10B981),
                                  size: 20,
                                )
                              : null,
                          onTap: () {
                            Navigator.of(ctx).pop();
                            _openChapterStudy(ch);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final mutedColor = widget.theme.isDark ? Colors.white70 : const Color(0xFF64748B);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_activeChapterId != null) {
          setState(() => _activeChapterId = null);
        } else {
          widget.onBack();
        }
      },
      child: FutureBuilder<ReadingBooksDataset>(
        future: _booksFuture,
        builder: (context, snapshot) {
          final dataset = snapshot.data;
          final books = dataset?.books ?? const <ReadingBookInfo>[];

          if (_activeChapterId != null && books.isNotEmpty) {
            final allChapters = books.expand((b) => b.chapters).toList(growable: false);
            final current = allChapters.firstWhere(
              (c) => c.chapterId == _activeChapterId,
              orElse: () => allChapters.first,
            );
            return _buildChapterStudyView(
              books: books,
              chapter: current,
              cardBg: cardBg,
              textColor: textColor,
              mutedColor: mutedColor,
            );
          }

          final currentBook = books.isNotEmpty
              ? books.firstWhere(
                  (b) => b.id == _selectedBookId,
                  orElse: () => books.first,
                )
              : null;

          return Scaffold(
            backgroundColor: widget.theme.appBgColor,
            body: Column(
              children: [
                ThemedHeader(
                  title: 'Reading Books',
                  theme: widget.theme,
                  onBack: widget.onBack,
                ),
                Expanded(
                  child: snapshot.connectionState == ConnectionState.waiting
                      ? const Center(child: CircularProgressIndicator())
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                          children: [
                            // Book 1 & Book 2 Cards
                            Row(
                              children: books.map((book) {
                                final isSelected = book.id == _selectedBookId;
                                final completedCount = _progressReady
                                    ? ReadingProgressService.instance.completedCountForBook(book.id)
                                    : 0;
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: book.id == 1 ? 6 : 0,
                                      left: book.id == 2 ? 6 : 0,
                                    ),
                                    child: InkWell(
                                      onTap: () => setState(() => _selectedBookId = book.id),
                                      borderRadius: BorderRadius.circular(18),
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: cardBg,
                                          borderRadius: BorderRadius.circular(18),
                                          border: Border.all(
                                            color: isSelected
                                                ? widget.theme.accentSolidColor
                                                : Colors.black.withValues(alpha: 0.08),
                                            width: isSelected ? 2 : 1,
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            AppIconImage(
                                              localAsset: book.assetImage,
                                              fallbackIcon: Icons.menu_book_rounded,
                                              fallbackColor: widget.theme.accentSolidColor,
                                              size: 72,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              book.title,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: textColor,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '$completedCount / ${book.chapters.length} done',
                                              style: TextStyle(
                                                color: isSelected
                                                    ? widget.theme.accentSolidColor
                                                    : mutedColor,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                            if (currentBook != null) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                child: Text(
                                  '${currentBook.title} • ${currentBook.subtitle}',
                                  style: TextStyle(
                                    color: mutedColor,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              ...currentBook.chapters.map((ch) {
                                final isDone = _progressReady &&
                                    ReadingProgressService.instance.isCompleted(ch.chapterId);
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Material(
                                    color: cardBg,
                                    borderRadius: BorderRadius.circular(16),
                                    child: InkWell(
                                      onTap: () => _openChapterStudy(ch),
                                      borderRadius: BorderRadius.circular(16),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: isDone
                                                ? const Color(0xFF10B981).withValues(alpha: 0.45)
                                                : Colors.black.withValues(alpha: 0.07),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 38,
                                              height: 38,
                                              decoration: BoxDecoration(
                                                color: widget.theme.accentSolidColor
                                                    .withValues(alpha: 0.12),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Center(
                                                child: Text(
                                                  '${ch.chapterId}',
                                                  style: TextStyle(
                                                    color: widget.theme.accentSolidColor,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    ch.ko,
                                                    style: TextStyle(
                                                      color: textColor,
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w800,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    ch.en,
                                                    style: TextStyle(
                                                      color: mutedColor,
                                                      fontSize: 12.5,
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Icon(
                                              isDone
                                                  ? Icons.check_circle_rounded
                                                  : Icons.chevron_right_rounded,
                                              color: isDone
                                                  ? const Color(0xFF10B981)
                                                  : mutedColor,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildChapterStudyView({
    required List<ReadingBookInfo> books,
    required ReadingChapterInfo chapter,
    required Color cardBg,
    required Color textColor,
    required Color mutedColor,
  }) {
    final isDone = ReadingProgressService.instance.isCompleted(chapter.chapterId);
    final allChapters = books.expand((b) => b.chapters).toList(growable: false);

    return Scaffold(
      backgroundColor: widget.theme.appBgColor,
      body: Column(
        children: [
          ThemedHeader(
            title: 'Reading Books',
            theme: widget.theme,
            onBack: () => setState(() => _activeChapterId = null),
            trailing: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _openChapterPicker(books),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: widget.theme.isLightHeader
                        ? Colors.black.withValues(alpha: 0.08)
                        : Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Ch ${chapter.chapterId}',
                        style: TextStyle(
                          color: widget.theme.isLightHeader
                              ? const Color(0xFF1E293B)
                              : Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: widget.theme.isLightHeader
                            ? const Color(0xFF1E293B)
                            : Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          LinearProgressIndicator(
            value: isDone ? 1.0 : 0.35,
            minHeight: 4,
            backgroundColor: widget.theme.accentSolidColor.withValues(alpha: 0.14),
            valueColor: AlwaysStoppedAnimation<Color>(
              isDone ? const Color(0xFF10B981) : widget.theme.accentSolidColor,
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: widget.theme.accentSolidColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Book ${chapter.bookId} • Chapter ${chapter.chapterId}',
                              style: TextStyle(
                                color: widget.theme.accentSolidColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            isDone
                                ? Icons.check_circle_rounded
                                : Icons.menu_book_rounded,
                            color: isDone
                                ? const Color(0xFF10B981)
                                : widget.theme.accentSolidColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        chapter.ko,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        chapter.en,
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: widget.theme.isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.picture_as_pdf_rounded,
                              color: Color(0xFFD97706),
                              size: 26,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    chapter.pdfFileName,
                                    style: TextStyle(
                                      color: textColor,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    PdfStorageService.instance.isDownloadedSync(PdfStorageService.instance.cacheKey(chapter.bookId, chapter.chapterId)) ? 'Downloaded & Offline Ready ✓' : 'Official EPS-TOPIK PDF • Tap to read & cache offline',
                                    style: TextStyle(
                                      color: mutedColor,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _openChapterPdf(chapter, allChapters),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.theme.accentSolidColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.menu_book_rounded, size: 19),
                          label: const Text(
                            'Open In-App PDF Reader',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await ReadingProgressService.instance.toggleCompleted(chapter.chapterId);
                            if (mounted) setState(() {});
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: isDone ? const Color(0xFF10B981) : textColor,
                            side: BorderSide(
                              color: isDone
                                  ? const Color(0xFF10B981)
                                  : Colors.black.withValues(alpha: 0.14),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            isDone ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded,
                            size: 19,
                          ),
                          label: Text(
                            isDone ? 'Completed' : 'Mark Chapter as Completed',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Practice Chapter ${chapter.chapterId}',
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _QuickModuleCard(
                      label: 'Conversation',
                      icon: Icons.forum_rounded,
                      color: const Color(0xFF2563EB),
                      cardBg: cardBg,
                      textColor: textColor,
                      onTap: () => widget.onOpenModuleForChapter('conversation', chapter.chapterId),
                    ),
                    const SizedBox(width: 8),
                    _QuickModuleCard(
                      label: 'Vocabulary',
                      icon: Icons.style_rounded,
                      color: const Color(0xFF059669),
                      cardBg: cardBg,
                      textColor: textColor,
                      onTap: () => widget.onOpenModuleForChapter('vocabulary', chapter.chapterId),
                    ),
                    const SizedBox(width: 8),
                    _QuickModuleCard(
                      label: 'Grammar',
                      icon: Icons.menu_book_rounded,
                      color: const Color(0xFFD97706),
                      cardBg: cardBg,
                      textColor: textColor,
                      onTap: () => widget.onOpenModuleForChapter('grammar', chapter.chapterId),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: chapter.chapterId > 1
                            ? () => _openChapterStudy(
                                  allChapters.firstWhere(
                                    (c) => c.chapterId == chapter.chapterId - 1,
                                  ),
                                )
                            : null,
                        icon: const Icon(Icons.chevron_left_rounded),
                        label: const Text('Previous'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: chapter.chapterId < 60
                            ? () => _openChapterStudy(
                                  allChapters.firstWhere(
                                    (c) => c.chapterId == chapter.chapterId + 1,
                                  ),
                                )
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.theme.accentSolidColor,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.chevron_right_rounded),
                        label: const Text('Next Chapter'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickModuleCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color cardBg;
  final Color textColor;
  final VoidCallback onTap;

  const _QuickModuleCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.cardBg,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


class _InAppPdfRouteWrapper extends StatefulWidget {
  final AppThemeConfig theme;
  final ReadingChapterInfo initialChapter;
  final List<ReadingChapterInfo> allChapters;
  final VoidCallback onProgressUpdated;
  final ValueChanged<ReadingChapterInfo> onChapterChanged;

  const _InAppPdfRouteWrapper({
    required this.theme,
    required this.initialChapter,
    required this.allChapters,
    required this.onProgressUpdated,
    required this.onChapterChanged,
  });

  @override
  State<_InAppPdfRouteWrapper> createState() => _InAppPdfRouteWrapperState();
}

class _InAppPdfRouteWrapperState extends State<_InAppPdfRouteWrapper> {
  late ReadingChapterInfo _chapter;

  @override
  void initState() {
    super.initState();
    _chapter = widget.initialChapter;
  }

  void _switchChapter(int delta) {
    final idx = widget.allChapters.indexWhere((c) => c.chapterId == _chapter.chapterId);
    if (idx < 0) return;
    final nextIdx = idx + delta;
    if (nextIdx < 0 || nextIdx >= widget.allChapters.length) return;
    final next = widget.allChapters[nextIdx];
    setState(() => _chapter = next);
    widget.onChapterChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final idx = widget.allChapters.indexWhere((c) => c.chapterId == _chapter.chapterId);
    return InAppPdfReader(
      theme: widget.theme,
      chapter: _chapter,
      onBack: () => Navigator.of(context).pop(),
      canGoPrevious: idx > 0,
      canGoNext: idx >= 0 && idx < widget.allChapters.length - 1,
      onPreviousChapter: () => _switchChapter(-1),
      onNextChapter: () => _switchChapter(1),
      onProgressUpdated: widget.onProgressUpdated,
    );
  }
}
