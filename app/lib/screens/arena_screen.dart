import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/game_models.dart';
import '../services/area_king_controller.dart';
import '../theme/area_king_theme.dart';
import '../widgets/custom_painters.dart';
import '../widgets/obsidian_glass.dart';

/// Native Flutter Game Arena hosting all 3 GDD v1.0 skill micro-games:
/// 1. Fast Tap (10s Speed)
/// 2. Compass Lock (12s Precision Timing)
/// 3. Pass the Bomb (14s 4-Player Party Chaos)
class ArenaScreen extends StatefulWidget {
  final AreaKingController controller;
  final MicroGameType gameType;
  final RivalBlip rival;
  final bool isGhostMatch;
  final int? ghostTargetScore;

  const ArenaScreen({
    super.key,
    required this.controller,
    required this.gameType,
    required this.rival,
    this.isGhostMatch = false,
    this.ghostTargetScore,
  });

  @override
  State<ArenaScreen> createState() => _ArenaScreenState();
}

class _ArenaScreenState extends State<ArenaScreen> {
  final math.Random _rng = math.Random();
  Timer? _tickTimer;
  late DateTime _startedAt;
  late double _timeLeft;
  MatchOutcome? _outcome;
  String? _floatingTaunt;

  // Fast Tap state
  int _myScore = 0;
  double _rivalScore = 0;
  final List<int> _tapIntervals = [];
  DateTime? _lastTapAt;

  // Compass Lock state (angle in degrees 0..360)
  double _needleDeg = 0;
  double _needleSpeedDegPerTick = 4.6;
  int _spinDir = 1;
  double _targetCenterDeg = 90;
  double _targetWidthDeg = 54;
  int _streak = 1;
  String _lockFeedback = 'Tap when the golden needle enters the arc';

  // Pass the Bomb state
  int _bombHolder = 0; // 0 = You, 1..3 = Rivals
  int _bombPasses = 0;
  int _botPassCooldown = 10;

  @override
  void initState() {
    super.initState();
    _startGame();
  }

  void _startGame() {
    _tickTimer?.cancel();
    _startedAt = DateTime.now();
    _timeLeft = widget.gameType.durationSeconds.toDouble();
    _outcome = null;
    _myScore = 0;
    _rivalScore = 0;
    _tapIntervals.clear();
    _lastTapAt = null;
    _needleDeg = 0;
    _needleSpeedDegPerTick = 4.6;
    _spinDir = 1;
    _targetCenterDeg = 70 + _rng.nextDouble() * 220;
    _targetWidthDeg = 54;
    _streak = 1;
    _lockFeedback = 'Tap when the golden needle enters the arc';
    _bombHolder = 0;
    _bombPasses = 0;
    _botPassCooldown = 10;

    // 30 FPS smooth loop for Compass Lock + timer tick
    const frameMs = 33;
    _tickTimer = Timer.periodic(const Duration(milliseconds: frameMs), (_) {
      if (!mounted) return;
      setState(() {
        _timeLeft = math.max(0, _timeLeft - frameMs / 1000.0);

        if (widget.gameType == MicroGameType.fastTap) {
          final targetRate = widget.isGhostMatch
              ? (widget.ghostTargetScore ?? 58) / 10.0
              : widget.rival.skillRate;
          _rivalScore += targetRate * (frameMs / 1000.0);
        } else if (widget.gameType == MicroGameType.compassLock) {
          _needleDeg = (_needleDeg + _needleSpeedDegPerTick * _spinDir) % 360;
          if (_needleDeg < 0) _needleDeg += 360;
          final targetRate = widget.isGhostMatch
              ? (widget.ghostTargetScore ?? 110) / 12.0
              : 8.2;
          _rivalScore += targetRate * (frameMs / 1000.0);
        } else if (widget.gameType == MicroGameType.passBomb) {
          if (_bombHolder != 0) {
            _botPassCooldown -= 1;
            if (_botPassCooldown <= 0 && _timeLeft > 0.25) {
              final others = [0, 1, 2, 3]..remove(_bombHolder);
              _bombHolder = _rng.nextDouble() < 0.55
                  ? 0
                  : others[_rng.nextInt(others.length)];
              _botPassCooldown = 18 + _rng.nextInt(24);
              if (_bombHolder == 0) HapticFeedback.heavyImpact();
            }
          }
        }

        if (_timeLeft <= 0) {
          _finishMatch();
        }
      });
    });
  }

  void _onFastTap() {
    if (_outcome != null) return;
    final now = DateTime.now();
    if (_lastTapAt != null) {
      _tapIntervals.add(now.difference(_lastTapAt!).inMilliseconds);
    }
    _lastTapAt = now;
    HapticFeedback.mediumImpact();
    setState(() => _myScore += 1);
  }

  void _onCompassLockTap() {
    if (_outcome != null) return;
    var diff = (_needleDeg - _targetCenterDeg).abs();
    if (diff > 180) diff = 360 - diff;
    final halfWidth = _targetWidthDeg / 2;

    if (diff <= halfWidth) {
      final isPerfect = diff <= halfWidth * 0.42;
      final gained = (isPerfect ? 20 : 10) * _streak;
      HapticFeedback.heavyImpact();
      setState(() {
        _myScore += gained;
        _streak = math.min(3, _streak + 1);
        _targetWidthDeg = math.max(26, _targetWidthDeg - 3.5);
        _needleSpeedDegPerTick = math.min(9.4, _needleSpeedDegPerTick + 0.55);
        _spinDir = -_spinDir;
        _targetCenterDeg = (_targetCenterDeg + 95 + _rng.nextDouble() * 140) % 360;
        _lockFeedback = isPerfect
            ? 'PERFECT LOCK! +$gained (${_streak}x streak)'
            : 'LOCKED! +$gained (${_streak}x streak)';
      });
    } else {
      HapticFeedback.vibrate();
      setState(() {
        _streak = 1;
        _lockFeedback = 'Missed arc — streak reset to 1x';
      });
    }
  }

  void _onPassBombTo(int targetIdx) {
    if (_outcome != null || _bombHolder != 0 || targetIdx == 0) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _bombHolder = targetIdx;
      _bombPasses += 1;
      _botPassCooldown = 18 + _rng.nextInt(24);
    });
  }

  void _finishMatch() {
    _tickTimer?.cancel();
    final elapsedMs = DateTime.now().difference(_startedAt).inMilliseconds;
    int finalMy = _myScore;
    int finalRival = widget.isGhostMatch
        ? (widget.ghostTargetScore ?? _rivalScore.round())
        : _rivalScore.round();

    if (widget.gameType == MicroGameType.passBomb) {
      final survived = _bombHolder != 0;
      finalMy = survived ? 65 + _bombPasses * 5 : 20;
      finalRival = survived ? 32 : 70;
    }

    final res = widget.controller.submitMatchResult(
      gameType: widget.gameType,
      rival: widget.rival,
      myScore: finalMy,
      rivalScore: finalRival,
      durationMs: elapsedMs,
      isGhostMatch: widget.isGhostMatch,
      tapIntervalsMs: _tapIntervals,
    );

    setState(() => _outcome = res);
  }

  void _sendTaunt(String text) {
    HapticFeedback.selectionClick();
    setState(() => _floatingTaunt = text);
    Timer(const Duration(milliseconds: 1400), () {
      if (mounted && _floatingTaunt == text) {
        setState(() => _floatingTaunt = null);
      }
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AreaKingColors.obsidian,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.15),
            radius: 0.9,
            colors: [Color(0x1CF5BA18), AreaKingColors.obsidian],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: _outcome != null ? _buildResultView(_outcome!) : _buildPlayView(),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayView() {
    final urgent = _timeLeft <= 3.0;
    return Column(
      children: [
        // Top HUD
        ObsidianGlassCard(
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.gameType.displayName.toUpperCase()} · ${widget.isGhostMatch ? 'GHOST' : 'LIVE'}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: AreaKingColors.gold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'vs ${widget.rival.username}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AreaKingColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${_timeLeft.toStringAsFixed(1)}s',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: urgent ? AreaKingColors.danger : Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.06),
                    border: Border.all(color: AreaKingColors.hairline),
                  ),
                  child: const Icon(Icons.close, size: 16),
                ),
              ),
            ],
          ),
        ),

        if (_floatingTaunt != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AreaKingColors.glassStrong,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AreaKingColors.gold),
              ),
              child: Text(
                _floatingTaunt!,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),

        // Mini-game Body
        Expanded(
          child: switch (widget.gameType) {
            MicroGameType.fastTap => _buildFastTapBody(),
            MicroGameType.compassLock => _buildCompassLockBody(),
            MicroGameType.passBomb => _buildPassBombBody(),
          },
        ),

        // Safe Preset Taunts (No Open Chat)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 6),
              child: Text(
                'SAFE PRESET TAUNTS · NO OPEN CHAT',
                style: TextStyle(
                  fontSize: 9.5,
                  letterSpacing: 0.8,
                  color: AreaKingColors.textMuted,
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['Too slow', 'Rematch?', 'Area Boss', 'My street!', 'GG']
                    .map(
                      (t) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: GestureDetector(
                          onTap: () => _sendTaunt(t),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AreaKingColors.glassStrong,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AreaKingColors.hairline),
                            ),
                            child: Text(
                              t,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AreaKingColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFastTapBody() {
    final cap = math.max(80, math.max(_myScore + 10, _rivalScore.round() + 10));
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ObsidianGlassCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              _scoreBar(widget.controller.profile.username, _myScore, cap, true),
              const SizedBox(height: 10),
              _scoreBar(widget.rival.username, _rivalScore.round(), cap, false),
            ],
          ),
        ),
        const SizedBox(height: 28),
        GestureDetector(
          onTapDown: (_) => _onFastTap(),
          child: Container(
            width: 196,
            height: 196,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AreaKingColors.gold, width: 2.2),
              gradient: const RadialGradient(
                colors: [Color(0x44FFD95E), Color(0x16F5BA18), Color(0xFF11110F)],
              ),
              boxShadow: const [
                BoxShadow(color: Color(0x40F5BA18), blurRadius: 36),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$_myScore',
                  style: const TextStyle(
                    fontSize: 54,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'TAP TO STRIKE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                    color: AreaKingColors.gold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompassLockBody() {
    final startRad = (_targetCenterDeg - _targetWidthDeg / 2 - 90) * math.pi / 180;
    final sweepRad = _targetWidthDeg * math.pi / 180;
    final cap = math.max(120, math.max(_myScore + 20, _rivalScore.round() + 20));

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ObsidianGlassCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              _scoreBar(widget.controller.profile.username, _myScore, cap, true),
              const SizedBox(height: 10),
              _scoreBar(widget.rival.username, _rivalScore.round(), cap, false),
            ],
          ),
        ),
        const SizedBox(height: 20),
        GestureDetector(
          onTapDown: (_) => _onCompassLockTap(),
          child: SizedBox(
            width: 214,
            height: 214,
            child: CustomPaint(
              painter: PrecisionCompassPainter(
                bearingDegrees: _needleDeg,
                targetArcStartRad: startRad,
                targetArcSweepRad: sweepRad,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          _lockFeedback,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AreaKingColors.goldBright,
          ),
        ),
        const SizedBox(height: 14),
        MoltenGoldButton(
          onTap: _onCompassLockTap,
          child: Text('LOCK BEARING (${_streak}X STREAK)'),
        ),
      ],
    );
  }

  Widget _buildPassBombBody() {
    final iHold = _bombHolder == 0;
    final others = widget.controller.visibleRivals.take(3).toList();
    while (others.length < 3) {
      others.add(widget.controller.shadowBots.first);
    }
    final players = [
      (widget.controller.profile.username, widget.controller.profile.avatarId),
      ...others.map((r) => (r.username, r.avatarId)),
    ];

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ObsidianGlassCard(
          borderRadius: 18,
          borderColor: iHold ? AreaKingColors.danger : AreaKingColors.hairlineGold,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Text(
            iHold
                ? 'You hold the fuse — tap any rival to pass it now'
                : '${players[_bombHolder].$1.split('_').first} holds the fuse — stay sharp',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.25,
          physics: const NeverScrollableScrollPhysics(),
          children: List.generate(4, (i) {
            final hot = i == _bombHolder;
            final target = iHold && i != 0;
            return ObsidianGlassCard(
              onTap: target ? () => _onPassBombTo(i) : null,
              borderRadius: 20,
              borderColor: hot
                  ? AreaKingColors.danger
                  : (target ? AreaKingColors.hairlineGold : AreaKingColors.hairline),
              backgroundColor: hot
                  ? const Color(0x2EE5484D)
                  : AreaKingColors.glass,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RivalAvatar(avatarId: players[i].$2, size: 40),
                  const SizedBox(height: 8),
                  Text(
                    i == 0
                        ? '${players[i].$1.split('_').first} (You)'
                        : players[i].$1.split('_').first,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hot ? 'FUSE LIVE' : (target ? 'TAP TO PASS' : 'SAFE'),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: hot
                          ? AreaKingColors.danger
                          : (target
                              ? AreaKingColors.gold
                              : AreaKingColors.textMuted),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        Text(
          'Passes completed: $_bombPasses',
          style: const TextStyle(
            fontSize: 12,
            color: AreaKingColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _scoreBar(String name, int score, int cap, bool gold) {
    final pct = (score / cap).clamp(0.0, 1.0);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              name,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: gold ? Colors.white : AreaKingColors.textSecondary,
              ),
            ),
            Text(
              '$score',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: gold ? AreaKingColors.gold : AreaKingColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 7,
            backgroundColor: Colors.white.withValues(alpha: 0.08),
            valueColor: AlwaysStoppedAnimation<Color>(
              gold ? AreaKingColors.gold : const Color(0xFF8C897F),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultView(MatchOutcome res) {
    final title = res.antiCheatFlagged
        ? 'Anti-Cheat Flagged'
        : res.crownedNewBoss
            ? 'New Area Boss'
            : res.won
                ? 'Victory'
                : 'Defeat';

    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ObsidianGlassCard(
          borderColor: res.won && !res.antiCheatFlagged
              ? AreaKingColors.hairlineGold
              : AreaKingColors.danger.withValues(alpha: 0.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            children: [
              SizedBox(
                width: 62,
                height: 50,
                child: CustomPaint(painter: GoldenCrownPainter()),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                res.antiCheatFlagged
                    ? (res.flagReason ?? 'Score rejected')
                    : res.crownedNewBoss
                        ? 'You captured ${widget.controller.currentSpot.spotName}!'
                        : res.won
                            ? 'You dominated ${res.gameType.displayName}'
                            : '${res.rivalName} held the street',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AreaKingColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AreaKingColors.goldSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AreaKingColors.hairlineGold),
                ),
                child: Text(
                  res.antiCheatFlagged
                      ? '0 XP · REJECTED'
                      : '+${res.xpAwarded} XP${res.isLive2x ? ' (LIVE 2X)' : ''}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AreaKingColors.gold,
                  ),
                ),
              ),
            ],
          ),
        ),

        ObsidianGlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'VALIDATED MATCH SCORE',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AreaKingColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(widget.controller.profile.username,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${res.myScore}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AreaKingColors.gold)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(res.rivalName,
                      style: const TextStyle(color: AreaKingColors.textSecondary)),
                  Text('${res.rivalScore}',
                      style: const TextStyle(color: AreaKingColors.textSecondary)),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                res.antiCheatFlagged
                    ? 'Rejected · validate-match-score (#${res.matchId})'
                    : 'Verified · validate-match-score (#${res.matchId})',
                style: TextStyle(
                  fontSize: 11,
                  color: res.antiCheatFlagged
                      ? AreaKingColors.danger
                      : AreaKingColors.success,
                ),
              ),
            ],
          ),
        ),

        Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: MoltenGoldButton(
                    onTap: _startGame,
                    child: const Text('Rematch'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ObsidianGlassCard(
                    onTap: () {
                      widget.controller.plantAreaTrap();
                      Navigator.of(context).pop();
                    },
                    borderRadius: 20,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    child: const Text(
                      'Leave Trap',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ObsidianGlassCard(
              onTap: () => Navigator.of(context).pop(),
              borderRadius: 20,
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: const Center(
                child: Text(
                  'Back to Live Turf',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
