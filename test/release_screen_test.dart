import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rezept_schatz/features/releases/screens/release_screen.dart';
import 'package:rezept_schatz/main.dart';
import 'package:rezept_schatz/state/app_state.dart';

String _readPubspecVersion() {
  final content = File('pubspec.yaml').readAsStringSync();
  final match = RegExp(
    r'^version:\s*(\d+\.\d+\.\d+)(?:\+\d+)?\s*$',
    multiLine: true,
  ).firstMatch(content);
  expect(match, isNotNull, reason: 'pubspec.yaml must contain a valid version');
  return match!.group(1)!;
}

void main() {
  group('Release-Daten & ReleaseScreen', () {
    test(
      'assets/md/releases.json parses cleanly and latest entry matches pubspec.yaml',
      () {
        final pubspecVersion = _readPubspecVersion();
        final rawJson = File('assets/md/releases.json').readAsStringSync();
        final entries = ReleaseEntry.parseList(rawJson);

        expect(entries, isNotEmpty);
        expect(entries.first.version, pubspecVersion);
        expect(entries.first.title, isNotEmpty);
        expect(entries.first.changes, isNotEmpty);
      },
    );

    testWidgets(
      'ReleaseScreen renders title, Aktuell badge and current version',
      (WidgetTester tester) async {
        final pubspecVersion = _readPubspecVersion();

        await tester.pumpWidget(
          const MaterialApp(
            home: ReleaseScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Releases & Neuerungen'), findsOneWidget);
        expect(find.text('Aktuell'), findsOneWidget);
        expect(find.text('v$pubspecVersion'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Direct route /releases opens ReleaseScreen with HomeScreen underneath',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final pubspecVersion = _readPubspecVersion();
        final controller = RezeptSchatzController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          RezeptSchatzApp(
            controller: controller,
            initialRoute: '/releases',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Releases & Neuerungen'), findsOneWidget);
        expect(find.text('Aktuell'), findsOneWidget);
        expect(find.text('v$pubspecVersion'), findsWidgets);

        // Back button returns to HomeScreen
        final backButton = find.byTooltip('Back');
        expect(backButton, findsOneWidget);
        await tester.tap(backButton);
        await tester.pumpAndSettle();

        expect(find.text('Rezeptschatz'), findsOneWidget);
        expect(find.text('Releases & Neuerungen'), findsNothing);
      },
    );

    testWidgets(
      'Query parameter ?view=releases opens ReleaseScreen directly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final controller = RezeptSchatzController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          RezeptSchatzApp(
            controller: controller,
            initialRoute: '/?view=releases',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Releases & Neuerungen'), findsOneWidget);
        expect(find.text('Aktuell'), findsOneWidget);
      },
    );
  });
}
