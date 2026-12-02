import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rezept_schatz/state/app_state.dart';
import 'package:rezept_schatz/widgets/feedback_report_dialog.dart';

void main() {
  group('FeedbackReportDialog', () {
    testWidgets(
      'opens dialog, switches between Erweiterung and Fehler, validates fields, and copies formatted report',
      (WidgetTester tester) async {
        String? copiedClipboardText;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            copiedClipboardText = args['text'] as String?;
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        final controller = RezeptSchatzController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showFeedbackReportDialog(context, controller),
                  child: const Text('Open Feedback'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Feedback'));
        await tester.pumpAndSettle();

        expect(find.text('Erweiterung / Fehler melden'), findsOneWidget);
        expect(find.text('Erweiterung'), findsOneWidget);
        expect(find.text('Fehler'), findsOneWidget);
        expect(find.text('Direkt senden'), findsOneWidget);
        expect(find.text('E-Mail-App'), findsOneWidget);
        expect(find.text('GitHub Issue'), findsOneWidget);

        // Trigger validation with empty fields
        await tester.ensureVisible(find.text('Kopieren'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kopieren'));
        await tester.pumpAndSettle();
        expect(find.text('Bitte einen kurzen Titel eingeben.'), findsOneWidget);
        expect(
          find.text('Bitte eine kurze Beschreibung eingeben.'),
          findsOneWidget,
        );

        // Switch to Fehler, fill title & description, copy report
        await tester.ensureVisible(find.text('Fehler'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Fehler'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'Foto lädt langsam',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'Beim Öffnen der Detailansicht dauert das Foto sehr lange.',
        );
        await tester.ensureVisible(find.text('Kopieren'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kopieren'));
        await tester.pumpAndSettle();

        expect(copiedClipboardText, isNotNull);
        expect(copiedClipboardText, contains('[Fehler]'));
        expect(copiedClipboardText, contains('Foto lädt langsam'));
        expect(copiedClipboardText, contains('App: Rezeptschatz v1.2.3'));
        expect(
          find.text('Meldung wurde in die Zwischenablage kopiert.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders without overflow on compact 360px smartphone with Enkel-Modus text scaling',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final controller = RezeptSchatzController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 780),
                textScaler: TextScaler.linear(1.14),
              ),
              child: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () =>
                        showFeedbackReportDialog(context, controller),
                    child: const Text('Open Feedback'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Feedback'));
        await tester.pumpAndSettle();

        expect(find.text('Erweiterung / Fehler melden'), findsOneWidget);
        expect(find.text('Allgemein'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
