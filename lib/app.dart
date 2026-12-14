import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/strings.dart';
import 'core/models/question.dart';
import 'core/store/progress_store.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/banner_ad_widget.dart';
import 'features/deneme/deneme_page.dart';
import 'features/home/home_page.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/paywall/paywall_page.dart';
import 'features/settings/settings_page.dart';
import 'features/stats/stats_page.dart';
import 'features/topics/topics_page.dart';

class EhliyetApp extends StatelessWidget {
  const EhliyetApp({super.key, required this.store, required this.bank});

  final ProgressStore store;
  final QuestionBank bank;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      store: store,
      bank: bank,
      child: Builder(
        builder: (context) => MaterialApp(
          // The OS-level name, so the recents card follows the header instead of
          // one fixed Turkish constant in every locale.
          title: AppScope.sOf(context).t('ehliyet_sinavi_2027'),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(Brightness.light),
          darkTheme: AppTheme.build(Brightness.dark),
          themeMode: AppScope.of(context).themeMode,
          locale: Locale(AppScope.of(context).lang.name),
          supportedLocales: [for (final l in AppLang.values) Locale(l.name)],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const AppShell(),
        ),
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _tab = widget.initialTab;
  DateTime? _lastBack;

  @override
  void initState() {
    super.initState();
    // First open: show what Pro includes once, after the home screen is up.
    // Never during onboarding: this shell builds underneath the intro
    // pages, so an unguarded timer here opened the paywall in the middle
    // of the steps and onboarding then opened it again at the end (the
    // purchase popup twice). Onboarding itself shows it once, after the
    // last step; this path only covers users who finished onboarding
    // before that flag existed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!AppScope.of(context).onboarded) return;
      PaywallPage.showOnce(
        context,
        'pw_shown_first',
        PaywallSource.firstOpen,
        delay: const Duration(milliseconds: 1500),
      );
    });
  }

  void _goTo(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    if (!store.onboarded) {
      return OnboardingPage(onDone: store.completeOnboarding);
    }
    final tx = AppScope.sOf(context);
    final pages = [
      HomePage(onOpenTab: _goTo),
      const TopicsPage(),
      const DenemePage(),
      const StatsPage(),
      const SettingsPage(),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_tab != 0) {
          _goTo(0);
          return;
        }
        final now = DateTime.now();
        if (_lastBack != null &&
            now.difference(_lastBack!) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBack = now;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                AppScope.sOf(context).t('cikmak_icin_tekrar_geri_bas'),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
      },
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: IndexedStack(index: _tab, children: pages),
            ),
            const BannerAdWidget(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _goTo,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: tx.t('ana_sayfa_kisa'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: const Icon(Icons.menu_book_rounded),
              label: tx.t('konular'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.timer_outlined),
              selectedIcon: const Icon(Icons.timer_rounded),
              label: tx.t('deneme_kisa'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.insights_outlined),
              selectedIcon: const Icon(Icons.insights_rounded),
              label: tx.t('istatistik'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: tx.t('ayarlar'),
            ),
          ],
        ),
      ),
    );
  }
}
