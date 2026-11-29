import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ads.dart';
import 'characters.dart';
import 'models.dart';
import 'net.dart';
import 'store.dart';

enum MatchMode { quick, career, cup, training }
enum NetRole { none, host, client }

const double kW = 800, kH = 420, kGround = 360, kGoalW = 30, kGoalH = 118;

class PState {
  double x, y, vx = 0, vy = 0;
  int dir;
  bool onGround = true;
  double kickCd = 0, kickAnim = 0, animT = 0, landT = 0;
  bool moving = false;
  double frozenUntil = 0, giantUntil = 0;
  CharacterDef def;
  ({double speed, double jump, double shot, double radius}) stats;
  PState({required this.x, required this.y, required this.dir, required this.def, required this.stats});
  double get r => stats.radius * (giantUntil > 0 ? 1.0 : 1.0);
}

class MatchScreen extends StatefulWidget {
  final GameStore store;
  final MatchMode mode;
  final int difficulty; // 0 easy 1 medium 2 hard
  final NetRole netRole;
  final LanHost? lanHost;
  final WsClient? wsClient;
  final NearbyService? nearby;
  final String opponentName;
  final String opponentCharId;

  const MatchScreen({
    super.key,
    required this.store,
    this.mode = MatchMode.quick,
    this.difficulty = 1,
    this.netRole = NetRole.none,
    this.lanHost,
    this.wsClient,
    this.nearby,
    this.opponentName = 'الخصم',
    this.opponentCharId = 'wahsh',
  });

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  Timer? _timer;
  double _now = 0; // seconds since match start (game clock)
  double _timeLeft = 90;
  double _countdown = 3.2;
  double _goalPause = 0;
  bool _paused = false;
  bool _finished = false;
  String _msg = '';
  int _scoreMe = 0, _scoreOpp = 0;
  double _powerMeter = 35;

  late PState _me, _opp;
  double _bx = 400, _by = 185, _bvx = 0, _bvy = 0, _bspin = 0;

  // FX timers (game-clock seconds)
  double _fireUntil = 0, _bigUntil = 0, _smallUntil = 0, _invisUntil = 0;
  bool _doubleGoal = false;
  bool _powerShot = false;

  final PlayerInput _myInput = PlayerInput();
  PlayerInput _remoteInput = PlayerInput();
  final List<StreamSubscription> _subs = [];
  double _netAcc = 0;
  double _aiAcc = 0;
  double _aiTargetX = 625;
  final Random _rnd = Random();
  final List<({double x, double y, double vx, double vy, Color c})> _confetti = [];
  final List<({double x, double y, Color c, double p})> _crowd = [];

  GameStore get store => widget.store;
  bool get _isHost => widget.netRole == NetRole.host || widget.netRole == NetRole.none;
  bool get _isClient => widget.netRole == NetRole.client;
  bool get _isNetwork => widget.netRole != NetRole.none;
  bool get _training => widget.mode == MatchMode.training;

  @override
  void initState() {
    super.initState();
    final cols = [Colors.red, Colors.blue, Colors.yellow, Colors.green, Colors.purple, Colors.orange, Colors.white, Colors.cyan];
    for (int i = 0; i < 90; i++) {
      _crowd.add((x: 18 + (i % 30) * 26.0, y: 26 + (i ~/ 30) * 18.0, c: cols[i % cols.length], p: _rnd.nextDouble() * 6));
    }
    _resetPositions(0);
    if (_isNetwork) _setupNetwork();
    SpriteCache.preloadAll();
    _timer = Timer.periodic(const Duration(milliseconds: 16), _tick);
  }

  void _setupNetwork() {
    void onRemoteInput(PlayerInput i) => _remoteInput = i;
    if (widget.lanHost != null) _subs.add(widget.lanHost!.remoteInputs.listen(onRemoteInput));
    if (widget.nearby != null && _isHost) _subs.add(widget.nearby!.remoteInputs.listen(onRemoteInput));
    void onState(Map<String, dynamic> s) {
      if (!_isClient) return;
      setState(() {
        _bx = (s['bx'] as num).toDouble(); _by = (s['by'] as num).toDouble();
        _me.x = (s['p2x'] as num).toDouble(); _me.y = (s['p2y'] as num).toDouble();
        _opp.x = (s['p1x'] as num).toDouble(); _opp.y = (s['p1y'] as num).toDouble();
        _scoreOpp = (s['s1'] as num).toInt(); _scoreMe = (s['s2'] as num).toInt();
        _timeLeft = (s['t'] as num).toDouble();
        _countdown = (s['cd'] as num?)?.toDouble() ?? 0;
        _goalPause = (s['gp'] as num?)?.toDouble() ?? 0;
        final fx = s['fx'] as Map<String, dynamic>? ?? {};
        _fireUntil = fx['fire'] == true ? _now + 1 : 0;
        _invisUntil = fx['invis'] == true ? _now + 1 : 0;
        _bigUntil = fx['big'] == true ? _now + 1 : 0;
        _smallUntil = fx['small'] == true ? _now + 1 : 0;
        _opp.giantUntil = fx['g1'] == true ? _now + 1 : 0;
        _me.giantUntil = fx['g2'] == true ? _now + 1 : 0;
        _opp.frozenUntil = fx['f1'] == true ? _now + 1 : 0;
        _me.frozenUntil = fx['f2'] == true ? _now + 1 : 0;
        if (s['fin'] == true && !_finished) _finish(fromNet: true);
      });
    }
    if (widget.wsClient != null) _subs.add(widget.wsClient!.states.listen(onState));
    if (widget.nearby != null && _isClient) _subs.add(widget.nearby!.states.listen(onState));
  }

  PState _makePlayer(double x, int dir, CharacterDef def, bool isMe) {
    final stats = isMe
        ? store.effectiveStats(def)
        : (speed: def.speedPx * (0.82 + widget.difficulty * 0.14), jump: def.jumpVel, shot: def.shotPower * (0.85 + widget.difficulty * 0.15), radius: def.headRadius);
    return PState(x: x, y: kGround - 62, dir: dir, def: def, stats: stats);
  }

  void _resetPositions(int kickDir) {
    final myDef = store.currentCharacter;
    final oppDef = characterById(widget.opponentCharId);
    if (_isClient) {
      // Client is player 2 (right side) in host coordinates; locally mirror:
      // we keep host coords: _opp = host (left), _me = client (right).
      _opp = _makePlayer(175, 1, oppDef, false);
      _me = _makePlayer(625, -1, myDef, true);
    } else {
      _me = _makePlayer(175, 1, myDef, true);
      _opp = _makePlayer(625, -1, oppDef, false);
    }
    _bx = 400; _by = 185; _bvx = kickDir * 90; _bvy = 0;
  }

  double _goalH(bool leftGoal) {
    var h = kGoalH;
    if (!leftGoal && _now < _bigUntil) h *= 1.55;
    if (leftGoal && _now < _smallUntil) h *= 0.62;
    return h;
  }

  void _tick(Timer t) {
    if (_paused || _finished) return;
    const dt = 0.016;
    _now += dt;
    if (_countdown > 0) {
      _countdown -= dt;
      if (_isHost && _isNetwork) _sendSnapshot();
      setState(() {});
      return;
    }
    if (_goalPause > 0) {
      _goalPause -= dt;
      _updateConfetti(dt);
      if (_isHost && _isNetwork) _sendSnapshot();
      setState(() {});
      return;
    }
    if (!_training) {
      _timeLeft -= dt;
      if (_timeLeft <= 0) { _timeLeft = 0; _finish(); return; }
    } else {
      _timeLeft += dt;
    }
    _powerMeter = (_powerMeter + dt * 4.5).clamp(0, 100);
    _updateConfetti(dt);

    if (_isClient) {
      // Send input to host ~20/s
      _netAcc += dt;
      if (_netAcc >= 0.05) {
        _netAcc = 0;
        widget.wsClient?.sendInput(_myInput);
        widget.nearby?.sendInput(_myInput);
        _myInput.clearEdges();
      }
      setState(() {});
      return;
    }

    // Host / offline physics
    _physPlayer(_me, _myInput, dt);
    if (_myInput.low) _kick(_me, false);
    if (_myInput.high) _kick(_me, true);
    if (_myInput.power != null) _usePower(_me, _myInput.power!, isMe: true);
    _myInput.clearEdges();

    if (_isNetwork) {
      _physPlayer(_opp, _remoteInput, dt);
      if (_remoteInput.low) _kick(_opp, false);
      if (_remoteInput.high) _kick(_opp, true);
      if (_remoteInput.power != null) _usePower(_opp, _remoteInput.power!, isMe: false);
      _remoteInput.clearEdges();
    } else {
      _aiTick(dt);
    }

    // Ball physics
    _bvy += 1100 * dt;
    _bx += _bvx * dt;
    _by += _bvy * dt;
    _bspin += _bvx * dt * 0.03;
    _bvx *= 0.995;
    if (_by + 15 > kGround) { _by = kGround - 15; _bvy *= -0.78; if (_bvy.abs() < 40) _bvy = 0; }
    if (_by - 15 < 92) { _by = 92 + 15; _bvy *= -0.8; }
    // Goals + crossbar
    final ghL = _goalH(true), ghR = _goalH(false);
    if (_bx - 15 < kGoalW) {
      if (_by > kGround - ghL && _by < kGround) {
        _goal(false);
      } else if ((_by - (kGround - ghL)).abs() < 14 && _bx < kGoalW + 16) {
        _bvy = _bvy.abs() * 0.8; _by = kGround - ghL + 16; // crossbar bounce down
      } else { _bx = kGoalW + 15; _bvx *= -0.82; }
    }
    if (_bx + 15 > kW - kGoalW) {
      if (_by > kGround - ghR && _by < kGround) {
        _goal(true);
      } else if ((_by - (kGround - ghR)).abs() < 14 && _bx > kW - kGoalW - 16) {
        _bvy = _bvy.abs() * 0.8; _by = kGround - ghR + 16;
      } else { _bx = kW - kGoalW - 15; _bvx *= -0.82; }
    }
    _collide(_me);
    _collide(_opp);

    if (_isNetwork) {
      _netAcc += dt;
      if (_netAcc >= 0.05) { _netAcc = 0; _sendSnapshot(); }
    }
    setState(() {});
  }

  void _updateConfetti(double dt) {
    _confetti.removeWhere((q) => q.y > kH);
    for (int i = 0; i < _confetti.length; i++) {
      final q = _confetti[i];
      _confetti[i] = (x: q.x + q.vx * dt * 60, y: q.y + q.vy * dt * 60, vx: q.vx, vy: q.vy + 0.18, c: q.c);
    }
  }

  void _physPlayer(PState p, PlayerInput input, double dt) {
    if (_now < p.frozenUntil) { p.vx = 0; return; }
    var move = 0;
    if (input.left) move -= 1;
    if (input.right) move += 1;
    p.moving = move != 0;
    if (p.moving) p.animT += dt * 10;
    p.vx = move * p.stats.speed;
    if (input.jump && p.onGround) { p.vy = -p.stats.jump; p.onGround = false; }
    p.vy += 1800 * dt;
    p.x += p.vx * dt;
    p.y += p.vy * dt;
    final fy = kGround - 62;
    if (p.y >= fy) {
      if (!p.onGround && p.vy > 300) p.landT = 0.12;
      p.y = fy; p.vy = 0; p.onGround = true;
    }
    p.x = p.x.clamp(kGoalW + 36, kW - kGoalW - 36);
    if (p.kickCd > 0) p.kickCd -= dt;
    if (p.kickAnim > 0) p.kickAnim -= dt;
    if (p.landT > 0) p.landT -= dt;
  }

  void _kick(PState p, bool high) {
    if (p.kickCd > 0 || _now < p.frozenUntil) return;
    final footX = p.x + p.dir * 18;
    final footY = p.onGround ? kGround - 10 : p.y + 55;
    final d = sqrt(pow(_bx - footX, 2) + pow(_by - footY, 2));
    final dHead = sqrt(pow(_bx - p.x, 2) + pow(_by - (p.y + 20), 2));
    if (d < 80 || dHead < 85) {
      var powMul = p.stats.shot;
      if (p == _me && _now < _fireUntil) powMul *= 1.7;
      if (p == _me && _powerShot) { powMul *= 2.2; _powerShot = false; }
      _bvx = p.dir * (high ? 430 : 540) * powMul;
      _bvy = high ? -590 : -140;
      p.kickCd = 0.28;
      p.kickAnim = 0.22;
      if (store.soundOn) SystemSound.play(SystemSoundType.click);
      _msg = high ? 'شوطة عالية!' : 'شوطة واطية سريعة!';
    }
  }

  void _collide(PState p) {
    final rad = p.stats.radius * (_now < p.giantUntil ? 1.35 : 1);
    final dx = _bx - p.x, dy = _by - p.y;
    final d = sqrt(dx * dx + dy * dy);
    final min = 15 + rad;
    if (d < min && d > 0) {
      final nx = dx / d, ny = dy / d;
      _bx = p.x + nx * min; _by = p.y + ny * min;
      final dot = _bvx * nx + _bvy * ny;
      _bvx -= 1.85 * dot * nx; _bvy -= 1.85 * dot * ny;
      _bvx += p.vx * 0.35; _bvy += p.vy * 0.25 - 60;
    }
    // Foot bounce
    final fx = p.x + p.dir * 16;
    final fy = p.onGround ? kGround - 10 : p.y + 55;
    if (sqrt(pow(_bx - fx, 2) + pow(_by - fy, 2)) < 33) {
      _bvy = -_bvy.abs() * 0.7 - 120;
      _bvx += p.dir * 80;
    }
  }

  void _aiTick(double dt) {
    final diff = widget.difficulty;
    _aiAcc += dt;
    final react = [0.26, 0.17, 0.10][diff];
    if (_aiAcc >= react) {
      _aiAcc = 0;
      _aiTargetX = _bx + _bvx * 0.25;
      // AI sometimes uses a power
      if (_rnd.nextDouble() < 0.06 && _powerMeter > 0) {
        final powers = ['fire', 'freeze', 'biggoal'];
        _usePower(_opp, powers[_rnd.nextInt(powers.length)], isMe: false, free: true);
      }
    }
    final input = PlayerInput();
    if ((_aiTargetX - _opp.x).abs() > 18) {
      if (_aiTargetX > _opp.x) input.right = true; else input.left = true;
    }
    if (_by < _opp.y - 30 && (_bx - _opp.x).abs() < 74) input.jump = true;
    _physPlayer(_opp, input, dt);
    final kickChance = [0.35, 0.6, 0.85][diff];
    if ((_bx - _opp.x).abs() < 68 && _rnd.nextDouble() < kickChance * dt * 8) {
      _kick(_opp, _rnd.nextBool());
    }
  }

  void _usePower(PState p, String id, {required bool isMe, bool free = false}) {
    final def = kPowers.firstWhere((e) => e.id == id, orElse: () => kPowers.first);
    if (isMe && !free) {
      if (_powerMeter < def.cost) { _msg = 'القوة لسه بتشحن'; return; }
      _powerMeter -= def.cost;
    }
    final lvl = isMe ? store.powerLevel(id) : 1;
    final dur = 1 + (lvl - 1) * 0.15;
    final other = p == _me ? _opp : _me;
    switch (id) {
      case 'fire': if (isMe) _fireUntil = _now + 6 * dur; _msg = 'كورة نار!'; break;
      case 'freeze': other.frozenUntil = _now + 2.6 * dur; _msg = 'تجميد!'; break;
      case 'biggoal': if (isMe) _bigUntil = _now + 7 * dur; _msg = 'جون كبير!'; break;
      case 'smallgoal': if (isMe) _smallUntil = _now + 7 * dur; _msg = 'جون صغير للدفاع!'; break;
      case 'giant': p.giantUntil = _now + 6 * dur; _msg = 'عملاق!'; break;
      case 'double': if (isMe) _doubleGoal = true; _msg = 'الجون الجاي مضاعف!'; break;
      case 'powershot': if (isMe) _powerShot = true; _msg = 'شوطة صاروخ جاهزة!'; break;
      case 'invisible': if (isMe) _invisUntil = _now + 3 * dur; _msg = 'كورة خفية!'; break;
    }
    if (store.soundOn) SystemSound.play(SystemSoundType.alert);
  }

  void _goal(bool meScored) {
    var pts = 1;
    if (meScored) {
      if (_doubleGoal) { pts = 2; _doubleGoal = false; }
      _scoreMe += pts;
      _msg = 'جووول! انت جبت جون${pts == 2 ? ' مضاعف' : ''}';
      _spawnConfetti(kW - 40);
    } else {
      _scoreOpp++;
      _msg = 'الخصم جاب جون';
      _spawnConfetti(40);
    }
    _goalPause = 1.2;
    _powerMeter = (_powerMeter + 18).clamp(0, 100);
    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted && !_finished) _resetPositions(meScored ? -1 : 1);
    });
  }

  void _spawnConfetti(double x) {
    final cols = [Colors.red, Colors.blue, Colors.yellow, Colors.green, Colors.purple, Colors.orange, Colors.white, Colors.cyan];
    for (int i = 0; i < 36; i++) {
      _confetti.add((x: x, y: kGround - 90, vx: (_rnd.nextDouble() - .5) * 5, vy: -_rnd.nextDouble() * 5 - 2, c: cols[i % cols.length]));
    }
  }

  Map<String, dynamic> _snapshot() => {
        'type': 'state',
        'bx': _bx, 'by': _by, 'bvx': _bvx, 'bvy': _bvy,
        'p1x': _me.x, 'p1y': _me.y, 'p2x': _opp.x, 'p2y': _opp.y,
        's1': _scoreMe, 's2': _scoreOpp, 't': _timeLeft, 'cd': _countdown, 'gp': _goalPause,
        'fin': _finished,
        'fx': {
          'fire': _now < _fireUntil, 'invis': _now < _invisUntil, 'big': _now < _bigUntil, 'small': _now < _smallUntil,
          'g1': _now < _me.giantUntil, 'g2': _now < _opp.giantUntil, 'f1': _now < _me.frozenUntil, 'f2': _now < _opp.frozenUntil,
        },
      };

  void _sendSnapshot() {
    final s = _snapshot();
    widget.lanHost?.sendState(s);
    widget.nearby?.sendState(s);
    // Online host sends via wsClient too (server relays to peer)
    if (widget.wsClient != null && _isHost) {
      try { widget.wsClient!.sendRaw(s); } catch (_) {}
    }
  }

  Future<void> _finish({bool fromNet = false}) async {
    if (_finished) return;
    _finished = true;
    _timer?.cancel();
    if (_isHost && _isNetwork) _sendSnapshot();
    final modeStr = widget.mode.name;
    final res = await store.applyMatchResult(myGoals: _scoreMe, oppGoals: _scoreOpp, mode: modeStr);
    AdsService.showInterstitial();
    if (!mounted) return;
    final win = _scoreMe > _scoreOpp;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(win ? 'كسبت يا وحش!' : _scoreMe == _scoreOpp ? 'تعادل' : 'خسرت، حاول تاني', textAlign: TextAlign.center),
        content: Text('النتيجة $_scoreMe - $_scoreOpp\nكسبت ${res.coins} عملة و ${res.fans >= 0 ? '+' : ''}${res.fans} جماهير\nمستواك ${store.level} | ليجا ${store.league}', textAlign: TextAlign.center),
        actions: [
          TextButton(onPressed: () { Navigator.pop(ctx); Navigator.pop(context); }, child: const Text('القايمة')),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MatchScreen(store: store, mode: widget.mode, difficulty: widget.difficulty, opponentName: widget.opponentName, opponentCharId: widget.opponentCharId)));
            },
            child: const Text('العب تاني'),
          ),
        ],
      ),
    );
  }

  String _poseFor(PState p) {
    if (p.kickAnim > 0) return 'kick';
    if (!p.onGround) return p.vy < 0 ? 'jump' : 'fall';
    if (_goalPause > 0) return 'cheer0';
    if (p.moving) return 'run${(p.animT ~/ 2) % 3}';
    return 'idle';
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final s in _subs) { s.cancel(); }
    super.dispose();
  }

  Widget _holdBtn(String label, void Function(bool) onHold, {bool edge = false}) {
    return GestureDetector(
      onTapDown: (_) { onHold(true); if (edge) Future.delayed(const Duration(milliseconds: 120), () => onHold(false)); },
      onTapUp: (_) { if (!edge) onHold(false); },
      onTapCancel: () { if (!edge) onHold(false); },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).colorScheme.outlineVariant)),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stadium = kStadiums.firstWhere((s) => s.id == store.selectedStadium, orElse: () => kStadiums.first);
    final myName = store.displayName;
    final leftName = _isClient ? widget.opponentName : myName;
    final rightName = _isClient ? myName : widget.opponentName;
    final leftScore = _isClient ? _scoreOpp : _scoreMe;
    final rightScore = _isClient ? _scoreMe : _scoreOpp;
    return Scaffold(
      appBar: AppBar(
        title: Text('$leftName  $leftScore - $rightScore  $rightName  |  ${_training ? _timeLeft.toInt() : _timeLeft.ceil()}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        actions: [
          IconButton(icon: Icon(_paused ? Icons.play_arrow : Icons.pause), onPressed: () => setState(() => _paused = !_paused)),
          IconButton(icon: const Icon(Icons.exit_to_app), onPressed: () { _timer?.cancel(); Navigator.pop(context); }),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _MatchPainter(
                        me: _me, opp: _opp, bx: _bx, by: _by, bspin: _bspin,
                        stadium: stadium, crowd: _crowd, confetti: _confetti, now: _now,
                        goalHL: _goalH(true), goalHR: _goalH(false),
                        fire: _now < _fireUntil, invisible: _now < _invisUntil,
                        countdown: _countdown, goalPause: _goalPause, paused: _paused,
                        poseMe: _poseFor(_me), poseOpp: _poseFor(_opp),
                        accMe: store.accEquipped,
                        meGiant: _now < _me.giantUntil, oppGiant: _now < _opp.giantUntil,
                        meFrozen: _now < _me.frozenUntil, oppFrozen: _now < _opp.frozenUntil,
                        isClient: _isClient,
                      ),
                    ),
                  ),
                  if (_msg.isNotEmpty)
                    Positioned(top: 8, left: 0, right: 0, child: Text(_msg, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white, shadows: [Shadow(blurRadius: 6, color: Colors.black54)]))),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: LinearProgressIndicator(value: _powerMeter / 100, minHeight: 8, borderRadius: BorderRadius.circular(99)),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    _holdBtn('شمال', (v) => _myInput.left = v),
                    const SizedBox(width: 6),
                    _holdBtn('يمين', (v) => _myInput.right = v),
                    const SizedBox(width: 6),
                    _holdBtn('نط', (v) => _myInput.jump = v),
                  ]),
                  Row(children: [
                    _holdBtn('شوط واطي', (v) => _myInput.low = v, edge: true),
                    const SizedBox(width: 6),
                    _holdBtn('شوط عالي', (v) => _myInput.high = v, edge: true),
                  ]),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  for (final pid in store.equippedPowers)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: FilledButton.tonalIcon(
                        onPressed: () => _myInput.power = pid,
                        icon: Icon(kPowers.firstWhere((p) => p.id == pid).icon, size: 18),
                        label: Text(kPowers.firstWhere((p) => p.id == pid).nameAr),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchPainter extends CustomPainter {
  final PState me, opp;
  final double bx, by, bspin, now, goalHL, goalHR, countdown, goalPause;
  final StadiumDef stadium;
  final List<({double x, double y, Color c, double p})> crowd;
  final List<({double x, double y, double vx, double vy, Color c})> confetti;
  final bool fire, invisible, paused, meGiant, oppGiant, meFrozen, oppFrozen, isClient;
  final String poseMe, poseOpp;
  final String? accMe;

  _MatchPainter({
    required this.me, required this.opp, required this.bx, required this.by, required this.bspin, required this.now,
    required this.goalHL, required this.goalHR, required this.countdown, required this.goalPause,
    required this.stadium, required this.crowd, required this.confetti,
    required this.fire, required this.invisible, required this.paused,
    required this.poseMe, required this.poseOpp, required this.accMe,
    required this.meGiant, required this.oppGiant, required this.meFrozen, required this.oppFrozen, required this.isClient,
  });

  void _goal(Canvas c, double x, double gh, bool flip) {
    c.drawRect(Rect.fromLTWH(x, kGround - gh, kGoalW, gh), Paint()..color = Colors.white.withValues(alpha: 0.92));
    final net = Paint()..color = Colors.grey.withValues(alpha: 0.55)..strokeWidth = 1;
    for (int i = 0; i < 5; i++) { c.drawLine(Offset(x, kGround - gh + i * gh / 4), Offset(x + kGoalW, kGround - gh + i * gh / 4), net); }
    for (int j = 0; j < 3; j++) { c.drawLine(Offset(x + j * kGoalW / 2, kGround - gh), Offset(x + j * kGoalW / 2, kGround), net); }
    c.drawRect(Rect.fromLTWH(x, kGround - gh, kGoalW, gh), Paint()..color = Colors.red..style = PaintingStyle.stroke..strokeWidth = 5);
    c.drawRect(Rect.fromLTWH(flip ? x - 10 : x, kGround - gh - 8, kGoalW + 10, 8), Paint()..color = Colors.orange);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / kW, sy = size.height / kH;
    canvas.scale(sx, sy);
    // Sky
    final sky = Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [stadium.skyTop, stadium.skyBottom]).createShader(const Rect.fromLTWH(0, 0, kW, kGround));
    canvas.drawRect(const Rect.fromLTWH(0, 0, kW, kGround), sky);
    // Stands + crowd
    canvas.drawRect(const Rect.fromLTWH(0, 14, kW, 66), Paint()..color = stadium.stand);
    for (final f in crowd) {
      final b = goalPause > 0 ? sin(now * 11 + f.p) * 4 : sin(now * 1.4 + f.p) * 1.2;
      canvas.drawCircle(Offset(f.x, f.y + b), 5, Paint()..color = f.c);
      canvas.drawRect(Rect.fromLTWH(f.x - 5, f.y + 5 + b, 10, 5), Paint()..color = Colors.black.withValues(alpha: 0.25));
    }
    final tp = TextPainter(text: TextSpan(text: stadium.nameAr, style: const TextStyle(color: Color(0xFFFFD54F), fontSize: 17, fontWeight: FontWeight.w900)), textDirection: TextDirection.rtl);
    tp.layout(); tp.paint(canvas, Offset(kW / 2 - tp.width / 2, 88));
    // Pitch stripes
    for (int s = 0; s < 10; s++) {
      canvas.drawRect(Rect.fromLTWH(s * kW / 10, kGround, kW / 10, kH - kGround), Paint()..color = s % 2 == 0 ? const Color(0xFF4CAF50) : const Color(0xFF43A047));
    }
    final line = Paint()..color = Colors.white.withValues(alpha: 0.9)..strokeWidth = 3..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(kW / 2, kGround), const Offset(kW / 2, kH), line);
    canvas.drawCircle(const Offset(kW / 2, kGround + 28), 36, line);
    _goal(canvas, 0, goalHL, false);
    _goal(canvas, kW - kGoalW, goalHR, true);
    // Players
    double bobOf(PState p) => p.onGround && p.moving ? (sin(p.animT * 2).abs() * -3) : 0;
    double squashOf(PState p) => p.landT > 0 ? 0.88 : (!p.onGround && p.vy < -200 ? 1.06 : 1);
    drawCharacterSprite(canvas, def: opp.def, headCenter: Offset(opp.x, opp.y), groundY: kGround, dir: opp.dir, pose: poseOpp, scale: oppGiant ? 1.35 : 1, bob: bobOf(opp), squash: squashOf(opp), frozen: oppFrozen);
    drawCharacterSprite(canvas, def: me.def, headCenter: Offset(me.x, me.y), groundY: kGround, dir: me.dir, pose: poseMe, scale: meGiant ? 1.35 : 1, bob: bobOf(me), squash: squashOf(me), accessoryId: accMe, frozen: meFrozen);
    // Ball
    canvas.save();
    canvas.translate(bx, by);
    canvas.rotate(bspin);
    if (fire) canvas.drawCircle(Offset.zero, 25, Paint()..color = Colors.orange.withValues(alpha: 0.35));
    final alpha = invisible ? 0.15 : 1.0;
    canvas.drawCircle(Offset.zero, 15, Paint()..color = (fire ? const Color(0xFFFFB74D) : Colors.white).withValues(alpha: alpha));
    canvas.drawCircle(Offset.zero, 15, Paint()..color = Colors.black.withValues(alpha: alpha)..style = PaintingStyle.stroke);
    final pent = Paint()..color = Colors.black.withValues(alpha: alpha);
    for (final q in [(0.0, 0.0, 5.0), (-9.0, -6.0, 3.4), (9.0, -5.0, 3.4), (-7.0, 8.0, 3.4), (8.0, 8.0, 3.4)]) {
      canvas.drawCircle(Offset(q.$1, q.$2), q.$3, pent);
    }
    canvas.restore();
    for (final q in confetti) { canvas.drawRect(Rect.fromLTWH(q.x, q.y, 6, 4), Paint()..color = q.c); }
    // Overlays
    void centerText(String t, double fontSize) {
      final p = TextPainter(text: TextSpan(text: t, style: TextStyle(color: Colors.white, fontSize: fontSize, fontWeight: FontWeight.w900, shadows: const [Shadow(blurRadius: 8, color: Colors.black54)])), textDirection: TextDirection.rtl);
      p.layout(); p.paint(canvas, Offset(kW / 2 - p.width / 2, 170));
    }
    if (countdown > 0) {
      canvas.drawRect(const Rect.fromLTWH(0, 0, kW, kH), Paint()..color = Colors.black.withValues(alpha: 0.3));
      centerText('${countdown.ceil()}', 64);
    } else if (goalPause > 0) {
      canvas.drawRect(const Rect.fromLTWH(0, 0, kW, kH), Paint()..color = Colors.black.withValues(alpha: 0.3));
      centerText('جووول!', 54);
    } else if (paused) {
      canvas.drawRect(const Rect.fromLTWH(0, 0, kW, kH), Paint()..color = Colors.black.withValues(alpha: 0.45));
      centerText('إيقاف مؤقت', 36);
    }
  }

  @override
  bool shouldRepaint(covariant _MatchPainter old) => true;
}

/// Penalty shootout: best of 5, pick a zone to shoot / save.
class PenaltyScreen extends StatefulWidget {
  final GameStore store;
  const PenaltyScreen({super.key, required this.store});
  @override
  State<PenaltyScreen> createState() => _PenaltyScreenState();
}

class _PenaltyScreenState extends State<PenaltyScreen> {
  int _round = 0, _my = 0, _ai = 0;
  bool _shooting = true;
  String _msg = 'اختار مكان الشوطة';
  int _lastZone = -1;
  final Random _rnd = Random();

  void _pick(int zone) {
    final aiPick = _rnd.nextInt(6);
    setState(() {
      _lastZone = zone;
      if (_shooting) {
        if (zone != aiPick) { _my++; _msg = 'جووول! الحارس راح مكان ${aiPick + 1}'; } else { _msg = 'اتصدت! الحارس اختار نفس المكان'; }
        _shooting = false;
      } else {
        if (zone == aiPick) { _msg = 'تصدي أسطوري!'; } else { _ai++; _msg = 'الخصم سجل في مكان ${aiPick + 1}'; }
        _shooting = true;
        _round++;
      }
    });
    if (_round >= 5) {
      final win = _my > _ai;
      final coins = _my * 25 + (win ? 120 : 20);
      widget.store.coins += coins;
      widget.store.totalGoals += _my;
      widget.store.missionGoals += _my;
      if (win) widget.store.wins++;
      widget.store.save();
      AdsService.showInterstitial();
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: Text(win ? 'كسبت ضربات الجزاء!' : 'خسرت ضربات الجزاء', textAlign: TextAlign.center),
          content: Text('النتيجة $_my - $_ai\nكسبت $coins عملة', textAlign: TextAlign.center),
          actions: [FilledButton(onPressed: () { Navigator.pop(ctx); Navigator.pop(context); }, child: const Text('القايمة'))],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final keeper = characterById('wahsh');
    return Scaffold(
      appBar: AppBar(title: Text('ضربات جزاء $_my - $_ai | جولة ${_round + 1}/5')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFF4CAF50), borderRadius: BorderRadius.circular(16)),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(width: 440, height: 220, decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.red, width: 6))),
                    CharacterPreview(def: keeper, size: 150, pose: 'idle'),
                    Positioned(bottom: 18, child: Container(width: 30, height: 30, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.fromBorderSide(BorderSide(color: Colors.black))))),
                  ],
                ),
              ),
            ),
            Text(_msg, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (int i = 0; i < 6; i++)
                  FilledButton.tonal(
                    onPressed: () => _pick(i),
                    style: _lastZone == i ? FilledButton.styleFrom(backgroundColor: Colors.amber) : null,
                    child: Text('مكان ${i + 1}'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
