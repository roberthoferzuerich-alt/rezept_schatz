import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rezept_schatz/screens/server_login_screen.dart';
import 'package:rezept_schatz/state/app_state.dart';
import 'package:rezept_schatz/widgets/database_sync_dialog.dart';

void main() {
  group('DatabaseSyncDialog & ServerLoginScreen', () {
    testWidgets(
      'DatabaseSyncDialog hides Laragon Lokal (Dev) and shows Server-URL, E-Mail & Passwort',
      (WidgetTester tester) async {
        final controller = RezeptSchatzController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showDatabaseSyncDialog(context, controller),
                  child: const Text('Open Sync'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Sync'));
        await tester.pumpAndSettle();

        expect(find.text('Rezepte aus Datenbank aktualisieren'), findsOneWidget);
        expect(find.text('Laragon Lokal (Dev)'), findsNothing);
        expect(find.text('Raspberry Pi (pironman)'), findsNothing);
        expect(
          find.text('Server-URL (z. B. https://rhz.internet-box.ch:8449)'),
          findsOneWidget,
        );
        expect(find.text('Benutzer E-Mail'), findsOneWidget);
        expect(find.text('Passwort'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ServerLoginScreen renders Server-URL, Benutzer, Passwort and validates empty inputs',
      (WidgetTester tester) async {
        final controller = RezeptSchatzController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: ServerLoginScreen(controller: controller),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Server-Anmeldung'), findsOneWidget);
        expect(find.text('Server-URL'), findsOneWidget);
        expect(find.text('Benutzer (E-Mail)'), findsOneWidget);
        expect(find.text('Passwort'), findsOneWidget);
        expect(find.text('Anmelden & verbinden'), findsOneWidget);

        // Clear fields and trigger validation
        await tester.enterText(find.byType(TextFormField).at(0), '');
        await tester.enterText(find.byType(TextFormField).at(1), '');
        await tester.tap(find.text('Anmelden & verbinden'));
        await tester.pumpAndSettle();

        expect(find.text('Bitte Server-URL eingeben.'), findsOneWidget);
        expect(find.text('Bitte Benutzer (E-Mail) eingeben.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
