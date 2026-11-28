import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/books_library_models.dart';
import 'chapter_pdf_generator.dart';

typedef PdfDownloadProgressCallback = void Function(
  int percent,
  String receivedMB,
  String totalMB,
);

class PdfStorageService {
  PdfStorageService._internal();
  static final PdfStorageService instance = PdfStorageService._internal();

  static const _kDownloadedKeys = 'my_korea_downloaded_pdfs_v1';

  final Map<String, Uint8List> _memoryCache = <String, Uint8List>{};
  Set<String> _downloadedKeys = <String>{};
  bool _loaded = false;

  String cacheKey(int bookId, int chapterId) => 'book_${bookId}_chapter_$chapterId';

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    _downloadedKeys = (prefs.getStringList(_kDownloadedKeys) ?? const <String>[]).toSet();
    _loaded = true;
  }

  bool isDownloadedSync(String key) {
    return _memoryCache.containsKey(key) || _downloadedKeys.contains(key);
  }

  Future<Directory> _pdfDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/my_korea_pdfs');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _pdfFile(String key) async {
    final dir = await _pdfDir();
    final safeName = key.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return File('${dir.path}/$safeName.pdf');
  }

  Future<Uint8List?> getCachedPdf(String key) async {
    await ensureLoaded();
    final mem = _memoryCache[key];
    if (mem != null && mem.length > 100) return mem;

    try {
      final file = await _pdfFile(key);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        if (bytes.length > 100) {
          _memoryCache[key] = bytes;
          return bytes;
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> savePdf(String key, Uint8List bytes) async {
    if (bytes.length <= 100) return;
    await ensureLoaded();
    _memoryCache[key] = bytes;
    final file = await _pdfFile(key);
    await file.writeAsBytes(bytes, flush: true);

    _downloadedKeys.add(key);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kDownloadedKeys, _downloadedKeys.toList()..sort());
  }

  Future<void> deletePdf(String key) async {
    await ensureLoaded();
    _memoryCache.remove(key);
    _downloadedKeys.remove(key);
    try {
      final file = await _pdfFile(key);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kDownloadedKeys, _downloadedKeys.toList()..sort());
  }

  bool _isSafeHttpsUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  List<String> _buildCandidateUrls(String rawUrl) {
    final candidates = <String>[];
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return candidates;

    if (trimmed.contains("@gmail's") || trimmed.contains("@gmail%27s")) {
      final fixed = trimmed
          .replaceAll("@gmail%27s", "@gmail.com%27s")
          .replaceAll("@gmail's", "@gmail.com's");
      final fixedEncoded = fixed.replaceAll("'", '%27');
      if (_isSafeHttpsUrl(fixedEncoded)) candidates.add(fixedEncoded);
      final fixedRaw = fixed.replaceAll('%27', "'");
      if (fixedRaw != fixedEncoded && _isSafeHttpsUrl(fixedRaw)) {
        candidates.add(fixedRaw);
      }
    }

    final encoded = trimmed.replaceAll("'", '%27');
    final raw = trimmed.replaceAll('%27', "'");
    if (_isSafeHttpsUrl(encoded) && !candidates.contains(encoded)) {
      candidates.add(encoded);
    }
    if (_isSafeHttpsUrl(raw) && !candidates.contains(raw)) {
      candidates.add(raw);
    }
    return candidates;
  }

  Future<Uint8List> downloadOrGenerateChapterPdf({
    required ReadingChapterInfo chapter,
    required String language,
    required PdfDownloadProgressCallback onProgress,
    bool forceOfflineGenerate = false,
  }) async {
    final key = cacheKey(chapter.bookId, chapter.chapterId);

    if (!forceOfflineGenerate) {
      final existing = await getCachedPdf(key);
      if (existing != null) {
        onProgress(100, '', '');
        return existing;
      }

      final candidates = _buildCandidateUrls(chapter.pdfUrl);
      for (final url in candidates) {
        for (int attempt = 1; attempt <= 2; attempt++) {
          final client = http.Client();
          try {
            if (attempt > 1) {
              await Future<void>.delayed(Duration(milliseconds: 450 * attempt));
            }
            final uri = Uri.parse(url);
            final request = http.Request('GET', uri);
            final streamed = await client.send(request).timeout(const Duration(seconds: 35));
            if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
              final totalBytes = streamed.contentLength ?? 0;
              final totalMB = totalBytes > 0
                  ? (totalBytes / (1024 * 1024)).toStringAsFixed(1)
                  : '';
              final chunks = <int>[];
              int received = 0;

              await for (final chunk in streamed.stream) {
                chunks.addAll(chunk);
                received += chunk.length;
                final recMB = (received / (1024 * 1024)).toStringAsFixed(1);
                final pct = totalBytes > 0
                    ? ((received / totalBytes) * 100).round().clamp(1, 99)
                    : ((received / (5.5 * 1024 * 1024)) * 100).round().clamp(1, 95);
                onProgress(pct, recMB, totalMB);
              }

              final bytes = Uint8List.fromList(chunks);
              // Verify valid PDF signature (%PDF)
              if (bytes.length > 100 &&
                  bytes[0] == 0x25 &&
                  bytes[1] == 0x50 &&
                  bytes[2] == 0x44 &&
                  bytes[3] == 0x46) {
                onProgress(100, '', totalMB);
                await savePdf(key, bytes);
                return bytes;
              }
            }
          } catch (_) {
            // Try next attempt or fallback to offline generator
          } finally {
            client.close();
          }
        }
      }
    }

    // Offline / Fallback Study PDF Generator (100% offline-capable)
    onProgress(55, '0.4', '0.6');
    final generated = await ChapterPdfGenerator.instance.generateChapterPdf(
      bookId: chapter.bookId,
      chapterId: chapter.chapterId,
      language: language,
      chapterMeta: chapter,
    );
    onProgress(100, '0.6', '0.6');
    await savePdf(key, generated);
    return generated;
  }
}
