import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

String _hash(String username, String password) {
  return sha256.convert(utf8.encode('kora_${username.toLowerCase()}_$password')).toString();
}

String todayKey() {
  final n = DateTime.now();
  return '${n.year}-${n.month}-${n.day}';
}

/// Central game state + persistence (SharedPreferences).
class GameStore extends ChangeNotifier {
  SharedPreferences? _prefs;
  bool ready = false;

  // Session
  String? currentUser; // null = logged out, 'guest' = guest
  bool get isGuest => currentUser == 'guest';
  bool get isLoggedIn => currentUser != null;
  String displayName = 'لاعب';

  // Profile
  int coins = 500;
  int gems = 10;
  int fans = 0;
  int xp = 0;
  int level = 1;
  int wins = 0;
  int totalGoals = 0;
  int matchesPlayed = 0;

  // Characters
  String selectedChar = 'mina';
  Set<String> unlocked = {'mina', 'pharaoh', 'alex'};
  Map<String, int> charLevels = {};
  Map<String, int> shards = {};

  // Accessories
  Set<String> accOwned = {};
  String? accEquipped;

  // Powers
  Map<String, int> powerLevels = {};
  List<String> equippedPowers = ['fire', 'freeze', 'biggoal'];

  // Progress
  int careerStage = 0;
  int cupStage = 0;
  String selectedStadium = 'hara';

  // Missions (daily)
  String missionDate = '';
  int missionGoals = 0;
  int missionWins = 0;
  int missionMatches = 0;
  Set<String> missionsClaimed = {};
  String lastDailyReward = '';

  // Settings
  bool soundOn = true;
  String lang = 'ar'; // ar / en
  String serverUrl = 'ws://10.0.2.2:8765';

  String tr(String ar, String en) => lang == 'ar' ? ar : en;
  String get league => leagueForFans(fans);
  CharacterDef get currentCharacter => characterById(selectedChar);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    currentUser = _prefs!.getString('session_user');
    if (currentUser != null) {
      await _loadProfile(currentUser!);
    }
    _resetMissionsIfNewDay();
    ready = true;
    notifyListeners();
  }

  void _resetMissionsIfNewDay() {
    final t = todayKey();
    if (missionDate != t) {
      missionDate = t;
      missionGoals = 0;
      missionWins = 0;
      missionMatches = 0;
      missionsClaimed = {};
    }
  }

  Future<void> _loadProfile(String user) async {
    final raw = _prefs!.getString('profile_$user');
    if (raw == null) {
      displayName = user == 'guest' ? 'ضيف' : user;
      return;
    }
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      displayName = j['displayName'] ?? user;
      coins = j['coins'] ?? 500;
      gems = j['gems'] ?? 10;
      fans = j['fans'] ?? 0;
      xp = j['xp'] ?? 0;
      level = j['level'] ?? 1;
      wins = j['wins'] ?? 0;
      totalGoals = j['totalGoals'] ?? 0;
      matchesPlayed = j['matchesPlayed'] ?? 0;
      selectedChar = j['selectedChar'] ?? 'mina';
      unlocked = Set<String>.from(j['unlocked'] ?? ['mina', 'pharaoh', 'alex']);
      charLevels = Map<String, int>.from((j['charLevels'] ?? {}).map((k, v) => MapEntry(k as String, (v as num).toInt())));
      shards = Map<String, int>.from((j['shards'] ?? {}).map((k, v) => MapEntry(k as String, (v as num).toInt())));
      accOwned = Set<String>.from(j['accOwned'] ?? []);
      accEquipped = j['accEquipped'];
      powerLevels = Map<String, int>.from((j['powerLevels'] ?? {}).map((k, v) => MapEntry(k as String, (v as num).toInt())));
      equippedPowers = List<String>.from(j['equippedPowers'] ?? ['fire', 'freeze', 'biggoal']);
      careerStage = j['careerStage'] ?? 0;
      cupStage = j['cupStage'] ?? 0;
      selectedStadium = j['selectedStadium'] ?? 'hara';
      missionDate = j['missionDate'] ?? '';
      missionGoals = j['missionGoals'] ?? 0;
      missionWins = j['missionWins'] ?? 0;
      missionMatches = j['missionMatches'] ?? 0;
      missionsClaimed = Set<String>.from(j['missionsClaimed'] ?? []);
      lastDailyReward = j['lastDailyReward'] ?? '';
      soundOn = j['soundOn'] ?? true;
      lang = j['lang'] ?? 'ar';
      serverUrl = j['serverUrl'] ?? 'ws://10.0.2.2:8765';
    } catch (_) {}
    _resetMissionsIfNewDay();
  }

  Future<void> save() async {
    if (_prefs == null || currentUser == null) return;
    final j = {
      'displayName': displayName, 'coins': coins, 'gems': gems, 'fans': fans, 'xp': xp, 'level': level,
      'wins': wins, 'totalGoals': totalGoals, 'matchesPlayed': matchesPlayed,
      'selectedChar': selectedChar, 'unlocked': unlocked.toList(), 'charLevels': charLevels, 'shards': shards,
      'accOwned': accOwned.toList(), 'accEquipped': accEquipped, 'powerLevels': powerLevels, 'equippedPowers': equippedPowers,
      'careerStage': careerStage, 'cupStage': cupStage, 'selectedStadium': selectedStadium,
      'missionDate': missionDate, 'missionGoals': missionGoals, 'missionWins': missionWins, 'missionMatches': missionMatches,
      'missionsClaimed': missionsClaimed.toList(), 'lastDailyReward': lastDailyReward,
      'soundOn': soundOn, 'lang': lang, 'serverUrl': serverUrl,
    };
    await _prefs!.setString('profile_$currentUser', jsonEncode(j));
    notifyListeners();
  }

  Map<String, String> _users() {
    final raw = _prefs?.getString('users_v1');
    if (raw == null) return {};
    try {
      return Map<String, String>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<String?> register(String username, String password) async {
    username = username.trim();
    if (username.length < 3) return 'اسم المستخدم لازم 3 حروف على الأقل';
    if (password.length < 4) return 'كلمة السر لازم 4 حروف على الأقل';
    final users = _users();
    if (users.containsKey(username.toLowerCase())) return 'الاسم ده متسجل قبل كده، سجل دخول';
    users[username.toLowerCase()] = _hash(username, password);
    await _prefs!.setString('users_v1', jsonEncode(users));
    currentUser = username.toLowerCase();
    displayName = username;
    coins = 500; gems = 10; fans = 0; xp = 0; level = 1; wins = 0; totalGoals = 0; matchesPlayed = 0;
    selectedChar = 'mina'; unlocked = {'mina', 'pharaoh', 'alex'}; charLevels = {}; shards = {};
    accOwned = {}; accEquipped = null; powerLevels = {}; equippedPowers = ['fire', 'freeze', 'biggoal'];
    careerStage = 0; cupStage = 0; selectedStadium = 'hara';
    missionDate = todayKey(); missionGoals = 0; missionWins = 0; missionMatches = 0; missionsClaimed = {}; lastDailyReward = '';
    await _prefs!.setString('session_user', currentUser!);
    await save();
    return null;
  }

  Future<String?> login(String username, String password) async {
    username = username.trim();
    final users = _users();
    final expected = users[username.toLowerCase()];
    if (expected == null) return 'الحساب مش موجود، اعمل حساب جديد';
    if (expected != _hash(username, password)) return 'كلمة السر غلط';
    currentUser = username.toLowerCase();
    await _prefs!.setString('session_user', currentUser!);
    await _loadProfile(currentUser!);
    notifyListeners();
    return null;
  }

  Future<void> guestLogin() async {
    currentUser = 'guest';
    await _prefs!.setString('session_user', 'guest');
    await _loadProfile('guest');
    if (displayName.isEmpty) displayName = 'ضيف';
    await save();
  }

  Future<void> logout() async {
    await save();
    currentUser = null;
    await _prefs!.remove('session_user');
    notifyListeners();
  }

  // --- Economy / progress ---
  int charLevel(String id) => charLevels[id] ?? 1;
  int upgradeCost(String id) => 100 * charLevel(id);

  /// Effective stats after level + accessory.
  ({double speed, double jump, double shot, double radius}) effectiveStats(CharacterDef def) {
    final lvl = charLevel(def.id);
    final bonus = 1 + (lvl - 1) * 0.03;
    final acc = accessoryById(accEquipped);
    return (
      speed: def.speedPx * bonus * (acc?.speedMul ?? 1),
      jump: def.jumpVel * bonus * (acc?.jumpMul ?? 1),
      shot: def.shotPower * bonus * (acc?.shotMul ?? 1),
      radius: def.headRadius * (1 + (lvl - 1) * 0.01),
    );
  }

  Future<String?> buyCharacter(CharacterDef def) async {
    if (unlocked.contains(def.id)) { selectedChar = def.id; await save(); return null; }
    if (coins < def.costCoins || gems < def.costGems) return 'عملاتك أو جواهرك مش كفاية';
    coins -= def.costCoins; gems -= def.costGems;
    unlocked.add(def.id); selectedChar = def.id;
    await save();
    return null;
  }

  Future<String?> upgradeCharacter(String id) async {
    final cost = upgradeCost(id);
    if (coins < cost) return 'محتاج $cost عملة للترقية';
    coins -= cost;
    charLevels[id] = charLevel(id) + 1;
    await save();
    return null;
  }

  Future<String?> buyAccessory(AccessoryDef acc) async {
    if (accOwned.contains(acc.id)) {
      accEquipped = accEquipped == acc.id ? null : acc.id;
      await save();
      return null;
    }
    if (coins < acc.costCoins) return 'عملاتك مش كفاية';
    coins -= acc.costCoins;
    accOwned.add(acc.id);
    accEquipped = acc.id;
    await save();
    return null;
  }

  int powerLevel(String id) => powerLevels[id] ?? 1;
  int powerUpgradeCost(String id) => 150 * powerLevel(id);

  Future<String?> upgradePower(String id) async {
    final cost = powerUpgradeCost(id);
    if (coins < cost) return 'محتاج $cost عملة';
    coins -= cost;
    powerLevels[id] = powerLevel(id) + 1;
    await save();
    return null;
  }

  Future<void> toggleEquipPower(String id) async {
    if (equippedPowers.contains(id)) {
      if (equippedPowers.length > 1) equippedPowers.remove(id);
    } else {
      if (equippedPowers.length >= 3) equippedPowers.removeAt(0);
      equippedPowers.add(id);
    }
    await save();
  }

  /// Apply match result. Returns (coinsEarned, fansDelta).
  Future<({int coins, int fans})> applyMatchResult({required int myGoals, required int oppGoals, required String mode}) async {
    final win = myGoals > oppGoals;
    final draw = myGoals == oppGoals;
    var c = myGoals * 20 + (win ? 100 : draw ? 40 : 15);
    var f = win ? 60 : draw ? 10 : -25;
    if (mode == 'cup') {
      if (win) { c += 150; cupStage++; if (cupStage >= 3) { c += 500; cupStage = 0; } } else { cupStage = 0; }
    }
    if (mode == 'career' && win) { c += 80 + careerStage * 20; careerStage++; }
    coins += c;
    fans = max(0, fans + f);
    if (win) wins++;
    totalGoals += myGoals;
    matchesPlayed++;
    missionGoals += myGoals;
    missionMatches++;
    if (win) missionWins++;
    xp += win ? 50 : 20;
    while (xp >= 100) { xp -= 100; level++; coins += 50; }
    await save();
    return (coins: c, fans: f);
  }

  bool get dailyRewardAvailable => lastDailyReward != todayKey();
  Future<void> claimDailyReward() async {
    if (!dailyRewardAvailable) return;
    lastDailyReward = todayKey();
    coins += 100; gems += 5;
    await save();
  }

  // Missions: id -> (target, current, rewardCoins)
  List<({String id, String titleAr, int target, int current, int reward})> missions() => [
        (id: 'goals5', titleAr: 'سجل 5 أجوان', target: 5, current: missionGoals, reward: 200),
        (id: 'win2', titleAr: 'اكسب ماتشين', target: 2, current: missionWins, reward: 250),
        (id: 'play3', titleAr: 'العب 3 ماتشات', target: 3, current: missionMatches, reward: 150),
      ];

  Future<bool> claimMission(String id) async {
    final m = missions().firstWhere((e) => e.id == id);
    if (m.current < m.target || missionsClaimed.contains(id)) return false;
    missionsClaimed.add(id);
    coins += m.reward;
    await save();
    return true;
  }

  /// Open a card pack: returns description of reward.
  Future<String> openPack({required int costCoins}) async {
    if (coins < costCoins) return 'عملاتك مش كفاية';
    coins -= costCoins;
    final rnd = Random();
    final roll = rnd.nextInt(100);
    String msg;
    if (roll < 45) {
      final amount = 80 + rnd.nextInt(220);
      coins += amount;
      msg = 'كسبت $amount عملة';
    } else if (roll < 70) {
      final amount = 3 + rnd.nextInt(8);
      gems += amount;
      msg = 'كسبت $amount جوهرة';
    } else {
      final locked = kCharacters.where((c) => !unlocked.contains(c.id)).toList();
      if (locked.isEmpty) {
        coins += 200;
        msg = 'عندك كل الشخصيات! كسبت 200 عملة';
      } else {
        final c = locked[rnd.nextInt(locked.length)];
        shards[c.id] = (shards[c.id] ?? 0) + 1;
        if ((shards[c.id] ?? 0) >= 3) {
          unlocked.add(c.id);
          msg = 'فتحت شخصية ${c.nameAr}!';
        } else {
          msg = 'كسبت شظية ${c.nameAr} (${shards[c.id]}/3)';
        }
      }
    }
    await save();
    return msg;
  }

  Future<void> grantRewardedCoins(int amount) async {
    coins += amount;
    await save();
  }

  Future<void> mockBuyPack({int coinAmount = 0, int gemAmount = 0}) async {
    coins += coinAmount;
    gems += gemAmount;
    await save();
  }
}
