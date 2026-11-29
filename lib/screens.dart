import 'dart:async';
import 'package:flutter/material.dart';
import 'ads.dart';
import 'characters.dart';
import 'game_screen.dart';
import 'models.dart';
import 'net.dart';
import 'store.dart';

void snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

// ---------------------------------------------------------------- Splash
class SplashScreen extends StatefulWidget {
  final GameStore store;
  const SplashScreen({super.key, required this.store});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => widget.store.isLoggedIn ? HomeScreen(store: widget.store) : LoginScreen(store: widget.store)),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1565C0), Color(0xFF2E7D32)])),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CharacterPreview(def: characterById('mina'), size: 190, pose: 'cheer0'),
              const SizedBox(height: 12),
              const Text('كورة الراس: أبطال مصر', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Colors.white)),
              const SizedBox(height: 8),
              const Text('Kora El Ras', style: TextStyle(fontSize: 16, color: Colors.white70, fontWeight: FontWeight.w700)),
              const SizedBox(height: 24),
              const CircularProgressIndicator(color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Login
class LoginScreen extends StatefulWidget {
  final GameStore store;
  const LoginScreen({super.key, required this.store});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _registerMode = false;
  bool _busy = false;

  Future<void> _submit() async {
    setState(() => _busy = true);
    final err = _registerMode
        ? await widget.store.register(_user.text, _pass.text)
        : await widget.store.login(_user.text, _pass.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      snack(context, err);
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomeScreen(store: widget.store)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              Center(child: CharacterPreview(def: characterById('mina'), size: 150, pose: 'idle')),
              const Text('كورة الراس: أبطال مصر', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
              const SizedBox(height: 24),
              TextField(controller: _user, decoration: const InputDecoration(labelText: 'اسم المستخدم', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person))),
              const SizedBox(height: 12),
              TextField(controller: _pass, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة السر', border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock))),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _submit,
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                child: Text(_registerMode ? 'إنشاء حساب' : 'تسجيل دخول', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              ),
              TextButton(
                onPressed: () => setState(() => _registerMode = !_registerMode),
                child: Text(_registerMode ? 'عندك حساب؟ سجل دخول' : 'معندكش حساب؟ اعمل حساب جديد'),
              ),
              const Divider(),
              OutlinedButton.icon(
                onPressed: () async {
                  await widget.store.guestLogin();
                  if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomeScreen(store: widget.store)));
                },
                icon: const Icon(Icons.sports_soccer),
                label: const Text('العب كضيف'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Home
class HomeScreen extends StatefulWidget {
  final GameStore store;
  const HomeScreen({super.key, required this.store});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  GameStore get store => widget.store;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(store: store),
      CharactersTab(store: store),
      ShopTab(store: store),
      PowersTab(store: store),
      LeagueTab(store: store),
      MissionsTab(store: store),
      SettingsTab(store: store),
    ];
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              CircleAvatar(child: Text(store.displayName.isNotEmpty ? store.displayName[0] : '?')),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(store.displayName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
                    Text('مستوى ${store.level} | ${store.league}', style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ),
              _pill(Icons.monetization_on, '${store.coins}', Colors.amber),
              _pill(Icons.diamond, '${store.gems}', Colors.cyan),
              _pill(Icons.people, '${store.fans}', Colors.green),
            ],
          ),
        ),
        body: pages[_tab],
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.emoji_people), label: 'الشخصيات'),
            NavigationDestination(icon: Icon(Icons.store), label: 'المتجر'),
            NavigationDestination(icon: Icon(Icons.bolt), label: 'القوى'),
            NavigationDestination(icon: Icon(Icons.emoji_events), label: 'الليجا'),
            NavigationDestination(icon: Icon(Icons.task_alt), label: 'المهام'),
            NavigationDestination(icon: Icon(Icons.settings), label: 'الإعدادات'),
          ],
        ),
      ),
    );
  }

  Widget _pill(IconData icon, String text, Color color) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 16, color: color), const SizedBox(width: 4), Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13))]),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final GameStore store;
  const _HomeTab({required this.store});

  void _play(BuildContext context, MatchMode mode, int difficulty) {
    final oppIds = ['wahsh', 'robot', 'legend'];
    Navigator.push(context, MaterialPageRoute(builder: (_) => MatchScreen(store: store, mode: mode, difficulty: difficulty, opponentCharId: oppIds[difficulty.clamp(0, 2)])));
  }

  @override
  Widget build(BuildContext context) {
    final def = store.currentCharacter;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: CharacterPreview(def: def, size: 220, pose: 'cheer0', accessoryId: store.accEquipped)),
          Text('${def.nameAr} ${def.number}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          Text('${def.rarity} | مستوى الشخصية ${store.charLevel(def.id)}', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _play(context, MatchMode.quick, 1),
            icon: const Icon(Icons.play_arrow, size: 30),
            label: const Text('العب', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18)),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8, runSpacing: 8, alignment: WrapAlignment.center,
            children: [
              FilledButton.tonal(onPressed: () => _play(context, MatchMode.quick, 0), child: const Text('سريع - سهل')),
              FilledButton.tonal(onPressed: () => _play(context, MatchMode.quick, 2), child: const Text('سريع - صعب')),
              FilledButton.tonal(onPressed: () => _play(context, MatchMode.career, (store.careerStage ~/ 2).clamp(0, 2)), child: Text('الكارير - مرحلة ${store.careerStage + 1}')),
              FilledButton.tonal(onPressed: () => _play(context, MatchMode.cup, store.cupStage.clamp(0, 2)), child: Text('كأس مصر ${store.cupStage + 1}/3')),
              FilledButton.tonal(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PenaltyScreen(store: store))), child: const Text('ضربات جزاء')),
              FilledButton.tonal(onPressed: () => _play(context, MatchMode.training, 0), child: const Text('تدريب')),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FriendPlayScreen(store: store))),
            icon: const Icon(Icons.group),
            label: const Text('العب مع صاحبك (أونلاين / شبكة / بلوتوث)', style: TextStyle(fontWeight: FontWeight.w800)),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
          const SizedBox(height: 12),
          if (store.dailyRewardAvailable)
            Card(
              child: ListTile(
                leading: const Icon(Icons.card_giftcard, color: Colors.amber),
                title: const Text('هدية اليوم: 100 عملة + 5 جواهر'),
                trailing: FilledButton(onPressed: () async { await store.claimDailyReward(); if (context.mounted) snack(context, 'استلمت هدية اليوم'); }, child: const Text('استلم')),
              ),
            ),
          const SizedBox(height: 12),
          const Center(child: BannerAdWidget()),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Characters
class CharactersTab extends StatelessWidget {
  final GameStore store;
  const CharactersTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 210, mainAxisExtent: 330, crossAxisSpacing: 10, mainAxisSpacing: 10),
      itemCount: kCharacters.length,
      itemBuilder: (context, i) {
        final def = kCharacters[i];
        final unlocked = store.unlocked.contains(def.id);
        final selected = store.selectedChar == def.id;
        final lvl = store.charLevel(def.id);
        return Card(
          color: selected ? Theme.of(context).colorScheme.primaryContainer : null,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                CharacterPreview(def: def, size: 110, pose: 'idle', accessoryId: selected ? store.accEquipped : null),
                Text('${def.nameAr} ${def.number}', style: const TextStyle(fontWeight: FontWeight.w900)),
                Text(def.rarity, style: TextStyle(color: def.rarityColor, fontWeight: FontWeight.w800, fontSize: 12)),
                _statRow('سرعة', def.speedStat),
                _statRow('نط', def.jumpStat),
                _statRow('شوط', def.shotStat),
                Text('مستوى $lvl', style: const TextStyle(fontSize: 12)),
                const Spacer(),
                if (!unlocked)
                  FilledButton(
                    onPressed: () async { final e = await store.buyCharacter(def); if (context.mounted) snack(context, e ?? 'فتحت ${def.nameAr}'); },
                    child: Text('اشتري ${def.costCoins} عملة${def.costGems > 0 ? ' + ${def.costGems} جوهرة' : ''}', style: const TextStyle(fontSize: 12)),
                  )
                else if (!selected)
                  FilledButton(onPressed: () async { store.selectedChar = def.id; await store.save(); }, child: const Text('اختر'))
                else
                  const Chip(label: Text('مختار')),
                if (unlocked)
                  TextButton(
                    onPressed: () async { final e = await store.upgradeCharacter(def.id); if (context.mounted) snack(context, e ?? 'اترقى لمستوى ${store.charLevel(def.id)}'); },
                    child: Text('ترقية (${store.upgradeCost(def.id)} عملة)', style: const TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statRow(String label, int v) {
    return Row(children: [
      SizedBox(width: 34, child: Text(label, style: const TextStyle(fontSize: 11))),
      Expanded(child: LinearProgressIndicator(value: v / 100, minHeight: 6)),
      const SizedBox(width: 4),
      Text('$v', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
    ]);
  }
}

// ---------------------------------------------------------------- Shop
class ShopTab extends StatelessWidget {
  final GameStore store;
  const ShopTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text('إكسسوارات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        for (final acc in kAccessories)
          Card(
            child: ListTile(
              leading: Icon(acc.icon, size: 32),
              title: Text(acc.nameAr, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(acc.descAr),
              trailing: FilledButton(
                onPressed: () async { final e = await store.buyAccessory(acc); if (context.mounted) snack(context, e ?? 'تمام'); },
                child: Text(store.accEquipped == acc.id ? 'لابسها' : store.accOwned.contains(acc.id) ? 'البسها' : '${acc.costCoins} عملة'),
              ),
            ),
          ),
        const SizedBox(height: 16),
        const Text('باكات كروت', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        Card(
          child: ListTile(
            leading: const Icon(Icons.style, size: 32, color: Colors.purple),
            title: const Text('باك كروت'),
            subtitle: const Text('عملات أو جواهر أو شظايا شخصيات'),
            trailing: FilledButton(
              onPressed: () async {
                final msg = await store.openPack(costCoins: 250);
                if (context.mounted) {
                  showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text('فتحت الباك!'), content: Text(msg, textAlign: TextAlign.center), actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('تمام'))]));
                }
              },
              child: const Text('250 عملة'),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('عملات وجواهر', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        Card(
          child: ListTile(
            leading: const Icon(Icons.ondemand_video, size: 32, color: Colors.red),
            title: const Text('شاهد إعلان واكسب 150 عملة'),
            trailing: FilledButton(
              onPressed: () => AdsService.showRewarded(onReward: () async { await store.grantRewardedCoins(150); if (context.mounted) snack(context, 'كسبت 150 عملة'); }),
              child: const Text('شاهد'),
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.monetization_on, size: 32, color: Colors.amber),
            title: const Text('حزمة 1000 عملة (تجريبي)'),
            subtitle: const Text('شراء تجريبي بدون دفع حقيقي'),
            trailing: FilledButton(onPressed: () async { await store.mockBuyPack(coinAmount: 1000); if (context.mounted) snack(context, 'تمت إضافة 1000 عملة'); }, child: const Text('شراء')),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.diamond, size: 32, color: Colors.cyan),
            title: const Text('حزمة 50 جوهرة (تجريبي)'),
            subtitle: const Text('شراء تجريبي بدون دفع حقيقي'),
            trailing: FilledButton(onPressed: () async { await store.mockBuyPack(gemAmount: 50); if (context.mounted) snack(context, 'تمت إضافة 50 جوهرة'); }, child: const Text('شراء')),
          ),
        ),
        const SizedBox(height: 12),
        const Center(child: BannerAdWidget()),
      ],
    );
  }
}

// ---------------------------------------------------------------- Powers
class PowersTab extends StatelessWidget {
  final GameStore store;
  const PowersTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text('اختر 3 قوى للماتش وطورها', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        for (final p in kPowers)
          Card(
            child: ListTile(
              leading: CircleAvatar(backgroundColor: p.color.withValues(alpha: 0.2), child: Icon(p.icon, color: p.color)),
              title: Text('${p.nameAr} - مستوى ${store.powerLevel(p.id)}', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${p.descAr} | تكلفة ${p.cost}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  icon: Icon(store.equippedPowers.contains(p.id) ? Icons.check_circle : Icons.circle_outlined, color: store.equippedPowers.contains(p.id) ? Colors.green : null),
                  onPressed: () => store.toggleEquipPower(p.id),
                ),
                TextButton(
                  onPressed: () async { final e = await store.upgradePower(p.id); if (context.mounted) snack(context, e ?? 'اتطورت'); },
                  child: Text('تطوير ${store.powerUpgradeCost(p.id)}'),
                ),
              ]),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------- League
class LeagueTab extends StatelessWidget {
  final GameStore store;
  const LeagueTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final leagues = [('برونز', 0), ('فضي', 200), ('دهبي', 500), ('ماسي', 1000)];
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text('ليجتك دلوقتي: ${store.league} (${store.fans} جماهير)', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        for (final l in leagues)
          Card(
            color: store.league == l.$1 ? Theme.of(context).colorScheme.primaryContainer : null,
            child: ListTile(
              leading: const Icon(Icons.emoji_events, color: Colors.amber),
              title: Text('ليجا ${l.$1}', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('محتاجة ${l.$2} جماهير'),
              trailing: store.fans >= l.$2 ? const Icon(Icons.check, color: Colors.green) : const Icon(Icons.lock),
            ),
          ),
        const SizedBox(height: 16),
        const Text('الملاعب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        for (final s in kStadiums)
          Card(
            child: ListTile(
              leading: const Icon(Icons.stadium),
              title: Text(s.nameAr, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(store.fans >= s.fansRequired ? 'مفتوح' : 'محتاج ${s.fansRequired} جماهير'),
              trailing: store.fans >= s.fansRequired
                  ? FilledButton(
                      onPressed: () async { store.selectedStadium = s.id; await store.save(); if (context.mounted) snack(context, 'اخترت ${s.nameAr}'); },
                      child: Text(store.selectedStadium == s.id ? 'مختار' : 'اختر'),
                    )
                  : const Icon(Icons.lock),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Missions
class MissionsTab extends StatelessWidget {
  final GameStore store;
  const MissionsTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text('مهام اليوم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        for (final m in store.missions())
          Card(
            child: ListTile(
              leading: const Icon(Icons.task_alt, color: Colors.green),
              title: Text(m.titleAr, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${m.current}/${m.target} | جايزة ${m.reward} عملة'),
                const SizedBox(height: 4),
                LinearProgressIndicator(value: (m.current / m.target).clamp(0, 1), minHeight: 6),
              ]),
              trailing: FilledButton(
                onPressed: (m.current >= m.target && !store.missionsClaimed.contains(m.id))
                    ? () async { await store.claimMission(m.id); if (context.mounted) snack(context, 'استلمت ${m.reward} عملة'); }
                    : null,
                child: Text(store.missionsClaimed.contains(m.id) ? 'استلمت' : 'استلم'),
              ),
            ),
          ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.card_giftcard, color: Colors.amber),
            title: const Text('هدية اليوم: 100 عملة + 5 جواهر'),
            trailing: FilledButton(
              onPressed: store.dailyRewardAvailable ? () async { await store.claimDailyReward(); if (context.mounted) snack(context, 'استلمت هدية اليوم'); } : null,
              child: Text(store.dailyRewardAvailable ? 'استلم' : 'بكرة'),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Settings
class SettingsTab extends StatelessWidget {
  final GameStore store;
  const SettingsTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final serverCtrl = TextEditingController(text: store.serverUrl);
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        SwitchListTile(
          title: const Text('الصوت'),
          value: store.soundOn,
          onChanged: (v) async { store.soundOn = v; await store.save(); },
        ),
        ListTile(
          title: const Text('اللغة'),
          trailing: SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'ar', label: Text('عربي')), ButtonSegment(value: 'en', label: Text('English'))],
            selected: {store.lang},
            onSelectionChanged: (s) async { store.lang = s.first; await store.save(); },
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: serverCtrl,
          decoration: const InputDecoration(labelText: 'رابط سيرفر الأونلاين', hintText: 'ws://10.0.2.2:8765', border: OutlineInputBorder()),
          onSubmitted: (v) async { store.serverUrl = v.trim(); await store.save(); if (context.mounted) snack(context, 'اتحفظ رابط السيرفر'); },
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () async {
            await store.logout();
            if (context.mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LoginScreen(store: store)));
          },
          icon: const Icon(Icons.logout),
          label: const Text('تسجيل خروج'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Friend Play
class FriendPlayScreen extends StatefulWidget {
  final GameStore store;
  const FriendPlayScreen({super.key, required this.store});
  @override
  State<FriendPlayScreen> createState() => _FriendPlayScreenState();
}

class _FriendPlayScreenState extends State<FriendPlayScreen> {
  LanHost? _host;
  WsClient? _client;
  NearbyService? _nearby;
  final _ipCtrl = TextEditingController();
  String _status = 'اختار طريقة اللعب';
  String _oppName = 'صاحبك';
  String _oppChar = 'wahsh';
  final List<({String id, String name})> _found = [];
  final List<StreamSubscription> _subs = [];
  bool _started = false;

  GameStore get store => widget.store;

  @override
  void dispose() {
    for (final s in _subs) { s.cancel(); }
    super.dispose();
  }

  void _startMatch({required NetRole role}) {
    if (_started || !mounted) return;
    _started = true;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MatchScreen(
          store: store,
          netRole: role,
          lanHost: _host,
          wsClient: _client,
          nearby: _nearby,
          opponentName: _oppName,
          opponentCharId: _oppChar,
        ),
      ),
    ).then((_) => _started = false);
  }

  Future<void> _startLanHost() async {
    _host = LanHost();
    _host!.onClientConnected = () {
      _host!.sendHello(store.displayName, store.selectedChar);
      setState(() => _status = 'صاحبك اتصل! بيبدأ الماتش...');
      Future.delayed(const Duration(milliseconds: 600), () { _host!.sendStart(); _startMatch(role: NetRole.host); });
    };
    _subs.add(_host!.hellos.listen((j) { _oppName = (j['name'] ?? 'صاحبك') as String; _oppChar = (j['char'] ?? 'wahsh') as String; }));
    await _host!.start();
    setState(() => _status = 'العنوان: ${_host!.localIp}:8765\nكود الغرفة: ${_host!.roomCode}\nخلي صاحبك يتصل بنفس الواي فاي ويكتب العنوان ده');
  }

  Future<void> _joinLan() async {
    var addr = _ipCtrl.text.trim();
    if (addr.isEmpty) { snack(context, 'اكتب عنوان صاحبك'); return; }
    if (!addr.startsWith('ws://')) addr = 'ws://$addr';
    if (!addr.contains(':8765')) addr = '$addr:8765';
    _client = WsClient();
    _subs.add(_client!.hellos.listen((j) { _oppName = (j['name'] ?? 'صاحبك') as String; _oppChar = (j['char'] ?? 'wahsh') as String; }));
    _subs.add(_client!.starts.listen((_) => _startMatch(role: NetRole.client)));
    try {
      await _client!.connect(addr);
      _client!.sendHello(store.displayName, store.selectedChar);
      setState(() => _status = 'اتصلت! مستني صاحبك يبدأ...');
    } catch (e) {
      setState(() => _status = 'معرفتش أتصل. اتأكد من العنوان ونفس الشبكة');
    }
  }

  Future<void> _joinOnline() async {
    _client = WsClient();
    _subs.add(_client!.hellos.listen((j) { _oppName = (j['name'] ?? 'خصم أونلاين') as String; _oppChar = (j['char'] ?? 'wahsh') as String; }));
    _subs.add(_client!.roles.listen((role) {
      setState(() => _status = role == 'host' ? 'انت المضيف، الماتش بيبدأ...' : 'اتصلت بخصم، الماتش بيبدأ...');
      Future.delayed(const Duration(milliseconds: 600), () => _startMatch(role: role == 'host' ? NetRole.host : NetRole.client));
    }));
    try {
      await _client!.connect(store.serverUrl);
      _client!.sendHello(store.displayName, store.selectedChar);
      setState(() => _status = 'متصل بالسيرفر، بدور على خصم...');
    } catch (e) {
      setState(() => _status = 'معرفتش أتصل بالسيرفر. شغل السيرفر أو غير الرابط من الإعدادات');
    }
  }

  Future<void> _nearbyHost() async {
    _nearby = NearbyService();
    if (!_nearby!.supported) { setState(() => _status = 'البلوتوث متاح على أندرويد بس'); return; }
    await _nearby!.requestPermissions();
    _nearby!.onConnected = () {
      _nearby!.sendHello(store.displayName, store.selectedChar);
      setState(() => _status = 'اتصلت بصاحبك! بيبدأ الماتش...');
      Future.delayed(const Duration(milliseconds: 600), () => _startMatch(role: NetRole.host));
    };
    _subs.add(_nearby!.hellos.listen((j) { _oppName = (j['name'] ?? 'صاحبك') as String; _oppChar = (j['char'] ?? 'wahsh') as String; }));
    final ok = await _nearby!.startAdvertising(store.displayName);
    setState(() => _status = ok ? 'ظاهر لصاحبك دلوقتي، خليه يدور عليك...' : 'معرفتش أبدأ البلوتوث. اتأكد من الأذونات');
  }

  Future<void> _nearbyDiscover() async {
    _nearby = NearbyService();
    if (!_nearby!.supported) { setState(() => _status = 'البلوتوث متاح على أندرويد بس'); return; }
    await _nearby!.requestPermissions();
    _nearby!.onConnected = () {
      _nearby!.sendHello(store.displayName, store.selectedChar);
      setState(() => _status = 'اتصلت! بيبدأ الماتش...');
      Future.delayed(const Duration(milliseconds: 600), () => _startMatch(role: NetRole.client));
    };
    _subs.add(_nearby!.hellos.listen((j) { _oppName = (j['name'] ?? 'صاحبك') as String; _oppChar = (j['char'] ?? 'wahsh') as String; }));
    _subs.add(_nearby!.found.listen((e) { if (!_found.any((f) => f.id == e.id)) setState(() => _found.add(e)); }));
    final ok = await _nearby!.startDiscovery(store.displayName);
    setState(() => _status = ok ? 'بدور على صحابك القريبين...' : 'معرفتش أدور. اتأكد من الأذونات');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('العب مع صاحبك')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(_status, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 16),
          const Text('شبكة محلية (واي فاي)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: _startLanHost, icon: const Icon(Icons.wifi_tethering), label: const Text('اعمل غرفة (أنا المضيف)')),
          const SizedBox(height: 8),
          TextField(controller: _ipCtrl, decoration: const InputDecoration(labelText: 'عنوان صاحبك (مثال 192.168.1.5)', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(onPressed: _joinLan, icon: const Icon(Icons.wifi), label: const Text('ادخل غرفة صاحبك')),
          const SizedBox(height: 20),
          const Text('أونلاين (سيرفر)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: _joinOnline, icon: const Icon(Icons.public), label: const Text('دور على خصم أونلاين')),
          const SizedBox(height: 20),
          const Text('قريب منك (بلوتوث / واي فاي دايركت)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: _nearbyHost, icon: const Icon(Icons.bluetooth), label: const Text('خلي صاحبك يلاقيني')),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(onPressed: _nearbyDiscover, icon: const Icon(Icons.bluetooth_searching), label: const Text('دور على صحابي')),
          for (final f in _found)
            Card(
              child: ListTile(
                leading: const Icon(Icons.person),
                title: Text(f.name),
                trailing: FilledButton(onPressed: () => _nearby?.requestConnection(store.displayName, f.id), child: const Text('اتصل')),
              ),
            ),
        ],
      ),
    );
  }
}
