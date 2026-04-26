import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../widgets/primary_button.dart';

class _Slide {
  const _Slide({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;
}

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<_Slide> _slidesFor(BlockingMode mode) => [
        const _Slide(
          icon: Icons.auto_awesome_mosaic_rounded,
          title: 'Pause the scroll.',
          body:
              'Pick the apps you want to gate. MindGate steps in right before you open them.',
        ),
        const _Slide(
          icon: Icons.psychology_rounded,
          title: 'Solve a quick teaser.',
          body:
              'A 5–10 second puzzle breaks the autopilot and reminds your brain who\'s in charge.',
        ),
        const _Slide(
          icon: Icons.emoji_events_rounded,
          title: 'Build the streak.',
          body:
              'Earn XP, level up, and watch the minutes you reclaim add up every week.',
        ),
        _Slide(
          icon: _iconForMode(mode),
          title: _titleForMode(mode),
          body: _bodyForMode(mode),
        ),
      ];

  Future<void> _finish() async {
    final settings = ref.read(settingsLocalProvider);
    await settings.setOnboardingDone(true);
    if (!mounted) return;
    context.go(AppRoutes.permissions);
  }

  void _next(int total) {
    HapticFeedback.selectionClick();
    if (_page == total - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final capsAsync = ref.watch(platformCapabilitiesProvider);
    final caps = capsAsync.valueOrNull ??
        PlatformCapabilities.simulatedFallback();
    final slides = _slidesFor(caps.mode);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _finish,
                  child: const Text('Skip'),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, i) => _SlideView(slide: slides[i]),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(slides.length, (i) {
                  final selected = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: selected ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary
                          : AppColors.textTertiary.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: PrimaryButton(
                  label:
                      _page == slides.length - 1 ? 'Let\'s go' : 'Next',
                  leadingIcon: Icons.arrow_forward_rounded,
                  onPressed: () => _next(slides.length),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _iconForMode(BlockingMode mode) => switch (mode) {
        BlockingMode.accessibility => Icons.shield_rounded,
        BlockingMode.screenTime => Icons.phone_iphone_rounded,
        BlockingMode.simulated => Icons.science_outlined,
      };

  static String _titleForMode(BlockingMode mode) => switch (mode) {
        BlockingMode.accessibility => 'Armed and private.',
        BlockingMode.screenTime => 'Works with Screen Time.',
        BlockingMode.simulated => 'Practice mode ready.',
      };

  static String _bodyForMode(BlockingMode mode) => switch (mode) {
        BlockingMode.accessibility =>
          'We use four Android permissions to catch gated apps the moment they open. Nothing leaves your device.',
        BlockingMode.screenTime =>
          'MindGate will ask iOS Screen Time for permission to pause your chosen apps — exactly like Apple\'s own limits.',
        BlockingMode.simulated =>
          'Your platform can\'t pause other apps, but the teaser loop, streaks, and XP still work so you can build the habit.',
      };
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});
  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(36),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.22),
                  blurRadius: 40,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(slide.icon, size: 64, color: AppColors.textInverse),
          ).animate(key: ValueKey(slide.title)).scale(
                duration: 400.ms,
                curve: Curves.easeOutBack,
                begin: const Offset(0.7, 0.7),
              ),
          const SizedBox(height: 48),
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.15,
              letterSpacing: -0.4,
            ),
          ).animate(key: ValueKey('t-${slide.title}')).fadeIn(duration: 300.ms),
          const SizedBox(height: 16),
          Text(
            slide.body,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ).animate(key: ValueKey('b-${slide.title}')).fadeIn(
                duration: 300.ms,
                delay: 80.ms,
              ),
        ],
      ),
    );
  }
}
