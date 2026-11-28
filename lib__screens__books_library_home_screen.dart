import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../services/audio_player_service.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';
import '../widgets/app_icon_image.dart';
import '../widgets/themed_header.dart';
import 'conversation_screen.dart';
import 'eps_vocab_screen.dart';
import 'grammar_screen.dart';
import 'reading_books_screen.dart';

class BooksLibraryHomeScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onExitToHome;
  final ValueChanged<bool>? onSubScreenActiveChanged;

  const BooksLibraryHomeScreen({
    super.key,
    required this.theme,
    required this.settings,
    required this.onExitToHome,
    this.onSubScreenActiveChanged,
  });

  @override
  State<BooksLibraryHomeScreen> createState() => _BooksLibraryHomeScreenState();
}

class _BooksLibraryHomeScreenState extends State<BooksLibraryHomeScreen> {
  static const String _baseIconsUrl =
      "https://rvyclvcttmywjconzxeh.supabase.co/storage/v1/object/public/mk6299330@gmail.com's%20Org/Icons/Books%20library";

  String? _subScreen;
  int _initialChapter = 1;

  void _openSub(String id, {int chapter = 1}) {
    setState(() {
      _subScreen = id;
      _initialChapter = chapter;
    });
    widget.onSubScreenActiveChanged?.(true);
  }

  void _closeSub() {
    AudioPlayerService.instance.stop();
    TtsService.instance.stop();
    setState(() => _subScreen = null);
    widget.onSubScreenActiveChanged?.(false);
  }

  @override
  void dispose() {
    AudioPlayerService.instance.stop();
    TtsService.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_subScreen == 'reading') {
      return ReadingBooksScreen(
        theme: widget.theme,
        onBack: _closeSub,
        onOpenModuleForChapter: (sub, ch) => _openSub(sub, chapter: ch),
      );
    }
    if (_subScreen == 'conversation') {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _closeSub();
        },
        child: ConversationScreen(
          theme: widget.theme,
          settings: widget.settings,
          initialChapter: _initialChapter,
          onBack: _closeSub,
        ),
      );
    }
    if (_subScreen == 'vocabulary') {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _closeSub();
        },
        child: EpsVocabScreen(
          theme: widget.theme,
          settings: widget.settings,
          initialChapter: _initialChapter,
          onBack: _closeSub,
        ),
      );
    }
    if (_subScreen == 'grammar') {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _closeSub();
        },
        child: GrammarScreen(
          theme: widget.theme,
          settings: widget.settings,
          initialChapter: _initialChapter,
          onBack: _closeSub,
        ),
      );
    }

    final showSubtitles = widget.settings.isSubtitlesEnabled;
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final mutedColor = widget.theme.isDark ? Colors.white60 : const Color(0xFF64748B);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          widget.onExitToHome();
        }
      },
      child: Scaffold(
        backgroundColor: widget.theme.appBgColor,
        body: Column(
          children: [
            ThemedHeader(
              title: 'EPS Library',
              theme: widget.theme,
              onBack: widget.onExitToHome,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 110),
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 2,
                          child: _LibraryWideCard(
                            title: 'Reading Books',
                            subtitle: showSubtitles ? '읽기 교재 (Books 1 & 2)' : null,
                            localAsset: 'assets/images/book_1.webp',
                            remoteUrl: '$_baseIconsUrl/1.png',
                            fallbackIcon: Icons.menu_book_rounded,
                            fallbackColor: const Color(0xFF4F46E5),
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedColor: mutedColor,
                            onTap: () => _openSub('reading'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 1,
                          child: _LibrarySquareCard(
                            title: 'Conversation',
                            subtitle: showSubtitles ? '한국어 회화' : null,
                            remoteUrl: '$_baseIconsUrl/2.png',
                            fallbackIcon: Icons.forum_rounded,
                            fallbackColor: const Color(0xFF2563EB),
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedColor: mutedColor,
                            onTap: () => _openSub('conversation'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 1,
                          child: _LibrarySquareCard(
                            title: 'Vocabulary',
                            subtitle: showSubtitles ? '단어 학습' : null,
                            remoteUrl: '$_baseIconsUrl/3.png',
                            fallbackIcon: Icons.style_rounded,
                            fallbackColor: const Color(0xFF059669),
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedColor: mutedColor,
                            onTap: () => _openSub('vocabulary'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: _LibraryWideCard(
                            title: 'Grammar',
                            subtitle: showSubtitles ? '한국어 문법 (Ch 1–60)' : null,
                            remoteUrl: '$_baseIconsUrl/4.png',
                            fallbackIcon: Icons.auto_stories_rounded,
                            fallbackColor: const Color(0xFFD97706),
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedColor: mutedColor,
                            onTap: () => _openSub('grammar'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LibraryWideCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? localAsset;
  final String? remoteUrl;
  final IconData fallbackIcon;
  final Color fallbackColor;
  final Color cardBg;
  final Color textColor;
  final Color mutedColor;
  final VoidCallback onTap;

  const _LibraryWideCard({
    required this.title,
    this.subtitle,
    this.localAsset,
    this.remoteUrl,
    required this.fallbackIcon,
    required this.fallbackColor,
    required this.cardBg,
    required this.textColor,
    required this.mutedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              AppIconImage(
                localAsset: localAsset,
                remoteUrl: remoteUrl,
                fallbackIcon: fallbackIcon,
                fallbackColor: fallbackColor,
                size: 74,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibrarySquareCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? remoteUrl;
  final IconData fallbackIcon;
  final Color fallbackColor;
  final Color cardBg;
  final Color textColor;
  final Color mutedColor;
  final VoidCallback onTap;

  const _LibrarySquareCard({
    required this.title,
    this.subtitle,
    this.remoteUrl,
    required this.fallbackIcon,
    required this.fallbackColor,
    required this.cardBg,
    required this.textColor,
    required this.mutedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIconImage(
                remoteUrl: remoteUrl,
                fallbackIcon: fallbackIcon,
                fallbackColor: fallbackColor,
                size: 68,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: textColor,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
