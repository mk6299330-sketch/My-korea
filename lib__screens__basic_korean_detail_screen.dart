import 'package:flutter/material.dart';
import '../core/app_routes.dart';
import '../core/app_themes.dart';
import '../models/basic_korean_models.dart';
import '../services/data_repository.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';
import '../widgets/themed_header.dart';

const List<Color> _kLetterColors = [
  Color(0xFF2563EB),
  Color(0xFFEA580C),
  Color(0xFFE11D48),
];

class BasicKoreanDetailScreen extends StatefulWidget {
  final AppScreen screen;
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onBack;

  const BasicKoreanDetailScreen({
    super.key,
    required this.screen,
    required this.theme,
    required this.settings,
    required this.onBack,
  });

  @override
  State<BasicKoreanDetailScreen> createState() => _BasicKoreanDetailScreenState();
}

class _BasicKoreanDetailScreenState extends State<BasicKoreanDetailScreen> {
  late Future<BasicKoreanDataset> _datasetFuture;
  String _introLang = 'en';

  @override
  void initState() {
    super.initState();
    _introLang = widget.settings.language;
    _datasetFuture = DataRepository.instance.loadBasicKorean();
  }

  String get _title {
    switch (widget.screen) {
      case AppScreen.basicHangul:
        return 'Hangeul Introduction';
      case AppScreen.basicConsonant:
        return 'Consonant';
      case AppScreen.basicVowel:
        return 'Vowel';
      case AppScreen.basicDoubleConsonant:
        return 'Double Consonant';
      case AppScreen.basicCompoundVowel:
        return 'Compound Vowels';
      case AppScreen.basicSyllableBatchim:
        return 'Syllable & Batchim';
      default:
        return 'Hangul';
    }
  }

  List<KoreanLetterItem> _itemsForScreen(BasicKoreanDataset data) {
    switch (widget.screen) {
      case AppScreen.basicConsonant:
        return data.consonants;
      case AppScreen.basicVowel:
        return data.vowels;
      case AppScreen.basicDoubleConsonant:
        return data.doubleConsonants;
      case AppScreen.basicCompoundVowel:
        return data.compoundVowels;
      case AppScreen.basicSyllableBatchim:
        return data.batchim;
      default:
        return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final bodyBg = widget.theme.isDark ? kDarkAppBg : kLightAppBg;

    return Container(
      color: bodyBg,
      child: Column(
        children: [
          ThemedHeader(
            title: _title,
            theme: widget.theme,
            onBack: widget.onBack,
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
                child: widget.screen == AppScreen.basicHangul
                    ? _buildHangeulIntro()
                    : FutureBuilder<BasicKoreanDataset>(
                        future: _datasetFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (snapshot.hasError || !snapshot.hasData) {
                            return const Center(
                              child: Text('Unable to load Hangul data.'),
                            );
                          }
                          final items = _itemsForScreen(snapshot.data!);
                          return ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(14, 18, 14, 90),
                            itemCount: items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              final accent = _kLetterColors[index % _kLetterColors.length];
                              return _LetterCard(
                                item: item,
                                accent: accent,
                                isDark: widget.theme.isDark,
                                onSpeakLetter: () => TtsService.instance.speak(
                                  item.letter,
                                  speechSpeed: widget.settings.speechSpeed,
                                  pitch: widget.settings.voicePitch,
                                ),
                                onSpeakWord: () => TtsService.instance.speak(
                                  item.exampleWord,
                                  speechSpeed: widget.settings.speechSpeed,
                                  pitch: widget.settings.voicePitch,
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHangeulIntro() {
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final subColor = widget.theme.isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);

    const sectionsByLang = {
      'en': [
        ('1. What is Hangeul?',
            'Hangeul (한글) is the writing system used to write the Korean language. Consonants and vowels combine into clear syllable blocks.'),
        ('2. Who Created Hangeul?',
            'Hangeul was created under King Sejong the Great during the Joseon Dynasty so ordinary people could learn to read easily.'),
        ('3. When Was Hangeul Created?',
            'Completed in 1443 and officially published in 1446 in Hunminjeongeum (훈민정음).'),
        ('4. Basic Structure',
            'Each syllable block contains an initial consonant, a vowel, and optionally a final consonant called Batchim (받침).'),
      ],
      'ur': [
        ('1. ہنگل کیا ہے؟',
            'ہنگل (한글) کوریائی زبان لکھنے کا باقاعدہ رسم الخط ہے جس میں حروفِ صحیح اور حروفِ علت مل کر حرفی بلاکس بناتے ہیں۔'),
        ('2. ہنگل کس نے بنایا؟',
            'ہنگل جوسن خاندان کے بادشاہ کنگ سیجونگ دی گریٹ کی رہنمائی میں بنایا گیا تاکہ عام لوگ آسانی سے پڑھ لکھ سکیں۔'),
        ('3. ہنگل کب بنایا گیا؟',
            'ہنگل 1443 میں مکمل ہوا اور 1446 میں ہنمن جونگوم (훈민정음) کے ذریعے باضابطہ طور پر پیش کیا گیا۔'),
        ('4. بنیادی ڈھانچہ',
            'ہر حرفی بلاک میں ابتدائی حرفِ صحیح، حرفِ علت اور ضرورت کے مطابق آخری حرف (پاتچم 받침) ہوتا ہے۔'),
      ],
      'hi': [
        ('1. हांगुल क्या है?',
            'हांगुल (한글) कोरियाई भाषा की लेखन प्रणाली है जिसमें व्यंजन और स्वर मिलकर शब्दांश ब्लॉक बनाते हैं।'),
        ('2. हांगुल किसने बनाया?',
            'हांगुल राजा सेजोंग महान के मार्गदर्शन में बनाया गया था ताकि आम लोग आसानी से पढ़-लिख सकें।'),
        ('3. हांगुल कब बनाया गया?',
            'यह 1443 में पूरा हुआ और 1446 में हुनमिनजॉंगउम (훈민정음) में प्रकाशित हुआ।'),
        ('4. मूल संरचना',
            'प्रत्येक ब्लॉक में प्रारंभिक व्यंजन, स्वर और वैकल्पिक रूप से अंतिम व्यंजन बातचिम (받침) होता है।'),
      ],
      'ko': [
        ('1. 한글이란?',
            '한글은 한국어를 표기하기 위해 만든 문자 체계입니다. 자음과 모음이 모여 하나의 음절을 이룹니다.'),
        ('2. 누가 만들었나요?',
            '조선 시대의 세종대왕이 백성들이 쉽게 글을 배울 수 있도록 창제하셨습니다.'),
        ('3. 언제 만들어졌나요?',
            '1443년에 완성되어 1446년 훈민정음(訓民正音)으로 반포되었습니다.'),
        ('4. 기본 구조',
            '한글 음절은 초성(자음), 중성(모음), 그리고 선택적으로 종성(받침)으로 구성됩니다.'),
      ],
    };

    final activeSections = sectionsByLang[_introLang] ?? sectionsByLang['en']!;
    final isRtl = _introLang == 'ur';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 90),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            children: const [
              ('en', 'English'),
              ('ur', 'اردو'),
              ('hi', 'हिन्दी'),
              ('ko', '한국어'),
            ].map((entry) {
              final selected = _introLang == entry.$1;
              return ChoiceChip(
                label: Text(entry.$2),
                selected: selected,
                onSelected: (_) => setState(() => _introLang = entry.$1),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          for (final sec in activeSections) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: widget.theme.isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Directionality(
                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sec.$1,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      sec.$2,
                      style: TextStyle(
                        color: subColor,
                        fontSize: 14.5,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _LetterCard extends StatelessWidget {
  final KoreanLetterItem item;
  final Color accent;
  final bool isDark;
  final VoidCallback onSpeakLetter;
  final VoidCallback onSpeakWord;

  const _LetterCard({
    required this.item,
    required this.accent,
    required this.isDark,
    required this.onSpeakLetter,
    required this.onSpeakWord,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? kDarkCardBg : Colors.white;
    final titleColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onSpeakLetter,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  item.letter,
                  style: TextStyle(
                    color: accent,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.soundDescription,
                  style: TextStyle(
                    color: subColor,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: onSpeakWord,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.1)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${item.iconEmoji} ${item.exampleWord} (${item.exampleRoman}) — ${item.exampleMeaning}',
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.volume_up_rounded, size: 15, color: accent),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
