import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/store/progress_store.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/config/iap_config.dart';
import '../../core/services/ad_service.dart';
import '../../core/services/pro_service.dart';

/// Where the paywall was opened from. Only picks the headline.
enum PaywallSource { firstOpen, result, limit, locked, settings, welcome }

/// Pro paywall: weekly / monthly / yearly subscriptions plus a one-time
/// one-time support purchase. Prices always come from the store offering;
/// when the store is unreachable (or keys are absent) the plans are hidden
/// instead of showing invented prices.
class PaywallPage extends StatefulWidget {
  const PaywallPage({
    super.key,
    this.source = PaywallSource.settings,
    this.previewPlans,
    this.previewAdRemoval,
  });

  final PaywallSource source;

  /// Test/review hooks: render these offerings instead of loading from
  /// RevenueCat. Null in production.
  final Offering? previewPlans;
  final Offering? previewAdRemoval;

  /// Opens the paywall. Resolves to true when the user ends up with Pro.
  static Future<bool> show(
    BuildContext context, {
    PaywallSource source = PaywallSource.settings,
  }) async {
    await openOn(Navigator.of(context, rootNavigator: true), source: source);
    return ProService.isPro;
  }

  /// Same as [show], for a caller that no longer has the context it started
  /// with: onboarding leaves the screen before the paywall opens.
  static Future<void> openOn(
    NavigatorState navigator, {
    PaywallSource source = PaywallSource.settings,
  }) {
    return navigator.push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PaywallPage(source: source),
      ),
    );
  }

  /// Shows the paywall once per [flag] at a good moment (first open, first
  /// result). Skips Pro users, and waits until the store plans can load so
  /// nobody sees an empty paywall.
  /// Flags with a presentation already in flight, so two triggers racing
  /// (shell timer + onboarding, rebuild, re-entry) cannot stack two
  /// purchase popups.
  static final Set<String> _showOnceInFlight = {};

  static Future<void> showOnce(
    BuildContext context,
    String flag,
    PaywallSource source, {
    Duration delay = Duration.zero,
  }) async {
    if (ProService.isPro || AdService.isTestEnv) return;
    if (!_showOnceInFlight.add(flag)) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(flag) ?? false) return;
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      if (!context.mounted || ProService.isPro) return;
      final plans = await ProService.offering(IAPConfig.offeringDefault);
      if (!context.mounted || plans == null) return;
      await prefs.setBool(flag, true);
      if (!context.mounted) return;
      await PaywallPage.show(context, source: source);
    } finally {
      _showOnceInFlight.remove(flag);
    }
  }

  @override
  State<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<PaywallPage> {
  /// The table, in the language the student picked.
  S get tx => AppScope.sOf(context);

  Offering? _plans;
  Offering? _adRemoval;
  Offering? _welcome;
  bool _loading = true;
  bool _busy = false;
  Package? _selected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final plans =
        widget.previewPlans ??
        await ProService.offering(IAPConfig.offeringDefault);
    final ads =
        widget.previewAdRemoval ??
        await ProService.offering(IAPConfig.offeringAdRemoval);
    final welcome = await ProService.offering(IAPConfig.offeringWelcome);
    if (!mounted) return;
    final shown = widget.source == PaywallSource.welcome ? welcome : plans;
    setState(() {
      _plans = plans;
      _adRemoval = ads;
      _welcome = welcome;
      _selected = shown?.annual ?? shown?.monthly ?? shown?.weekly;
      _loading = false;
    });
  }

  /// Full price of the matching regular plan, only when the welcome price
  /// is really lower. Both numbers come from the store.
  String? _compareAt(Package p) {
    if (widget.source != PaywallSource.welcome) return null;
    final orig = switch (p.packageType) {
      PackageType.weekly => _plans?.weekly,
      PackageType.monthly => _plans?.monthly,
      PackageType.annual => _plans?.annual,
      PackageType.lifetime => _plans?.lifetime,
      _ => null,
    };
    if (orig != null && orig.storeProduct.price > p.storeProduct.price) {
      return orig.storeProduct.priceString;
    }
    return null;
  }

  /// Closing a paywall the user opened on purpose (settings, locked
  /// content, a limit) may open the one-time welcome offer once, only when
  /// the store actually has a welcome offering with packages. Closing an
  /// automatic popup (first open after onboarding, first result) never
  /// chains a second purchase popup behind it.
  Future<void> _close() async {
    try {
      final automatic =
          widget.source == PaywallSource.firstOpen ||
          widget.source == PaywallSource.result ||
          widget.source == PaywallSource.welcome;
      if (!automatic && !ProService.isPro) {
        final prefs = await SharedPreferences.getInstance();
        final already = prefs.getBool('pw_welcome_shown') ?? false;
        if (!already) {
          final welcome = await ProService.offering(IAPConfig.offeringWelcome);
          if (!mounted) return;
          if (welcome != null && welcome.availablePackages.isNotEmpty) {
            await prefs.setBool('pw_welcome_shown', true);
            if (!mounted) return;
            Navigator.of(
              context,
              rootNavigator: true,
            ).pushReplacement<void, void>(
              MaterialPageRoute(
                fullscreenDialog: true,
                builder: (_) =>
                    const PaywallPage(source: PaywallSource.welcome),
              ),
            );
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('paywall close: $e');
    }
    // The close button must always work, whatever the offer logic did.
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _buy(Package? p) async {
    if (p == null || _busy) return;
    setState(() => _busy = true);
    final ok = await ProService.purchase(p);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop();
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    final ok = await ProService.restore();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? AppScope.sOf(context).t('geri_yuklendi')
              : AppScope.sOf(context).t('geri_yuklenecek_yok'),
        ),
      ),
    );
    if (ok) Navigator.of(context).pop();
  }

  String _periodNote(Package p) {
    switch (p.packageType) {
      case PackageType.weekly:
        return AppScope.sOf(context).t('haftada_bir_yenilenir');
      case PackageType.monthly:
        return AppScope.sOf(context).t('ayda_bir_yenilenir');
      case PackageType.annual:
        return AppScope.sOf(context).t('yilda_bir_yenilenir');
      case PackageType.lifetime:
        return AppScope.sOf(context).t('tek_seferlik_odeme');
      default:
        return '';
    }
  }

  String _title(Package p) {
    switch (p.packageType) {
      case PackageType.weekly:
        return AppScope.sOf(context).t('haftalik');
      case PackageType.monthly:
        return AppScope.sOf(context).t('aylik');
      case PackageType.annual:
        return AppScope.sOf(context).t('yillik');
      case PackageType.lifetime:
        return AppScope.sOf(context).t('omur_boyu');
      default:
        return p.storeProduct.title;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = AppScope.sOf(context);
    final scheme = Theme.of(context).colorScheme;
    final src = widget.source == PaywallSource.welcome ? _welcome : _plans;
    final plans = [
      if (src?.weekly != null) src!.weekly!,
      if (src?.monthly != null) src!.monthly!,
      if (src?.annual != null) src!.annual!,
      if (src?.lifetime != null) src!.lifetime!,
    ];
    final adPack =
        _adRemoval?.lifetime ??
        (_adRemoval?.availablePackages.isNotEmpty == true
            ? _adRemoval!.availablePackages.first
            : null);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: _close,
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              if (widget.source == PaywallSource.welcome)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Chip(
                    avatar: const Icon(Icons.local_offer_rounded, size: 18),
                    label: Text(tx.t('tek_seferlik_hos_geldin_teklifi')),
                  ),
                ),
              _Hero(source: widget.source),
              const SizedBox(height: 16),
              const _CompareCard(),
              const SizedBox(height: 16),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (plans.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(tx.t('planlar_su_an_yuklenemedi_internet_bagla')),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: () {
                            setState(() => _loading = true);
                            _load();
                          },
                          child: Text(tx.t('tekrar_dene')),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                for (final p in plans)
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: _selected == p
                            ? scheme.primary
                            : scheme.outlineVariant,
                        width: _selected == p ? 2 : 1,
                      ),
                    ),
                    child: ListTile(
                      onTap: () => setState(() => _selected = p),
                      leading: Icon(
                        _selected == p
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: scheme.primary,
                      ),
                      title: Text(
                        _title(p),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(_periodNote(p)),
                      trailing: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (_compareAt(p) != null)
                            Text(
                              _compareAt(p)!,
                              style: TextStyle(
                                fontSize: 12,
                                decoration: TextDecoration.lineThrough,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          Text(
                            p.storeProduct.priceString,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _busy || _selected == null
                      ? null
                      : () => _buy(_selected),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: _busy
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tx.t('devam_et')),
                ),
              ],
              if (adPack != null) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _busy ? null : () => _buy(adPack),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(
                    tx.f('reklam_paketi', {
                      'p': adPack.storeProduct.priceString,
                    }),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextButton(
                onPressed: _close,
                child: Text(tx.t('simdi_degil_ucretsiz_devam_et')),
              ),
              TextButton(
                onPressed: _busy ? null : _restore,
                child: Text(tx.t('satin_alimlari_geri_yukle')),
              ),
              const SizedBox(height: 8),
              Text(
                tx.t(
                  Theme.of(context).platform == TargetPlatform.iOS
                      ? 'abonelik_kosullari_ios'
                      : 'abonelik_kosullari_android',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => launchUrl(
                      Uri.parse(AppConfig.termsOfUseUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Text(tx.t('kullanim_kosullari')),
                  ),
                  TextButton(
                    onPressed: () => launchUrl(
                      Uri.parse(AppConfig.privacyPolicyUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Text(tx.t('gizlilik_politikasi')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.source});
  final PaywallSource source;

  (String, String) _copyFor(S tx) {
    switch (source) {
      case PaywallSource.limit:
        return (tx.t('bugunku_ucretsiz_deneme'), tx.t('pro_ile_deneme'));
      case PaywallSource.result:
        return (
          tx.t('sonraki_denemeye_hazir'),
          tx.t('pro_ile_sinirsiz_deneme'),
        );
      case PaywallSource.locked:
        return (tx.t('yanlislarini_temizle'), tx.t('yanlislari_tekrar_coz'));
      case PaywallSource.firstOpen:
        return (tx.t('kilidi_ac'), tx.t('ucretsiz_sinirlar'));
      case PaywallSource.settings:
        return (tx.t('pro_baslik'), tx.t('pro_ayarlar_alt'));
      case PaywallSource.welcome:
        return (tx.t('sana_ozel_fiyat'), tx.t('hos_geldin_indirimi'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = AppScope.sOf(context);
    final (title, sub) = _copyFor(tx);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFC62828), Color(0xFF7F0000)],
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              size: 36,
              color: Color(0xFFFFC857),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            sub,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

/// Free vs Pro, so the user sees exactly what the paid plan changes.
class _CompareCard extends StatelessWidget {
  const _CompareCard();

  static List<(IconData, String, String, String)> _rowsOf(S tx) =>
      <(IconData, String, String, String)>[
        (
          Icons.quiz_rounded,
          tx.t('sorular_ve_aciklamalar'),
          tx.t('konu_basina_yuzde'),
          tx.t('tumu_sinirsiz'),
        ),
        (
          Icons.timer_rounded,
          tx.t('deneme_sinavi'),
          tx.t('gunde_bir'),
          tx.t('sinirsiz'),
        ),
        (
          Icons.replay_rounded,
          tx.t('yanlislarimdan_tekrar'),
          tx.t('kilitli'),
          tx.t('acik'),
        ),
        (
          Icons.block_rounded,
          tx.t('reklamlar'),
          tx.t('var'),
          tx.t('tum_reklamlar_kalkar'),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final tx = AppScope.sOf(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final r in _rowsOf(tx))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 22,
                  color: scheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${r.$2}: ${r.$4}',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
