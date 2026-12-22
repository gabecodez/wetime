import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wetime/board.dart';
import 'package:wetime/main.dart';
import 'package:wetime/store.dart';

void main() {
  testWidgets('share and end a timed status from Today', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var now = DateTime(2026, 12, 22, 17);
    final store = DemoStore(clock: () => now);
    addTearDown(store.dispose);
    await tester.pumpWidget(
      WeTimeApp(
        home: BoardScreen(store: store, clock: () => now),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Maya Chen'), findsOneWidget);
    await tester.tap(find.text('I’m free'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '☕  Coffee'));
    await tester.tap(find.text('30 min'));
    await tester.tap(find.text('Share availability'));
    await tester.pumpAndSettle();
    expect(find.text('You’re free!'), findsOneWidget);
    expect(find.text('Coffee  ·  30m left'), findsOneWidget);

    await tester.tap(find.byTooltip('End availability'));
    await tester.pumpAndSettle();
    expect(find.text('I’m free'), findsOneWidget);

    await store.mutate('setAvailability', {'activity': 'walk', 'minutes': 30});
    await tester.pumpAndSettle();
    expect(find.text('You’re free!'), findsOneWidget);
    now = now.add(const Duration(minutes: 31));
    await tester.pump(const Duration(seconds: 16));
    expect(find.text('I’m free'), findsOneWidget);
  });

  testWidgets('accept an incoming request from Friends', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DemoStore();
    addTearDown(store.dispose);
    await tester.pumpWidget(WeTimeApp(home: BoardScreen(store: store)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    expect(find.text('Wants to connect'), findsOneWidget);
    await tester.tap(find.byTooltip('Accept Sam Okafor'));
    await tester.pumpAndSettle();
    expect(find.text('Wants to connect'), findsNothing);
    expect(find.text('Sam Okafor'), findsOneWidget);
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('Sam Okafor'), findsOneWidget);
    expect(find.text('No active status'), findsOneWidget);
  });
}
