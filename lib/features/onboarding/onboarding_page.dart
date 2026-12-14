import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/store/progress_store.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/iap_config.dart';
import '../../core/services/pro_service.dart';
import '../paywall/paywall_page.dart';
import '../../widgets/back_scope.dart';

/// One page of the first-launch intro.
class _IntroPage {
  const _IntroPage(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;
}

/// First launch: three short intro pages, then the Pro paywall as the last
/// step. If the paywall is closed, a one-time welcome offer follows when the
/// store has one (the paywall page handles that).
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onDone});

  /// Called when the intro and the paywall step are finished.
  final VoidCallback onDone;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _page = 0;
  bool _busy = false;

  static const _pageCount = 3;

  /// The three intro pages, in the language the student picked. Built on each
  /// build rather than held as a constant, because the text is no longer fixed.
  List<_IntroPage> _pagesFor(S tx) => [
    _IntroPage(
      Icons.event_note_rounded,
      tx.t('onb_plan_hazir'),
      tx.t('onb_plan_detay'),
    ),
    _IntroPage(
      Icons.menu_book_rounded,
      tx.t('onb_konu_konu'),
      tx.t('onb_konu_detay'),
    ),
    _IntroPage(
      Icons.directions_car_rounded,
      tx.t('onb_deneme'),
      tx.t('onb_deneme_detay'),
    ),
  ];

  Future<void> _next() async {
    if (_busy) return;
    if (_page < _pageCount - 1) {
      await _controller.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
      return;
    }
    setState(() => _busy = true);
    // Leave onboarding for good BEFORE anything else happens. onDone() swaps
    // this page for the app, so the paywall is opened on top of the app and
    // its result is never awaited. Awaiting the paywall route was the dead
    // end: closing it replaces that route with the welcome offer, which
    // orphans the future being awaited and leaves the last button stuck.
    final navigator = Navigator.of(context, rootNavigator: true);
    setState(() => _busy = false);
    widget.onDone();
    // The purchase popup shows at most once in this flow: here, after the
    // last step, and only if it was never shown before. The flag is
    // checked first and set before opening, so no second trigger (the
    // shell's first-open timer, a rebuild, a re-entry) can show it again.
    // A failure here must never hold the user on onboarding.
    try {
      if (ProService.isPro) return;
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('pw_shown_first') ?? false) return;
      // Only when the store plans can load, so nobody sees an empty
      // paywall. If they cannot load, the flag stays unset and the
      // shell's first-open path may still show it on a later launch.
      final plans = await ProService.offering(IAPConfig.offeringDefault);
      if (plans == null) return;
      await prefs.setBool('pw_shown_first', true);
      PaywallPage.openOn(navigator, source: PaywallSource.firstOpen);
    } catch (e) {
      debugPrint('onboarding paywall: $e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tx = AppScope.sOf(context);
    final pages = _pagesFor(tx);
    final last = _page == _pageCount - 1;
    return BackScope(
      message: tx.t('cikmak_icin_tekrar_geri_bas'),
      onBack: () {
        if (_page == 0) return false;
        _controller.previousPage(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
        return true;
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: pages.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) {
                    final p = pages[i];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(24, 32, 24, 8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 160,
                            height: 160,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFC62828), Color(0xFF7F0000)],
                              ),
                            ),
                            child: Icon(p.icon, size: 80, color: Colors.white),
                          ),
                          const SizedBox(height: 36),
                          Text(
                            p.title,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            p.body,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge,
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
                  for (var i = 0; i < pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page
                            ? scheme.primary
                            : scheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: FilledButton(
                  onPressed: _busy ? null : _next,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                  ),
                  child: Text(last ? tx.t('basla') : tx.t('ileri')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
