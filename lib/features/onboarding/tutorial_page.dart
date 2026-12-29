import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import 'onboarding_page.dart';

const String kTutorialDoneKey = 'tutorial_done';

final tutorialDoneProvider = StateProvider<bool>((ref) => false);

class _TutorialSlide {
  const _TutorialSlide({
    required this.icon,
    required this.color,
    required this.titleKey,
    required this.bodyKey,
  });

  final IconData icon;
  final Color color;
  final String titleKey;
  final String bodyKey;
}

const List<_TutorialSlide> _kSlides = [
  _TutorialSlide(
    icon: Icons.lock_outline_rounded,
    color: Color(0xFF2563EB),
    titleKey: 'tut_1_title',
    bodyKey: 'tut_1_body',
  ),
  _TutorialSlide(
    icon: Icons.pie_chart_outline_rounded,
    color: Color(0xFF14B8A6),
    titleKey: 'tut_2_title',
    bodyKey: 'tut_2_body',
  ),
  _TutorialSlide(
    icon: Icons.cloud_done_outlined,
    color: Color(0xFFF59E0B),
    titleKey: 'tut_3_title',
    bodyKey: 'tut_3_body',
  ),
];

class TutorialPage extends ConsumerStatefulWidget {
  const TutorialPage({super.key});

  @override
  ConsumerState<TutorialPage> createState() => _TutorialPageState();
}

class _TutorialPageState extends ConsumerState<TutorialPage> {
  final PageController _controller = PageController();
  int _index = 0;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finishTutorial() async {
    if (_saving) return;
    setState(() => _saving = true);

    final sp = await SharedPreferences.getInstance();
    await sp.setBool(kTutorialDoneKey, true);
    ref.read(tutorialDoneProvider.notifier).state = true;

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const OnboardingPage()),
    );
  }

  void _next() {
    if (_index < _kSlides.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishTutorial();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _kSlides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _finishTutorial,
                    child: Text(
                      tr(ref, 'skip'),
                      style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _kSlides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final slide = _kSlides[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            color: slide.color.withValues(alpha: .18),
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(color: slide.color.withValues(alpha: .45)),
                          ),
                          child: Icon(slide.icon, color: Colors.white, size: 52),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          tr(ref, slide.titleKey),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          tr(ref, slide.bodyKey),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 15,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _kSlides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _index == i ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _index == i ? Colors.white : Colors.white24,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.navy,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _next,
                  child: Text(
                    tr(ref, isLast ? 'continue' : 'next'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}