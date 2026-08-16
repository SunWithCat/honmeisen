import 'package:flutter_test/flutter_test.dart';
import 'package:honmeisen/ui/widgets/typewriter.dart';

void main() {
  testWidgets('逐字打出，可立即补全，空文本立即完成', (tester) async {
    var doneCount = 0;
    final controller = TypewriterController(
      interval: const Duration(milliseconds: 22),
      onDone: () => doneCount++,
    );
    addTearDown(controller.dispose);

    controller.start('abc');
    expect(controller.shown, '');
    await tester.pump(const Duration(milliseconds: 23));
    expect(controller.shown, 'a');
    await tester.pump(const Duration(milliseconds: 22));
    expect(controller.shown, 'ab');

    controller.completeNow();
    expect(controller.shown, 'abc');
    expect(controller.isComplete, isTrue);
    expect(doneCount, 1);

    controller.start('');
    expect(controller.isComplete, isTrue);
    expect(doneCount, 2);
  });
}
