import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wetime/main.dart';

const _channel = MethodChannel('dev.fluttercommunity.plus/share');
const _url = 'https://gabecodez.github.io/wetime/';

Future<void> _showDemo(WidgetTester tester) async {
  tester.view.physicalSize = const Size(320, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const WeTimeApp(home: DemoHome()));
  await tester.pumpAndSettle();
}

void _disableSharing(WidgetTester tester) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
    call,
  ) async {
    throw PlatformException(code: 'share-unavailable');
  });
}

void main() {
  testWidgets('Today and Friends share only public app copy, even on cancel', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      calls.add(call);
      return calls.length == 1 ? 'messages' : '';
    });

    await _showDemo(tester);
    await tester.tap(find.byTooltip('Share WeTime'));
    await tester.pumpAndSettle();
    expect(find.text('I’m free'), findsOneWidget);
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(calls, hasLength(2));
    for (final call in calls) {
      expect(call.method, 'share');
      expect(call.arguments, {
        'title': 'Share WeTime',
        'text':
            'Let’s try WeTime so we can see when we’re both free to hang out!\n$_url',
      });
    }
    expect(find.text('8E2A-6CF9-1B73'), findsOneWidget);
    expect(find.text('Wants to connect'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('without native sharing, copy the public link on request', (
    tester,
  ) async {
    String? copied;
    _disableSharing(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') copied = call.arguments['text'];
        return null;
      },
    );
    await _showDemo(tester);
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(copied, isNull);
    expect(find.byType(SelectableText), findsOneWidget);
    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
    expect(copied, _url);
    expect(find.text('WeTime link copied.'), findsOneWidget);
  });

  testWidgets('denied clipboard access leaves the link selectable', (
    tester,
  ) async {
    _disableSharing(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          throw PlatformException(code: 'denied');
        }
        return null;
      },
    );
    await _showDemo(tester);
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
    expect(find.textContaining('copy it manually'), findsOneWidget);
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      _url,
    );
    expect(find.text('WeTime link copied.'), findsNothing);
  });
}
