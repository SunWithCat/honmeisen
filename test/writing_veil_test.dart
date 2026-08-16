import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:honmeisen/domain/demo_script.dart';
import 'package:honmeisen/services/nightly_loop.dart';
import 'package:honmeisen/ui/widgets/writing_veil.dart';

void main() {
  Future<void> openVeil(
    WidgetTester tester, {
    required Completer<GeneratedNight?> future,
    required ValueNotifier<GeneratedNight?> result,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () async {
                result.value = await showWritingVeil(
                  context,
                  mode: WritingVeilMode.diary,
                  future: future.future,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// 等执笔幕退出：先等白光（480ms）与 pop，再等 route 淡出后真正移除。
  Future<void> settlePop(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 520));
    await tester.pump(const Duration(milliseconds: 320));
    await tester.pump();
  }

  testWidgets('执笔幕打出独白，「先不等了」直接退出', (tester) async {
    final future = Completer<GeneratedNight?>();
    final result = ValueNotifier<GeneratedNight?>(null);
    await openVeil(tester, future: future, result: result);
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(WritingVeil), findsOneWidget);
    expect(find.textContaining('今天也收到'), findsOneWidget);
    expect(find.text('先不等了'), findsOneWidget);
    expect(find.textContaining('已执笔'), findsOneWidget);

    await tester.tap(find.text('先不等了'));
    await settlePop(tester);
    expect(result.value, isNull);
    expect(find.byType(WritingVeil), findsNothing);
  });

  testWidgets('写完会亮一下纸色再带结果退出', (tester) async {
    final future = Completer<GeneratedNight?>();
    final result = ValueNotifier<GeneratedNight?>(null);
    await openVeil(tester, future: future, result: result);

    future.complete(
      GeneratedNight(script: DemoScript.rainAfter(), usedFallback: false),
    );
    await tester.pump();
    await settlePop(tester);
    expect(find.byType(WritingVeil), findsNothing);
    expect(result.value?.script.date, DemoScript.rainAfter().date);
  });

  testWidgets('future 交回 null（吞错约定）时安静退出', (tester) async {
    final future = Completer<GeneratedNight?>();
    final result = ValueNotifier<GeneratedNight?>(null);
    await openVeil(tester, future: future, result: result);

    future.complete(null);
    await tester.pump();
    await settlePop(tester);
    expect(find.byType(WritingVeil), findsNothing);
    expect(result.value, isNull);
  });
}
