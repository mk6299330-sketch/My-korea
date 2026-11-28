import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/practice_models.dart';
import '../services/practice_progress_service.dart';
import '../services/settings_service.dart';
import '../widgets/app_icon_image.dart';
import '../widgets/themed_header.dart';
import 'flashcards_screen.dart';
import 'vocab/listen_choose_activity.dart';
import 'vocab/memory_match_activity.dart';
import 'vocab/mistakes_book_screen.dart';
import 'vocab/picture_match_activity.dart';
import 'vocab/picture_quiz_activity.dart';
import 'vocab/type_the_word_activity.dart';
import 'vocab/word_match_activity.dart';
import 'vocab/word_puzzle_activity.dart';
import 'vocab/word_quiz_activity.dart';

class _PracticeTileSpec {
  final VocabActivityId id;
  final String title;
  final String koreanSubtitle;
  final String iconUrl;
  final IconData fallbackIcon;
  final Color accentColor;
  final int colSpan;

  const _PracticeTileSpec({
    required this.id,
    required this.title,
    required this.koreanSubtitle,
    required this.iconUrl,
    required this.fallbackIcon,
    required this.accentColor,
    required this.colSpan,
  });
}

const String _kPracticeIconBase =
    "https://rvyclvcttmywjconzxeh.supabase.co/storage/v1/object/public/mk6299330@gmail.com's%20Org/Icons/Practice/";

const List<_PracticeTileSpec> _kPracticeMenuItems = [
  _PracticeTileSpec(
    id: VocabActivityId.mistakesBook,
    title: 'Mistakes Book',
    koreanSubtitle: '오답 노트',
    iconUrl: '${_kPracticeIconBase}10.png',
    fallbackIcon: Icons.book_rounded,
    accentColor: Color(0xFFE11D48),
    colSpan: 2,
  ),
  _PracticeTileSpec(
    id: VocabActivityId.flashCards,
    title: 'Flash Cards',
    koreanSubtitle: '플래시 카드',
    iconUrl: '${_kPracticeIconBase}1.png',
    fallbackIcon: Icons.style_rounded,
    accentColor: Color(0xFF16A34A),
    colSpan: 1,
  ),
  _PracticeTileSpec(
    id: VocabActivityId.pictureMatch,
    title: 'Picture Match',
    koreanSubtitle: '그림 맞추기',
    iconUrl: '${_kPracticeIconBase}2.png',
    fallbackIcon: Icons.collections_rounded,
    accentColor: Color(0xFFD97706),
    colSpan: 1,
  ),
  _PracticeTileSpec(
    id: VocabActivityId.pictureQuiz,
    title: 'Picture Quiz',
    koreanSubtitle: '그림 퀴즈',
    iconUrl: '${_kPracticeIconBase}3.png',
    fallbackIcon: Icons.image_search_rounded,
    accentColor: Color(0xFFDC2626),
    colSpan: 1,
  ),
  _PracticeTileSpec(
    id: VocabActivityId.listenChoose,
    title: 'Listen & Choose',
    koreanSubtitle: '듣고 고르기',
    iconUrl: '${_kPracticeIconBase}4.png',
    fallbackIcon: Icons.headphones_rounded,
    accentColor: Color(0xFF4F46E5),
    colSpan: 1,
  ),
  _PracticeTileSpec(
    id: VocabActivityId.memoryMatch,
    title: 'Memory Match',
    koreanSubtitle: '기억력 맞추기',
    iconUrl: '${_kPracticeIconBase}5.png',
    fallbackIcon: Icons.grid_view_rounded,
    accentColor: Color(0xFF0D9488),
    colSpan: 1,
  ),
  _PracticeTileSpec(
    id: VocabActivityId.wordMatch,
    title: 'Word Match',
    koreanSubtitle: '단어 연결하기',
    iconUrl: '${_kPracticeIconBase}6.png',
    fallbackIcon: Icons.join_inner_rounded,
    accentColor: Color(0xFF2563EB),
    colSpan: 1,
  ),
  _PracticeTileSpec(
    id: VocabActivityId.wordQuiz,
    title: 'Word Quiz',
    koreanSubtitle: '단어 퀴즈',
    iconUrl: '${_kPracticeIconBase}7.png',
    fallbackIcon: Icons.quiz_rounded,
    accentColor: Color(0xFF7C3AED),
    colSpan: 1,
  ),
  _PracticeTileSpec(
    id: VocabActivityId.wordPuzzle,
    title: 'Word Puzzle',
    koreanSubtitle: '단어 퍼즐',
    iconUrl: '${_kPracticeIconBase}8.png',
    fallbackIcon: Icons.extension_rounded,
    accentColor: Color(0xFF0891B2),
    colSpan: 1,
  ),
  _PracticeTileSpec(
    id: VocabActivityId.typeWord,
    title: 'Type the Word',
    koreanSubtitle: '단어 입력하기',
    iconUrl: '${_kPracticeIconBase}9.png',
    fallbackIcon: Icons.keyboard_alt_rounded,
    accentColor: Color(0xFFDB2777),
    colSpan: 2,
  ),
];

class VocabularyPracticeScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onExitToHome;

  const VocabularyPracticeScreen({
    super.key,
    required this.theme,
    required this.settings,
    required this.onExitToHome,
  });

  @override
  State<VocabularyPracticeScreen> createState() => _VocabularyPracticeScreenState();
}

class _VocabularyPracticeScreenState extends State<VocabularyPracticeScreen> {
  final PracticeProgressService _progress = PracticeProgressService.instance;
  VocabActivityId _active = VocabActivityId.menu;

  @override
  void initState() {
    super.initState();
    _progress.addListener(_onProgressChanged);
    _progress.init();
  }

  @override
  void dispose() {
    _progress.removeListener(_onProgressChanged);
    super.dispose();
  }

  void _onProgressChanged() {
    if (mounted) setState(() {});
  }

  void _backToMenu() {
    setState(() => _active = VocabActivityId.menu);
  }

  @override
  Widget build(BuildContext context) {
    if (_active != VocabActivityId.menu) {
      switch (_active) {
        case VocabActivityId.flashCards:
          return FlashcardsScreen(
            theme: widget.theme,
            settings: widget.settings,
            onBack: _backToMenu,
            onGoHome: widget.onExitToHome,
          );
        case VocabActivityId.pictureMatch:
          return PictureMatchActivity(
            theme: widget.theme,
            settings: widget.settings,
            onBack: _backToMenu,
            onGoHome: widget.onExitToHome,
          );
        case VocabActivityId.pictureQuiz:
          return PictureQuizActivity(
            theme: widget.theme,
            settings: widget.settings,
            onBack: _backToMenu,
            onGoHome: widget.onExitToHome,
          );
        case VocabActivityId.listenChoose:
          return ListenChooseActivity(
            theme: widget.theme,
            settings: widget.settings,
            onBack: _backToMenu,
            onGoHome: widget.onExitToHome,
          );
        case VocabActivityId.memoryMatch:
          return MemoryMatchActivity(
            theme: widget.theme,
            settings: widget.settings,
            onBack: _backToMenu,
          );
        case VocabActivityId.wordMatch:
          return WordMatchActivity(
            theme: widget.theme,
            settings: widget.settings,
            onBack: _backToMenu,
          );
        case VocabActivityId.wordQuiz:
          return WordQuizActivity(
            theme: widget.theme,
            settings: widget.settings,
            onBack: _backToMenu,
            onGoHome: widget.onExitToHome,
          );
        case VocabActivityId.wordPuzzle:
          return WordPuzzleActivity(
            theme: widget.theme,
            settings: widget.settings,
            onBack: _backToMenu,
            onGoHome: widget.onExitToHome,
          );
        case VocabActivityId.typeWord:
          return TypeTheWordActivity(
            theme: widget.theme,
            settings: widget.settings,
            onBack: _backToMenu,
          );
        case VocabActivityId.mistakesBook:
          return MistakesBookScreen(
            theme: widget.theme,
            settings: widget.settings,
            onBack: _backToMenu,
          );
        case VocabActivityId.menu:
          break;
      }
    }

    final isDark = widget.theme.isDark;
    final bodyBg = isDark ? kDarkAppBg : kLightAppBg;
    final cardBg = isDark ? kDarkCardBg : Colors.white;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);
    final titleCol = isDark ? Colors.white : const Color(0xFF1E293B);
    final subCol = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final mistakesCount = _progress.totalMistakesCount;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onExitToHome();
      },
      child: Container(
        color: bodyBg,
        child: Column(
          children: [
            ThemedHeader(
              title: 'Practice',
              theme: widget.theme,
              onBack: widget.onExitToHome,
            ),
            Expanded(
              child: Transform.translate(
                offset: const Offset(0, -24),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: bodyBg,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 32),
                    children: [
                      // Row 1: Mistakes Book (span 2) + Flash Cards (span 1)
                      _buildRowPair(
                        left: _kPracticeMenuItems[0],
                        right: _kPracticeMenuItems[1],
                        cardBg: cardBg,
                        borderCol: borderCol,
                        titleCol: titleCol,
                        subCol: subCol,
                        mistakesCount: mistakesCount,
                      ),
                      const SizedBox(height: 10),
                      // Row 2: Picture Match, Picture Quiz, Listen & Choose
                      _buildRowTriple(
                        items: _kPracticeMenuItems.sublist(2, 5),
                        cardBg: cardBg,
                        borderCol: borderCol,
                        titleCol: titleCol,
                        subCol: subCol,
                      ),
                      const SizedBox(height: 10),
                      // Row 3: Memory Match, Word Match, Word Quiz
                      _buildRowTriple(
                        items: _kPracticeMenuItems.sublist(5, 8),
                        cardBg: cardBg,
                        borderCol: borderCol,
                        titleCol: titleCol,
                        subCol: subCol,
                      ),
                      const SizedBox(height: 10),
                      // Row 4: Word Puzzle (span 1) + Type the Word (span 2)
                      _buildRowPair(
                        left: _kPracticeMenuItems[8],
                        right: _kPracticeMenuItems[9],
                        cardBg: cardBg,
                        borderCol: borderCol,
                        titleCol: titleCol,
                        subCol: subCol,
                        mistakesCount: mistakesCount,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRowPair({
    required _PracticeTileSpec left,
    required _PracticeTileSpec right,
    required Color cardBg,
    required Color borderCol,
    required Color titleCol,
    required Color subCol,
    required int mistakesCount,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: left.colSpan,
            child: _PracticeGridTile(
              spec: left,
              cardBg: cardBg,
              borderCol: borderCol,
              titleCol: titleCol,
              subCol: subCol,
              showSubtitles: widget.settings.isSubtitlesEnabled,
              badgeCount: left.id == VocabActivityId.mistakesBook ? mistakesCount : 0,
              onTap: () => setState(() => _active = left.id),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: right.colSpan,
            child: _PracticeGridTile(
              spec: right,
              cardBg: cardBg,
              borderCol: borderCol,
              titleCol: titleCol,
              subCol: subCol,
              showSubtitles: widget.settings.isSubtitlesEnabled,
              badgeCount: right.id == VocabActivityId.mistakesBook ? mistakesCount : 0,
              onTap: () => setState(() => _active = right.id),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRowTriple({
    required List<_PracticeTileSpec> items,
    required Color cardBg,
    required Color borderCol,
    required Color titleCol,
    required Color subCol,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: _PracticeGridTile(
                spec: items[i],
                cardBg: cardBg,
                borderCol: borderCol,
                titleCol: titleCol,
                subCol: subCol,
                showSubtitles: widget.settings.isSubtitlesEnabled,
                onTap: () => setState(() => _active = items[i].id),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PracticeGridTile extends StatelessWidget {
  final _PracticeTileSpec spec;
  final Color cardBg;
  final Color borderCol;
  final Color titleCol;
  final Color subCol;
  final bool showSubtitles;
  final int badgeCount;
  final VoidCallback onTap;

  const _PracticeGridTile({
    required this.spec,
    required this.cardBg,
    required this.borderCol,
    required this.titleCol,
    required this.subCol,
    required this.showSubtitles,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSpanTwo = spec.colSpan == 2;
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderCol),
          ),
          padding: isSpanTwo
              ? const EdgeInsets.symmetric(horizontal: 14, vertical: 14)
              : const EdgeInsets.fromLTRB(10, 12, 10, 10),
          child: isSpanTwo
              ? Row(
                  children: [
                    AppIconImage(
                      remoteUrl: spec.iconUrl,
                      fallbackIcon: spec.fallbackIcon,
                      fallbackColor: spec.accentColor,
                      size: 80,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            spec.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: titleCol,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          if (showSubtitles) ...[
                            const SizedBox(height: 4),
                            Text(
                              spec.koreanSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: subCol,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (badgeCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE4E6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$badgeCount',
                          style: const TextStyle(
                            color: Color(0xFFBE123C),
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppIconImage(
                      remoteUrl: spec.iconUrl,
                      fallbackIcon: spec.fallbackIcon,
                      fallbackColor: spec.accentColor,
                      size: 64,
                    ),
                    const SizedBox(height: 8),
                    Column(
                      children: [
                        Text(
                          spec.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: titleCol,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                        if (showSubtitles) ...[
                          const SizedBox(height: 2),
                          Text(
                            spec.koreanSubtitle,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: subCol,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
