import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/features/classic_pad/presentation/pad_grid.dart';
import 'package:unicode_master_library/shared/widgets/fast_scroll_overlay.dart';

void main() {
  Widget buildHarness({
    required ScrollController controller,
    required int itemCount,
    bool alwaysShowRail = false,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 400,
          height: 500,
          child: FastScrollOverlay(
            controller: controller,
            alwaysShowRail: alwaysShowRail,
            topButtonKey: const Key('fast-top'),
            bottomButtonKey: const Key('fast-bottom'),
            sliderKey: const Key('fast-slider'),
            floatingDownKey: const Key('fast-down-fab'),
            child: ListView.builder(
              controller: controller,
              itemExtent: 50,
              itemCount: itemCount,
              itemBuilder: (_, index) => ListTile(title: Text('Item $index')),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('floating down arrow scrolls to bottom and hides at end',
      (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildHarness(controller: controller, itemCount: 80));
    await tester.pumpAndSettle();

    expect(controller.offset, 0);
    // Visible at top.
    final fabOpacityBefore = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.byKey(const Key('fast-down-fab')),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(fabOpacityBefore.opacity, 1.0);

    await tester.tap(find.byKey(const Key('fast-down-fab')));
    await tester.pumpAndSettle();

    expect(controller.offset, controller.position.maxScrollExtent);

    final fabOpacityAfter = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.byKey(const Key('fast-down-fab')),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(fabOpacityAfter.opacity, 0.0);

    // Jump back to top using the rail arrow.
    await tester.tap(find.byKey(const Key('fast-top')));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
  });

  testWidgets('vertical slider jumps accurately across long list',
      (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildHarness(controller: controller, itemCount: 80));
    await tester.pumpAndSettle();

    final slider = find.byKey(const Key('fast-slider'));
    final rect = tester.getRect(slider);

    // Tap near the middle of the vertical slider track.
    await tester.tapAt(Offset(rect.center.dx, rect.center.dy));
    await tester.pump();

    final max = controller.position.maxScrollExtent;
    expect(controller.offset, closeTo(max * 0.5, max * 0.08));

    // Drag down to the bottom.
    await tester.dragFrom(
      Offset(rect.center.dx, rect.center.dy),
      Offset(0, rect.height * 0.6),
    );
    await tester.pump();
    expect(controller.offset, closeTo(max, 2.0));
  });

  testWidgets('hides overlay controls when content is not scrollable',
      (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildHarness(controller: controller, itemCount: 3));
    await tester.pumpAndSettle();

    final fabOpacity = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.byKey(const Key('fast-down-fab')),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(fabOpacity.opacity, 0.0);

    final railOpacity = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.byKey(const Key('fast-slider')),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(railOpacity.opacity, 0.0);
  });

  testWidgets('PadGrid integrates FastScrollOverlay with internal controller',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 400,
            child: PadGrid(
              itemCount: 200,
              itemAt: (i) => String.fromCharCode(0x0041 + (i % 26)),
              columns: 4,
              listMode: false,
              onInsert: (_) {},
              onDetail: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FastScrollOverlay), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
