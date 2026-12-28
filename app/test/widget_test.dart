import 'package:area_king/main.dart';
import 'package:area_king/models/game_models.dart';
import 'package:area_king/services/area_king_controller.dart';
import 'package:area_king/services/game_rules_service.dart';
import 'package:area_king/services/geohash_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GeohashService', () {
    test('encodes privacy-safe geohash_7 and rounds coordinates to 3 decimals', () {
      final gh7 = GeohashService.encode(13.0827, 80.2707, precision: 7);
      expect(gh7.length, 7);
      expect(GeohashService.roundApprox(13.08274), 13.083);
    });

    test('detects impossible GPS teleportation velocity', () {
      final now = DateTime.now();
      final spoofed = GeohashService.isImpossibleTravel(
        prevLat: 13.082,
        prevLng: 80.271,
        prevTime: now,
        nextLat: 12.971,
        nextLng: 77.594, // Bengaluru (~290 km away)
        nextTime: now.add(const Duration(minutes: 4)),
      );
      expect(spoofed, isTrue);

      final normalWalk = GeohashService.isImpossibleTravel(
        prevLat: 13.082,
        prevLng: 80.271,
        prevTime: now,
        nextLat: 13.084,
        nextLng: 80.272,
        nextTime: now.add(const Duration(minutes: 4)),
      );
      expect(normalWalk, isFalse);
    });
  });

  group('GameRulesService', () {
    test('applies Crown Shield Decay -15% every 12h with 25% floor', () {
      final base = DateTime(2026, 12, 28, 10, 0);
      expect(
        GameRulesService.computeDecayedShield(
          currentShieldPct: 100,
          lastDefendedAt: base,
          now: base.add(const Duration(hours: 25)),
        ),
        70,
      );
      expect(
        GameRulesService.computeDecayedShield(
          currentShieldPct: 100,
          lastDefendedAt: base,
          now: base.add(const Duration(days: 7)),
        ),
        25,
      );
    });

    test('reduces Ghost boss target slightly when shield decays', () {
      expect(
        GameRulesService.effectiveBossTarget(highScore: 100, shieldPct: 100),
        100,
      );
      expect(
        GameRulesService.effectiveBossTarget(highScore: 100, shieldPct: 25),
        89,
      );
    });

    test('flags Fast Tap > 180 cap, robotic auto-clickers, and mock GPS', () {
      final tooHigh = GameRulesService.validateScore(
        gameType: MicroGameType.fastTap,
        score: 195,
        durationMs: 10000,
      );
      expect(tooHigh.flagged, isTrue);

      final macro = GameRulesService.validateScore(
        gameType: MicroGameType.fastTap,
        score: 140,
        durationMs: 10000,
        tapIntervalsMs: List<int>.filled(30, 55),
      );
      expect(macro.flagged, isTrue);

      final mockGps = GameRulesService.validateScore(
        gameType: MicroGameType.compassLock,
        score: 120,
        durationMs: 12000,
        isMockLocation: true,
      );
      expect(mockGps.flagged, isTrue);

      final legit = GameRulesService.validateScore(
        gameType: MicroGameType.compassLock,
        score: 140,
        durationMs: 12000,
      );
      expect(legit.flagged, isFalse);
    });
  });

  testWidgets('AreaKingApp renders Choose Your Turf and navigates to Live AR & Progress',
      (WidgetTester tester) async {
    final controller = AreaKingController(supabaseEnabled: false);
    await tester.pumpWidget(AreaKingApp(controller: controller));

    expect(find.text('Bus Stand Road'), findsWidgets);
    expect(find.text('Start\nBattle'), findsOneWidget);

    await tester.tap(find.text('Start\nBattle'));
    await tester.pumpAndSettle();

    expect(find.text('Duel'), findsOneWidget);
    expect(find.text('Loadout'), findsOneWidget);

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();

    expect(find.text('Keep Battling!'), findsOneWidget);
  });
}
