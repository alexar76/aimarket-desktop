import 'package:aicom_desktop_core/aicom_desktop_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:aicom_platform_init/aicom_platform_init.dart';

import 'package:aimarket_agent/aimarket_agent.dart';

import 'l10n/app_strings.dart';
import 'src/check_screen.dart';
import 'src/contract_check.dart';

const String _kDefaultHub = 'https://modelmarket.dev';
const _appId = 'freelance-contract-reviewer';
const _screenshotDemo =
    bool.fromEnvironment('SCREENSHOT_DEMO', defaultValue: false);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    initDatabaseFactory();
  }
  runApp(const ContractorApp());
}

/// Root application widget.
class ContractorApp extends StatelessWidget {
  const ContractorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AicomLocalizedApp(
      appId: _appId,
      appStrings: AppStrings.catalog,
      collectBackupData: () async => {
        'preferences': await collectPreferencesBackup(_appId),
      },
      restoreBackupData: (data) async {
        final prefs = data['preferences'];
        if (prefs is Map) await restorePreferencesBackup(Map<String, dynamic>.from(prefs));
      },
      builder: (context, locale) => MaterialApp(
        title: context.t('appTitle'),
        debugShowCheckedModeBanner: false,
        locale: locale.activeFlutterLocale,
        supportedLocales: AicomLocalization.localesFor(locale),
        localizationsDelegates: AicomLocalization.delegates,
        theme: AicomDesktopTheme.light(seed: AicomProductColors.freelanceContract),
        darkTheme: AicomDesktopTheme.dark(seed: AicomProductColors.freelanceContract),
        themeMode: ThemeMode.system,
        home: const DashboardScreen(),
      ),
    );
  }
}

// ── Service Locator (simplified) ─────────────────────────────────────

/// Singleton-style service holder for wallet key and AIMarket agent.
/// In a production app this would be managed by a DI container (get_it, riverpod).
class AppServices {
  static const _storage = FlutterSecureStorage();
  static const _walletKeyKey = 'aimarket_wallet_key';

  static String? _walletKey;
  static AimarketAgent? _agent;

  static Future<String?> get walletKey async {
    if (_walletKey != null) return _walletKey;
    const envKey = String.fromEnvironment('WALLET_KEY', defaultValue: '');
    if (envKey.isNotEmpty) {
      _walletKey = envKey;
      return _walletKey;
    }
    if (kIsWeb) return null;
    _walletKey = await _storage.read(key: _walletKeyKey);
    return _walletKey;
  }

  static Future<void> saveWalletKey(String key) async {
    _walletKey = key;
    await _storage.write(key: _walletKeyKey, value: key);
  }

  static Future<void> clearWalletKey() async {
    _walletKey = null;
    await _storage.delete(key: _walletKeyKey);
  }

  static Future<AimarketAgent> getAgent() async {
    final key = await walletKey;
    if (key == null) {
      throw StateError('Wallet key not configured. Go to Settings first.');
    }
    _agent ??= AimarketAgent(
      hubUrl: _kDefaultHub,
      walletKey: key,
    );
    return _agent!;
  }

  static void disposeAgent() {
    _agent?.dispose();
    _agent = null;
  }
}

// ── Dashboard Screen ─────────────────────────────────────────────────

/// The way to a check, and examples of libraries.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  bool _walletSet = false;
  HubSession _hub = HubSession(affiliate: _appId);

  @override
  void initState() {
    super.initState();
    _checkWallet();
  }

  @override
  void dispose() {
    _hub.dispose();
    super.dispose();
  }

  Future<void> _checkWallet() async {
    final key = await AppServices.walletKey ?? walletKeyFromEnvironment();
    _hub.dispose();
    _hub = HubSession(affiliate: _appId, walletKey: key);
    if (key != null) _hub.connect();
    if (!mounted) return;
    setState(() => _walletSet = key != null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final screens = <Widget>[
      _buildDashboard(theme),
      _checkScreen,
      const _MarketplaceScreen(),
      const _SettingsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('appTitle')),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: Text(
                context.t(_walletSet ? 'walletSet' : 'walletNone'),
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
          const AicomSettingsButton(),
        ],
      ),
      body: Column(
        children: [
          MarketplaceEconomicsBar(
            hubLabel: _hub.isConnected ? _hub.hubUrl : _kDefaultHub,
            walletConfigured: _walletSet,
            channelBalanceUsd: _hub.channelBalanceUsd,
            sessionSpendUsd: _hub.sessionSpendUsd,
          ),
          Expanded(child: screens[_selectedIndex]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) {
          if (_selectedIndex == 3) _checkWallet(); // The key may have changed in the settings.
          setState(() => _selectedIndex = i);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: context.t('navDashboard'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.fact_check_outlined),
            selectedIcon: const Icon(Icons.fact_check),
            label: context.t('navUpload'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.store_outlined),
            selectedIcon: const Icon(Icons.store),
            label: context.t('navMarketplace'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: context.t('navSettings'),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(context.t('startTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(context.t('startChoose')),
            subtitle: Text(context.t('startNote')),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () => setState(() => _selectedIndex = 1),
          ),
        ),
        const SizedBox(height: 24),
        const _ExampleLibraries(),
      ],
    );
  }
}

/// What a listing can look like. Nothing here can be bought: the hub has no clause library yet.
class _ExampleLibraries extends StatelessWidget {
  const _ExampleLibraries();

  static const _examples = [
    ('California IP clauses for freelancers', r'$4.99', Colors.orange),
    ('New York non-compete enforceability', r'$8.99', Colors.blue),
    ('UK freelancer standard clauses', r'$6.99', Colors.teal),
    ('German UrhG § 69b software ownership', r'$5.99', Colors.purple),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.t('examplesTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(context.t('examplesNote'), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        for (final (title, price, color) in _examples)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(Icons.gavel, color: color),
              title: Text(title),
              subtitle: Text(context.t('examplePrice', params: {'price': price})),
            ),
          ),
      ],
    );
  }
}

// ── Check Screen ─────────────────────────────────────────────────────

const _checkScreen = ContractCheckScreen(
  checker: ContractChecker(AppServices.getAgent),
  hasWallet: _hasWallet,
  sampleFindings: _screenshotDemo ? _demoFindings : null,
);

Future<bool> _hasWallet() async => await AppServices.walletKey != null;

const _demoFindings = [
  'Payment terms: Net 30 — verify cash-flow impact before signing',
  'IP assignment upon full payment — tie transfer to final milestone',
  'Non-compete 12 months — scope may be overbroad for CA freelancers',
];

// ── Marketplace Screen ───────────────────────────────────────────────

class _MarketplaceScreen extends StatelessWidget {
  const _MarketplaceScreen();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _ExampleLibraries(),
        const SizedBox(height: 24),
        Text(context.t('sellTitle'), style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.schedule),
            title: Text(context.t('sellNote')),
          ),
        ),
      ],
    );
  }
}

// ── Settings Screen ──────────────────────────────────────────────────

/// Wallet key configuration and app settings.
class _SettingsScreen extends StatefulWidget {
  const _SettingsScreen();

  @override
  State<_SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<_SettingsScreen> {
  final _keyController = TextEditingController();
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    _loadKey();
  }

  Future<void> _loadKey() async {
    final key = await AppServices.walletKey;
    if (key != null) {
      _keyController.text = key;
    }
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(context.t('walletTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 16),
        TextField(
          controller: _keyController,
          obscureText: _obscureKey,
          decoration: InputDecoration(
            labelText: context.t('walletKey'),
            hintText: context.t('walletHint'),
            helperText: context.t('walletHelp'),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            suffixIcon: IconButton(
              icon: Icon(_obscureKey ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => _obscureKey = !_obscureKey),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            FilledButton.icon(
              onPressed: () async {
                final key = _keyController.text.trim();
                if (key.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.t('walletEnter'))),
                  );
                  return;
                }
                await AppServices.saveWalletKey(key);
                AppServices.disposeAgent(); // Force re-init on next use
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.t('walletSaved'))),
                  );
                }
              },
              icon: const Icon(Icons.save),
              label: Text(context.t('walletSave')),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: () async {
                await AppServices.clearWalletKey();
                AppServices.disposeAgent();
                _keyController.clear();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.t('walletRemoved'))),
                  );
                }
              },
              icon: const Icon(Icons.delete_forever),
              label: Text(context.t('walletRemove')),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
            ),
          ],
        ),
        const SizedBox(height: 32),
        Text(context.t('privacyTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange.shade800, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.t('privacyRead'),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange.shade800, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(context.t('privacyHidden'), style: theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange.shade800, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(context.t('privacyReaders'), style: theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green.shade700, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(context.t('privacySell'), style: theme.textTheme.bodyMedium)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(context.t('aboutTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(context.t('appTitle')),
            subtitle: Text(context.t('aboutVersion', params: {'version': '1.1.0'})),
          ),
        ),
      ],
    );
  }
}
