import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:honmeisen/domain/demo_script.dart';
import 'package:honmeisen/ui/player/adv_player.dart';

void main() {
  testWidgets('假剧本能点完并选出选项', (tester) async {
    String? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: AdvPlayer(
          script: DemoScript.rainAfter(),
          onChoice: (option) => chosen = option.id,
        ),
      ),
    );

    await tester.tap(find.byType(AdvPlayer));
    await tester.pump();
    await tester.tap(find.byType(AdvPlayer));
    await tester.pump();
    await tester.tap(find.byType(AdvPlayer));
    await tester.pump();
    await tester.tap(find.byType(AdvPlayer));
    await tester.pump();

    expect(find.textContaining('BGM'), findsNothing);
    expect(find.text('再画一小时'), findsOneWidget);
    await tester.tap(find.text('再画一小时'));
    await tester.pumpAndSettle();
    expect(chosen, 'continue');
  });
}
