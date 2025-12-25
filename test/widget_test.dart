import 'package:flutter_test/flutter_test.dart';
import 'package:fish_flow/main.dart';
import 'package:fish_flow/game/managers/level_manager.dart';

void main() {
  testWidgets('Laser Escape app smoke test', (WidgetTester tester) async {
    LevelManager().initialize();
    await tester.pumpWidget(const LaserEscapeApp());
    expect(find.text('LASER'), findsOneWidget);
    expect(find.text('ESCAPE'), findsOneWidget);
  });
}
