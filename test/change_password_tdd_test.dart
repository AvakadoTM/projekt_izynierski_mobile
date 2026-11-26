import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:projekt_izynierski/Pages/Student/SettingsScreen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel secureStorageChannel =
  MethodChannel('plugins.it_nomads.com/flutter_secure_storage');

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'isDarkMode': false,
      'isLocationEnabled': true,
      'isPushEnabled': true,
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (MethodCall call) async {
      if (call.method == 'read' && call.arguments['key'] == 'auth_token') {
        return 'test_sanctum_token';
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, null);
  });

  group('TDD: Zmiana hasła w SettingsScreen', () {
    testWidgets('1. Wyświetla opcję "Zmiana hasła" i otwiera formularz po kliknięciu',
            (WidgetTester tester) async {
          await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
          await tester.pumpAndSettle();

          expect(find.text('Zmiana hasła'), findsOneWidget);

          await tester.tap(find.text('Zmiana hasła'));
          await tester.pumpAndSettle();

          expect(find.text('Aktualne hasło'), findsOneWidget);
          expect(find.text('Nowe hasło'), findsOneWidget);
          expect(find.text('Powtórz nowe hasło'), findsOneWidget);
          expect(find.text('Zapisz hasło'), findsOneWidget);
        });

    testWidgets('2. Waliduje puste pola oraz minimalną długość (8 znaków) bez wysyłania żądania',
            (WidgetTester tester) async {
          bool requestSent = false;
          final mockClient = MockClient((request) async {
            requestSent = true;
            return http.Response('', 200);
          });

          await http.runWithClient(() async {
            await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
            await tester.pumpAndSettle();

            await tester.tap(find.text('Zmiana hasła'));
            await tester.pumpAndSettle();

            // Próba zapisu z pustymi polami
            await tester.tap(find.text('Zapisz hasło'));
            await tester.pump();

            expect(find.text('Wypełnij wszystkie pola'), findsOneWidget);
            expect(requestSent, isFalse);

            // Wpisanie hasła krótszego niż 8 znaków
            await tester.enterText(
                find.widgetWithText(TextField, 'Aktualne hasło'), 'stareHaslo123');
            await tester.enterText(
                find.widgetWithText(TextField, 'Nowe hasło'), 'krotkie');
            await tester.enterText(
                find.widgetWithText(TextField, 'Powtórz nowe hasło'), 'krotkie');

            await tester.tap(find.text('Zapisz hasło'));
            await tester.pump();

            expect(find.text('Nowe hasło musi mieć co najmniej 8 znaków'), findsOneWidget);
            expect(requestSent, isFalse);
          }, () => mockClient);
        });

    testWidgets('3. Waliduje zgodność nowego hasła i potwierdzenia',
            (WidgetTester tester) async {
          bool requestSent = false;
          final mockClient = MockClient((request) async {
            requestSent = true;
            return http.Response('', 200);
          });

          await http.runWithClient(() async {
            await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
            await tester.pumpAndSettle();

            await tester.tap(find.text('Zmiana hasła'));
            await tester.pumpAndSettle();

            await tester.enterText(
                find.widgetWithText(TextField, 'Aktualne hasło'), 'stareHaslo123');
            await tester.enterText(
                find.widgetWithText(TextField, 'Nowe hasło'), 'noweHaslo123');
            await tester.enterText(
                find.widgetWithText(TextField, 'Powtórz nowe hasło'), 'inneHaslo123');

            await tester.tap(find.text('Zapisz hasło'));
            await tester.pump();

            expect(find.text('Nowe hasła nie są identyczne'), findsOneWidget);
            expect(requestSent, isFalse);
          }, () => mockClient);
        });

    testWidgets('4. Wysyła poprawne dane na /ustawienia/haslo i wyświetla komunikat sukcesu',
            (WidgetTester tester) async {
          Map<String, dynamic>? capturedBody;
          String? capturedPath;

          final mockClient = MockClient((request) async {
            capturedPath = request.url.path;
            capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({'status': 'Hasło zostało zmienione.'}),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          });

          await http.runWithClient(() async {
            await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
            await tester.pumpAndSettle();

            await tester.tap(find.text('Zmiana hasła'));
            await tester.pumpAndSettle();

            await tester.enterText(
                find.widgetWithText(TextField, 'Aktualne hasło'), 'stareHaslo123');
            await tester.enterText(
                find.widgetWithText(TextField, 'Nowe hasło'), 'noweSuperHaslo123');
            await tester.enterText(
                find.widgetWithText(TextField, 'Powtórz nowe hasło'), 'noweSuperHaslo123');

            await tester.tap(find.text('Zapisz hasło'));
            await tester.pumpAndSettle();

            expect(capturedPath, endsWith('/ustawienia/haslo'));
            expect(capturedBody, isNotNull);
            expect(capturedBody!['current_password'], 'stareHaslo123');
            expect(capturedBody!['new_password'], 'noweSuperHaslo123');
            expect(capturedBody!['new_password_confirmation'], 'noweSuperHaslo123');

            // Formularz powinien się zamknąć, a na ekranie pojawia się SnackBar
            expect(find.text('Zapisz hasło'), findsNothing);
            expect(find.text('Hasło zostało zmienione.'), findsOneWidget);
          }, () => mockClient);
        });

    testWidgets('5. Obsługuje błąd walidacji 422 z serwera (np. błędne aktualne hasło)',
            (WidgetTester tester) async {
          final mockClient = MockClient((request) async {
            return http.Response(
              jsonEncode({
                'message': 'Podane aktualne hasło jest nieprawidłowe.',
                'errors': {
                  'current_password': ['Podane aktualne hasło jest nieprawidłowe.']
                }
              }),
              422,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          });

          await http.runWithClient(() async {
            await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
            await tester.pumpAndSettle();

            await tester.tap(find.text('Zmiana hasła'));
            await tester.pumpAndSettle();

            await tester.enterText(
                find.widgetWithText(TextField, 'Aktualne hasło'), 'zleHaslo123');
            await tester.enterText(
                find.widgetWithText(TextField, 'Nowe hasło'), 'noweSuperHaslo123');
            await tester.enterText(
                find.widgetWithText(TextField, 'Powtórz nowe hasło'), 'noweSuperHaslo123');

            await tester.tap(find.text('Zapisz hasło'));
            await tester.pumpAndSettle();

            // Modal pozostaje otwarty i wyświetla komunikat błędu z serwera
            expect(find.text('Zapisz hasło'), findsOneWidget);
            expect(find.text('Podane aktualne hasło jest nieprawidłowe.'), findsOneWidget);
          }, () => mockClient);
        });
  });
}