import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../core/app_themes.dart';
import '../models/books_library_models.dart';
import '../services/pdf_storage_service.dart';
import '../services/reading_progress_service.dart';
import 'themed_header.dart';

class InAppPdfReader extends StatefulWidget {
  final AppThemeConfig theme;
  final ReadingChapterInfo chapter;
  final String language;
  final VoidCallback onBack;
  final VoidCallback? onPreviousChapter;
  final VoidCallback? onNextChapter;
  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback? onProgressUpdated;

  const InAppPdfReader({
    super.key,
    required this.theme,
    required this.chapter,
    this.language = 'en',
    required this.onBack,
    this.onPreviousChapter,
    this.onNextChapter,
    this.canGoPrevious = false,
    this.canGoNext = false,
    this.onProgressUpdated,
  });

  @override
  State<InAppPdfReader> createState() => _InAppPdfReaderState();
}

class _InAppPdfReaderState extends State<InAppPdfReader> with WidgetsBindingObserver {
  Uint8List? _pdfBytes;
  final List<Uint8List> _thumbnails = <Uint8List>[];
  final Map<int, Uint8List> _highResPages = <int, Uint8List>{};
  final Set<int> _loadingPages = <int>{};

  bool _isCheckingCache = true;
  bool _isRenderingPdf = false;
  bool _isDownloading = false;
  int _downloadPercent = 0;
  String _receivedMB = '';
  String _totalMB = '';
  String? _errorMessage;

  int _currentPage = 1;
  int _totalPages = 1;
  double _zoom = 1.0;
  bool _isSinglePage = true;
  bool _showThumbnails = false;
  bool _isImmersive = false;

  int _studySeconds = 0;
  bool _isAppActive = true;
  Timer? _studyTimer;
  int _loadGeneration = 0;

  final TransformationController _singleZoomController = TransformationController();
  final ScrollController _continuousScrollController = ScrollController();

  String get _cacheKey =>
      PdfStorageService.instance.cacheKey(widget.chapter.bookId, widget.chapter.chapterId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initChapter();
  }

  @override
  void didUpdateWidget(covariant InAppPdfReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chapter.chapterId != widget.chapter.chapterId ||
        oldWidget.chapter.bookId != widget.chapter.bookId) {
      _flushStudyTime();
      _resetForNewChapter();
      _initChapter();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppActive = state == AppLifecycleState.resumed;
    if (!_isAppActive) {
      _flushStudyTime();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _studyTimer?.cancel();
    _flushStudyTime();
    _singleZoomController.dispose();
    _continuousScrollController.dispose();
    super.dispose();
  }

  void _resetForNewChapter() {
    _loadGeneration++;
    _studyTimer?.cancel();
    _pdfBytes = null;
    _thumbnails.clear();
    _highResPages.clear();
    _loadingPages.clear();
    _isCheckingCache = true;
    _isRenderingPdf = false;
    _isDownloading = false;
    _downloadPercent = 0;
    _errorMessage = null;
    _currentPage = 1;
    _totalPages = 1;
    _zoom = 1.0;
    _singleZoomController.value = Matrix4.identity();
  }

  Future<void> _initChapter() async {
    final gen = _loadGeneration;
    await ReadingProgressService.instance.ensureLoaded();
    await PdfStorageService.instance.ensureLoaded();
    if (!mounted || gen != _loadGeneration) return;

    _studySeconds = ReadingProgressService.instance.getStudySeconds(
      widget.chapter.bookId,
      widget.chapter.chapterId,
    );

    final cached = await PdfStorageService.instance.getCachedPdf(_cacheKey);
    if (!mounted || gen != _loadGeneration) return;

    if (cached != null) {
      setState(() {
        _pdfBytes = cached;
        _isCheckingCache = false;
      });
      await _loadPdfPages(cached, gen);
    } else {
      setState(() {
        _isCheckingCache = false;
      });
    }
  }

  Future<void> _startDownload({bool forceOfflineGenerate = false}) async {
    final gen = _loadGeneration;
    setState(() {
      _isDownloading = true;
      _downloadPercent = 0;
      _receivedMB = '';
      _totalMB = '';
      _errorMessage = null;
    });

    try {
      final bytes = await PdfStorageService.instance.downloadOrGenerateChapterPdf(
        chapter: widget.chapter,
        language: widget.language,
        forceOfflineGenerate: forceOfflineGenerate,
        onProgress: (pct, recMB, totMB) {
          if (!mounted || gen != _loadGeneration) return;
          setState(() {
            _downloadPercent = pct;
            _receivedMB = recMB;
            _totalMB = totMB;
          });
        },
      );

      if (!mounted || gen != _loadGeneration) return;
      setState(() {
        _isDownloading = false;
        _pdfBytes = bytes;
      });
      await _loadPdfPages(bytes, gen);
    } catch (e) {
      if (!mounted || gen != _loadGeneration) return;
      setState(() {
        _isDownloading = false;
        _errorMessage = 'Could not load chapter PDF. Please try offline study mode.';
      });
    }
  }

  Future<void> _loadPdfPages(Uint8List bytes, int gen) async {
    setState(() {
      _isRenderingPdf = true;
      _errorMessage = null;
      _thumbnails.clear();
      _highResPages.clear();
    });

    try {
      // Rasterize crisp lightweight thumbnails to obtain page count & thumbnail strip
      await for (final raster in Printing.raster(bytes, dpi: 44)) {
        if (!mounted || gen != _loadGeneration) return;
        final png = await raster.toPng();
        if (!mounted || gen != _loadGeneration) return;
        _thumbnails.add(png);
      }

      if (_thumbnails.isEmpty) {
        throw StateError('PDF has 0 pages');
      }

      if (!mounted || gen != _loadGeneration) return;
      setState(() {
        _totalPages = _thumbnails.length;
        _currentPage = 1;
        _isRenderingPdf = false;
      });

      // Render first 2 pages in high resolution immediately
      unawaited(_ensureHighResPage(0, gen));
      if (_totalPages > 1) {
        unawaited(_ensureHighResPage(1, gen));
      }

      _startStudyTimer();
    } catch (_) {
      if (!mounted || gen != _loadGeneration) return;
      setState(() {
        _isRenderingPdf = false;
        _errorMessage = 'Unable to render PDF pages. You can generate an offline study PDF instead.';
      });
    }
  }

  Future<void> _ensureHighResPage(int pageIndex, int gen) async {
    final bytes = _pdfBytes;
    if (bytes == null) return;
    if (pageIndex < 0 || pageIndex >= _totalPages) return;
    if (_highResPages.containsKey(pageIndex) || _loadingPages.contains(pageIndex)) return;

    _loadingPages.add(pageIndex);
    try {
      await for (final raster in Printing.raster(bytes, pages: [pageIndex], dpi: 150)) {
        if (!mounted || gen != _loadGeneration) return;
        final png = await raster.toPng();
        if (!mounted || gen != _loadGeneration) return;
        // Evict oldest if cache exceeds 12 pages to stay memory-efficient
        if (_highResPages.length >= 12) {
          final keys = _highResPages.keys.toList();
          for (final k in keys) {
            if ((k - (_currentPage - 1)).abs() > 4) {
              _highResPages.remove(k);
              break;
            }
          }
        }
        setState(() {
          _highResPages[pageIndex] = png;
        });
      }
    } catch (_) {
      // Fallback to thumbnail silently
    } finally {
      _loadingPages.remove(pageIndex);
    }
  }

  void _startStudyTimer() {
    _studyTimer?.cancel();
    _studyTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isAppActive || _pdfBytes == null || _isRenderingPdf) return;
      if (_studySeconds >= ReadingProgressService.targetStudySeconds) return;

      final next = _studySeconds + 1;
      setState(() {
        _studySeconds = next;
      });

      if (next % 5 == 0 || next >= ReadingProgressService.targetStudySeconds) {
        ReadingProgressService.instance.saveStudySeconds(
          widget.chapter.bookId,
          widget.chapter.chapterId,
          next,
        );
        if (next >= ReadingProgressService.targetStudySeconds) {
          widget.onProgressUpdated?.call();
        }
      }
    });
  }

  void _flushStudyTime() {
    if (_studySeconds > 0) {
      ReadingProgressService.instance.saveStudySeconds(
        widget.chapter.bookId,
        widget.chapter.chapterId,
        _studySeconds,
      );
      widget.onProgressUpdated?.call();
    }
  }

  void _goToPage(int page) {
    final target = page.clamp(1, _totalPages);
    setState(() {
      _currentPage = target;
      _zoom = 1.0;
      _singleZoomController.value = Matrix4.identity();
    });
    unawaited(_ensureHighResPage(target - 1, _loadGeneration));
    if (target < _totalPages) {
      unawaited(_ensureHighResPage(target, _loadGeneration));
    }
    if (!_isSinglePage && _continuousScrollController.hasClients) {
      final estimatedOffset = (target - 1) * 520.0;
      _continuousScrollController.animateTo(
        estimatedOffset.clamp(
          0.0,
          _continuousScrollController.position.maxScrollExtent,
        ),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    }
  }

  void _setZoom(double nextZoom) {
    final clamped = nextZoom.clamp(1.0, 3.0);
    setState(() {
      _zoom = clamped;
      _singleZoomController.value = Matrix4.identity()..scale(clamped);
    });
  }

  String _formatTimer(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme.isDark;
    final bodyBg = isDark ? kDarkAppBg : kLightAppBg;
    final cardBg = isDark ? kDarkCardBg : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final mutedColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final isCompleted = ReadingProgressService.instance.isCompleted(widget.chapter.chapterId) ||
        _studySeconds >= ReadingProgressService.targetStudySeconds;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isImmersive) {
          setState(() => _isImmersive = false);
        } else {
          widget.onBack();
        }
      },
      child: Scaffold(
        backgroundColor: bodyBg,
        body: Column(
          children: [
            if (!_isImmersive)
              ThemedHeader(
                title: 'Ch ${widget.chapter.chapterId} • ${widget.chapter.en}',
                theme: widget.theme,
                onBack: widget.onBack,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? const Color(0xFF10B981)
                        : (widget.theme.isLightHeader
                            ? Colors.black.withValues(alpha: 0.08)
                            : Colors.white.withValues(alpha: 0.18)),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isCompleted ? Icons.check_circle_rounded : Icons.timer_rounded,
                        size: 14,
                        color: isCompleted
                            ? Colors.white
                            : (widget.theme.isLightHeader ? const Color(0xFF1E293B) : Colors.white),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isCompleted ? 'Done' : '${_formatTimer(_studySeconds)}/10:00',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isCompleted
                              ? Colors.white
                              : (widget.theme.isLightHeader ? const Color(0xFF1E293B) : Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: _buildBody(
                isDark: isDark,
                bodyBg: bodyBg,
                cardBg: cardBg,
                textColor: textColor,
                mutedColor: mutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody({
    required bool isDark,
    required Color bodyBg,
    required Color cardBg,
    required Color textColor,
    required Color mutedColor,
  }) {
    if (_isCheckingCache || _isRenderingPdf) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: widget.theme.accentSolidColor),
            const SizedBox(height: 14),
            Text(
              _isRenderingPdf ? 'Rendering chapter pages...' : 'Checking offline storage...',
              style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }

    if (_pdfBytes == null || _errorMessage != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x140F172A),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: widget.theme.accentSolidColor.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.picture_as_pdf_rounded,
                    size: 34,
                    color: widget.theme.accentSolidColor,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Book ${widget.chapter.bookId} • Chapter ${widget.chapter.chapterId}',
                  style: TextStyle(
                    color: widget.theme.accentSolidColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.chapter.ko,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.chapter.en,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mutedColor, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (_isDownloading) ...[
                  LinearProgressIndicator(
                    value: _downloadPercent > 0 ? _downloadPercent / 100.0 : null,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(999),
                    backgroundColor: widget.theme.accentSolidColor.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation<Color>(widget.theme.accentSolidColor),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _totalMB.isNotEmpty
                        ? 'Downloading... $_downloadPercent% ($_receivedMB / $_totalMB MB)'
                        : 'Preparing offline PDF... $_downloadPercent%',
                    style: TextStyle(
                      color: mutedColor,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _startDownload(forceOfflineGenerate: false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.theme.accentSolidColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.download_rounded),
                      label: Text(
                        'Download Chapter ${widget.chapter.chapterId}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _startDownload(forceOfflineGenerate: true),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textColor,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.offline_bolt_rounded, size: 19),
                      label: const Text(
                        'Generate Offline Study PDF',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        Column(
          children: [
            if (!_isImmersive) _buildToolbar(isDark, cardBg, textColor, mutedColor),
            Expanded(
              child: _isSinglePage
                  ? _buildSinglePageViewer(isDark)
                  : _buildContinuousScrollViewer(isDark),
            ),
            if (!_isImmersive && _showThumbnails && _thumbnails.isNotEmpty)
              _buildThumbnailsStrip(isDark, cardBg),
            if (!_isImmersive) _buildBottomBar(isDark, cardBg, textColor, mutedColor),
          ],
        ),
        if (_isImmersive)
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            right: 14,
            child: Material(
              color: Colors.black.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                onTap: () => setState(() => _isImmersive = false),
                borderRadius: BorderRadius.circular(999),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.fullscreen_exit_rounded, color: Colors.white, size: 18),
                      SizedBox(width: 6),
                      Text(
                        'Exit Full Screen',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildToolbar(bool isDark, Color cardBg, Color textColor, Color mutedColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cardBg,
        border: Border(
          bottom: BorderSide(
            color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Zoom Out',
            onPressed: _zoom > 1.0 ? () => _setZoom(_zoom - 0.25) : null,
            icon: const Icon(Icons.zoom_out_rounded, size: 20),
          ),
          InkWell(
            onTap: () => _setZoom(1.0),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text(
                '${(_zoom * 100).round()}%',
                style: TextStyle(
                  color: textColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Zoom In',
            onPressed: _zoom < 3.0 ? () => _setZoom(_zoom + 0.25) : null,
            icon: const Icon(Icons.zoom_in_rounded, size: 20),
          ),
          const Spacer(),
          IconButton(
            tooltip: _isSinglePage ? 'Switch to All Pages Scroll' : 'Switch to Single Page',
            onPressed: () {
              setState(() => _isSinglePage = !_isSinglePage);
              unawaited(_ensureHighResPage(_currentPage - 1, _loadGeneration));
            },
            icon: Icon(
              _isSinglePage ? Icons.view_day_rounded : Icons.auto_stories_rounded,
              size: 20,
              color: widget.theme.accentSolidColor,
            ),
          ),
          IconButton(
            tooltip: 'Page Thumbnails',
            onPressed: () => setState(() => _showThumbnails = !_showThumbnails),
            icon: Icon(
              Icons.grid_view_rounded,
              size: 20,
              color: _showThumbnails ? widget.theme.accentSolidColor : mutedColor,
            ),
          ),
          IconButton(
            tooltip: 'Full Screen',
            onPressed: () => setState(() => _isImmersive = true),
            icon: Icon(Icons.fullscreen_rounded, size: 22, color: mutedColor),
          ),
        ],
      ),
    );
  }

  Widget _buildSinglePageViewer(bool isDark) {
    final idx = (_currentPage - 1).clamp(0, _thumbnails.length - 1);
    final bytes = _highResPages[idx] ?? _thumbnails[idx];
    if (!_highResPages.containsKey(idx)) {
      unawaited(_ensureHighResPage(idx, _loadGeneration));
    }

    return GestureDetector(
      onDoubleTap: () {
        _setZoom(_zoom > 1.2 ? 1.0 : 2.0);
      },
      onHorizontalDragEnd: (details) {
        if (_zoom > 1.05) return;
        final v = details.primaryVelocity ?? 0;
        if (v < -350 && _currentPage < _totalPages) {
          _goToPage(_currentPage + 1);
        } else if (v > 350 && _currentPage > 1) {
          _goToPage(_currentPage - 1);
        }
      },
      child: Container(
        color: isDark ? const Color(0xFF0B1120) : const Color(0xFFE2E8F0),
        alignment: Alignment.center,
        child: InteractiveViewer(
          transformationController: _singleZoomController,
          minScale: 1.0,
          maxScale: 3.5,
          onInteractionEnd: (_) {
            final scale = _singleZoomController.value.getMaxScaleOnAxis();
            if ((scale - _zoom).abs() > 0.05) {
              setState(() => _zoom = scale.clamp(1.0, 3.5));
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContinuousScrollViewer(bool isDark) {
    return Container(
      color: isDark ? const Color(0xFF0B1120) : const Color(0xFFE2E8F0),
      child: InteractiveViewer(
        minScale: 1.0,
        maxScale: 3.0,
        child: ListView.separated(
          controller: _continuousScrollController,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          itemCount: _thumbnails.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, index) {
            if (!_highResPages.containsKey(index)) {
              unawaited(_ensureHighResPage(index, _loadGeneration));
            }
            final bytes = _highResPages[index] ?? _thumbnails[index];
            return Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.fitWidth,
                    gaplessPlayback: true,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Page ${index + 1} / $_totalPages',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white60 : const Color(0xFF475569),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildThumbnailsStrip(bool isDark, Color cardBg) {
    return Container(
      height: 92,
      decoration: BoxDecoration(
        color: cardBg,
        border: Border(
          top: BorderSide(
            color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: _thumbnails.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final pageNum = index + 1;
          final selected = pageNum == _currentPage;
          return GestureDetector(
            onTap: () => _goToPage(pageNum),
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: selected
                            ? widget.theme.accentSolidColor
                            : const Color(0xFFCBD5E1),
                        width: selected ? 2.5 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Image.memory(_thumbnails[index], fit: BoxFit.contain),
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$pageNum',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                    color: selected
                        ? widget.theme.accentSolidColor
                        : (isDark ? Colors.white70 : const Color(0xFF475569)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBottomBar(bool isDark, Color cardBg, Color textColor, Color mutedColor) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: cardBg,
          border: Border(
            top: BorderSide(
              color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0),
            ),
          ),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Previous Chapter',
              onPressed: widget.canGoPrevious ? widget.onPreviousChapter : null,
              icon: const Icon(Icons.skip_previous_rounded),
            ),
            IconButton(
              tooltip: 'Previous Page',
              onPressed: _currentPage > 1 ? () => _goToPage(_currentPage - 1) : null,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                'Page $_currentPage of $_totalPages',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next Page',
              onPressed: _currentPage < _totalPages ? () => _goToPage(_currentPage + 1) : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
            IconButton(
              tooltip: 'Next Chapter',
              onPressed: widget.canGoNext ? widget.onNextChapter : null,
              icon: const Icon(Icons.skip_next_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
