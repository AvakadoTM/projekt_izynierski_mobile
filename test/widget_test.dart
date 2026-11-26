import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:projekt_izynierski/Pages/Login.dart';
import 'package:projekt_izynierski/Pages/Student/Home.dart';
import 'package:projekt_izynierski/Pages/Student/Coms.dart';
import 'package:projekt_izynierski/Pages/Prowadzacy/ProwadzacyHome.dart';
import 'package:projekt_izynierski/Pages/Prowadzacy/ProwadzacyKomunikatyScreen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel secureStorageChannel =
  MethodChannel('plugins.it_nomads.com/flutter_secure_storage');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (MethodCall call) async {
      if (call.method == 'read') {
        if (call.arguments['key'] == 'auth_token') return 'fake_test_token';
        if (call.arguments['key'] == 'user_role') return 'Prowadzący';
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, null);
  });

  group('Ekran logowania (Login)', () {
    testWidgets('Wyświetla komunikat błędu przy próbie logowania z pustymi polami',
            (WidgetTester tester) async {
          await tester.pumpWidget(
            const MaterialApp(home: Login()),
          );

          expect(find.text('Logowanie do systemu'), findsOneWidget);
          expect(find.text('Zaloguj się'), findsOneWidget);

          await tester.tap(find.text('Zaloguj się'));
          await tester.pump();

          expect(find.text('Uzupełnij wszystkie pola!'), findsOneWidget);
        });

    testWidgets('Przełącza widoczność hasła po kliknięciu ikony oka',
            (WidgetTester tester) async {
          await tester.pumpWidget(
            const MaterialApp(home: Login()),
          );

          expect(find.byIcon(Icons.visibility_off), findsOneWidget);

          await tester.tap(find.byIcon(Icons.visibility_off));
          await tester.pump();

          expect(find.byIcon(Icons.visibility), findsOneWidget);
        });
  });

  group('Ekrany główne (Home i ProwadzacyHome)', () {
    testWidgets('Home studenta wyświetla wszystkie 6 modułów',
            (WidgetTester tester) async {
          await tester.pumpWidget(
            const MaterialApp(home: Home()),
          );

          expect(find.text('Moja Uczelnia'), findsOneWidget);
          expect(find.text('Moje oceny'), findsOneWidget);
          expect(find.text('Moje finansy'), findsOneWidget);
          expect(find.text('Komunikaty'), findsOneWidget);
          expect(find.text('EPodanie'), findsOneWidget);
          expect(find.text('Konsultacje'), findsOneWidget);
          expect(find.text('Moje kursy'), findsOneWidget);
        });

    testWidgets('ProwadzacyHome wyświetla panel prowadzącego i wszystkie moduły',
            (WidgetTester tester) async {
          await tester.pumpWidget(
            const MaterialApp(home: ProwadzacyHome()),
          );

          expect(find.text('Panel prowadzącego'), findsOneWidget);
          expect(find.text('Moje kursy'), findsOneWidget);
          expect(find.text('Wystawienie ocen'), findsOneWidget);
          expect(find.text('Konsultacje'), findsOneWidget);
          expect(find.text('Rezerwacje sal'), findsOneWidget);
          expect(find.text('Komunikaty'), findsOneWidget);
          expect(find.text('Ogłoszenia i ankiety'), findsOneWidget);
        });
  });

  group('Ekran wysyłania komunikatów (ProwadzacyKomunikatyScreen)', () {
    testWidgets('Przełącza z listy rozwijanej na pole wpisania indeksu dla Student',
            (WidgetTester tester) async {
          final mockClient = MockClient((request) async {
            return http.Response(
              jsonEncode({
                'kierunki': [
                  {'idKierunek': 1, 'nazwa': 'Informatyka'}
                ],
                'kursy': [
                  {'idkurs': 10, 'nazwa': 'Bazy Danych', 'kod': 'BD0016'}
                ],
                'grupy': [
                  {'idGrupaStudenta': 5, 'nazwa': 'INF-LAB-1', 'typGrupy': 'Laboratoryjna'}
                ],
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          });

          await http.runWithClient(() async {
            await tester.pumpWidget(
              const MaterialApp(home: ProwadzacyKomunikatyScreen()),
            );
            await tester.pumpAndSettle();


            expect(find.text('Wybierz kierunek'), findsOneWidget);
            expect(find.text('Numer indeksu studenta'), findsNothing);


            await tester.tap(find.text('Student'));
            await tester.pumpAndSettle();


            expect(find.text('Numer indeksu studenta'), findsOneWidget);
            expect(find.text('Wybierz kierunek'), findsNothing);
          }, () => mockClient);
        });
  });

  group('Ekran wiadomości i ankiet (Coms)', () {
    testWidgets('Renderuje 3 zakładki i wyświetla pobrane dane z API',
            (WidgetTester tester) async {
          final mockClient = MockClient((request) async {
            if (request.url.path.endsWith('/powiadomienia')) {
              return http.Response(
                jsonEncode({
                  'powiadomienia': [
                    {
                      'idKomunikat': 1,
                      'temat': 'Wystawienie oceny',
                      'tresc': 'Otrzymałeś ocenę Bardzo dobry z Bazy Danych.',
                      'czyOgloszenie': 0,
                    }
                  ]
                }),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }
            return http.Response(
              jsonEncode({
                'ogloszenia': [
                  {
                    'idKomunikat': 2,
                    'temat': 'Godziny rektorskie',
                    'tresc': 'Dzień wolny od zajęć.',
                    'czyOgloszenie': 1,
                  }
                ],
                'ankiety': [
                  {
                    'idAnkieta': 45,
                    'tytul': 'Ocena systemu uczelnianego 45',
                    'opis': 'Podziel się opinią o systemie.',
                  }
                ]
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          });

          await http.runWithClient(() async {
            await tester.pumpWidget(
              const MaterialApp(home: Coms()),
            );
            await tester.pumpAndSettle();

            expect(find.text('Powiadomienia'), findsOneWidget);
            expect(find.text('Ogłoszenia'), findsOneWidget);
            expect(find.text('Ankiety'), findsOneWidget);

            expect(find.text('Wystawienie oceny'), findsOneWidget);

            await tester.tap(find.text('Ogłoszenia'));
            await tester.pumpAndSettle();
            expect(find.text('Godziny rektorskie'), findsOneWidget);

            await tester.tap(find.text('Ankiety'));
            await tester.pumpAndSettle();
            expect(find.text('Ocena systemu uczelnianego 45'), findsOneWidget);
          }, () => mockClient);
        });
  });
}