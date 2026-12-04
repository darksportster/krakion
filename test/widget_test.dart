import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krakion_flutter/controllers/game_controller.dart';
import 'package:krakion_flutter/main.dart';
import 'package:krakion_flutter/services/api_client.dart';
import 'package:krakion_flutter/services/sound_service.dart';
import 'package:krakion_flutter/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('KrakionApp renders intro screen and opens menu', (tester) async {
    SharedPreferences.setMockInitialValues({'ok:tutorial': true});
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);
    final api = KrakionApiClient(
      getPlayerId: () async => storage.getPlayerId(),
      setPlayerId: storage.setPlayerId,
    );
    final sound = SoundService()..muted = true;
    final controller = GameController(
      storage: storage,
      api: api,
      sound: sound,
    );

    await tester.pumpWidget(KrakionApp(controller: controller, showSplash: false));
    await tester.pump();

    expect(find.text('KRAKION'), findsOneWidget);
    expect(find.text('▼ BEGIN DESCENT ▼'), findsOneWidget);
    expect(find.text('Daily dive'), findsOneWidget);
    expect(find.text('∞ Unlimited'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pump();

    expect(find.text('MENU'), findsOneWidget);
    expect(find.text('Statistics'), findsOneWidget);
    expect(find.text('Achievements'), findsOneWidget);

    await tester.tap(find.text('DEEP PASS · \$9.99/WK'));
    await tester.pump();
    expect(find.text('KRAKION · DEEP PASS'), findsOneWidget);
    expect(find.text('SUBSCRIBE · \$9.99/WEEK'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    controller.dispose();
  });
}
