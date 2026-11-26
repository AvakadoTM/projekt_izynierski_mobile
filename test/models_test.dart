import 'package:flutter_test/flutter_test.dart';
import 'package:projekt_izynierski/DataModels/budynek_mapy.dart';
import 'package:projekt_izynierski/DataModels/komunikat_model.dart';
import 'package:projekt_izynierski/DataModels/podanie_model.dart';
import 'package:projekt_izynierski/DataModels/zadanie_details_model.dart';

void main() {
  group('BudynekMapy tests', () {
    test('Poprawnie parsuje współrzędne, dane budynku i numer sali', () {
      final json = {
        'id': '3',
        'nazwa': 'Wydział Elektrotechniki i Informatyki',
        'ulica': 'Nadbystrzycka',
        'nrBudynku': '38A',
        'szerokosc': '51.2354',
        'dlugosc': 22.5489,
        'numerSali': '101A',
      };

      final budynek = BudynekMapy.fromJson(json);

      expect(budynek.id, 3);
      expect(budynek.nazwa, 'Wydział Elektrotechniki i Informatyki');
      expect(budynek.ulica, 'Nadbystrzycka');
      expect(budynek.nrBudynku, '38A');
      expect(budynek.szerokosc, 51.2354);
      expect(budynek.dlugosc, 22.5489);
      expect(budynek.numerySal, ['101A']);
      expect(budynek.adres, 'Nadbystrzycka 38A');
    });

    test('Zwraca pustą listę sal gdy numerSali jest null i poprawnie formatuje adres', () {
      final json = {
        'id': 1,
        'nazwa': 'Rektorat',
        'ulica': 'Nadbystrzycka',
        'nrBudynku': '',
        'szerokosc': 51.236,
        'dlugosc': 22.549,
        'numerSali': null,
      };

      final budynek = BudynekMapy.fromJson(json);

      expect(budynek.numerySal, isEmpty);
      expect(budynek.adres, 'Nadbystrzycka');
    });
  });

  group('KomunikatModel & AnkietaModel tests', () {
    test('Poprawnie parsuje KomunikatModel z typami int i bool', () {
      final json = {
        'idKomunikat': 12,
        'temat': 'Godziny rektorskie',
        'tresc': 'W piątek zajęcia są odwołane.',
        'czyOgloszenie': 1,
        'data': '2026-11-25',
      };

      final model = KomunikatModel.fromJson(json);

      expect(model.idKomunikat, 12);
      expect(model.temat, 'Godziny rektorskie');
      expect(model.tresc, 'W piątek zajęcia są odwołane.');
      expect(model.czyOgloszenie, true);
      expect(model.data, '2026-11-25');
    });

    test('KomunikatModel ustawia wartości domyślne i obsługuje alternatywne pola daty', () {
      final json = {
        'idKomunikat': '99',
        'czyOgloszenie': false,
        'created_at': '2026-11-20 12:00:00',
      };

      final model = KomunikatModel.fromJson(json);

      expect(model.idKomunikat, 99);
      expect(model.temat, 'Brak tematu');
      expect(model.tresc, '');
      expect(model.czyOgloszenie, false);
      expect(model.data, '2026-11-20 12:00:00');
    });

    test('AnkietaModel parsuje alternatywne klucze JSON i wartości domyślne', () {
      final fullModel = AnkietaModel.fromJson({
        'idAnkieta': '45',
        'temat': 'Ocena systemu uczelnianego 45',
        'tresc': 'Ankieta dotycząca jakości działania systemu.',
        'url': 'https://example.test/ankiety/10045',
      });

      expect(fullModel.idAnkieta, 45);
      expect(fullModel.tytul, 'Ocena systemu uczelnianego 45');
      expect(fullModel.opis, 'Ankieta dotycząca jakości działania systemu.');
      expect(fullModel.link, 'https://example.test/ankiety/10045');

      final emptyModel = AnkietaModel.fromJson({});
      expect(emptyModel.idAnkieta, 0);
      expect(emptyModel.tytul, 'Ankieta');
      expect(emptyModel.opis, '');
      expect(emptyModel.link, isNull);
    });
  });

  group('PodanieModel & PodaniePlikModel tests', () {
    test('Poprawnie parsuje pełne podanie z odpowiedzią dziekanatu', () {
      final json = {
        'idPodanie': '17',
        'temat': 'Wniosek o stypendium rektora',
        'tresc': 'Proszę o przyznanie stypendium na semestr zimowy.',
        'data': '2026-10-15',
        'status': 'Zatwierdzone',
        'odpowiedz': 'Wniosek rozpatrzony pozytywnie.',
      };

      final podanie = PodanieModel.fromJson(json);

      expect(podanie.idPodanie, 17);
      expect(podanie.temat, 'Wniosek o stypendium rektora');
      expect(podanie.tresc, 'Proszę o przyznanie stypendium na semestr zimowy.');
      expect(podanie.data, '2026-10-15');
      expect(podanie.status, 'Zatwierdzone');
      expect(podanie.odpowiedz, 'Wniosek rozpatrzony pozytywnie.');
    });

    test('PodaniePlikModel poprawnie wyciąga nazwę pliku ze ścieżki', () {
      final json = {
        'idPlik': '8',
        'nazwa': 'podania/zalacznik_100001.pdf',
        'typ': 'application/pdf',
      };

      final plik = PodaniePlikModel.fromJson(json);

      expect(plik.idPlik, 8);
      expect(plik.nazwa, 'podania/zalacznik_100001.pdf');
      expect(plik.typ, 'application/pdf');
      expect(plik.fileName, 'zalacznik_100001.pdf');
    });
  });

  group('PlikModel, OcenaModel & ZadanieDetailsModel tests', () {
    test('PlikModel parsuje rozmiar i zwraca krótką nazwę pliku (fileName)', () {
      final json = {
        'idPlik': '24',
        'nazwa': 'zadania/projekt_bazy_danych.zip',
        'typ': 'application/zip',
        'rozmiar': '204800',
      };

      final plik = PlikModel.fromJson(json);

      expect(plik.idPlik, 24);
      expect(plik.fileName, 'projekt_bazy_danych.zip');
      expect(plik.typ, 'application/zip');
      expect(plik.rozmiar, 204800);
    });

    test('OcenaModel parsuje ocenę i opcjonalny komentarz', () {
      final json = {
        'idOcena': 5,
        'skalaOceny': 'Bardzo dobry',
        'komentarz': 'Świetnie zaprojektowany schemat ER.',
      };

      final ocena = OcenaModel.fromJson(json);

      expect(ocena.idOcena, 5);
      expect(ocena.skalaOceny, 'Bardzo dobry');
      expect(ocena.komentarz, 'Świetnie zaprojektowany schemat ER.');
    });

    test('ZadanieDetailsModel parsuje zagnieżdżone zadanie, pivot, pliki oraz ocenę', () {
      final json = {
        'zadanie': {
          'idZadanie': 10,
          'nazwaZadania': 'Projektowanie bazy',
          'tresc': 'Przygotować diagram ERD oraz skrypt DDL.',
          'TerminOddania': '2026-06-15 23:59:00',
          'pivot': {
            'status': 'Ocenione',
          },
        },
        'pliki': [
          {
            'idPlik': 101,
            'nazwa': 'zadania/erd_diagram.png',
            'typ': 'image/png',
            'rozmiar': 54321,
          },
          {
            'idPlik': 102,
            'nazwa': 'zadania/skrypt.sql',
            'typ': 'application/sql',
            'rozmiar': 4096,
          },
        ],
        'ocena': {
          'idOcena': 33,
          'skalaOceny': 'Dobry plus',
          'komentarz': 'Drobne uwagi do indeksów.',
        },
      };

      final details = ZadanieDetailsModel.fromJson(json);

      expect(details.idZadanie, 10);
      expect(details.nazwaZadania, 'Projektowanie bazy');
      expect(details.tresc, 'Przygotować diagram ERD oraz skrypt DDL.');
      expect(details.terminOddania, '2026-06-15 23:59:00');
      expect(details.status, 'Ocenione');
      expect(details.pliki.length, 2);
      expect(details.pliki[0].fileName, 'erd_diagram.png');
      expect(details.pliki[1].fileName, 'skrypt.sql');
      expect(details.ocena, isNotNull);
      expect(details.ocena!.skalaOceny, 'Dobry plus');
    });

    test('ZadanieDetailsModel obsługuje brak plików, oceny oraz statusu pivot', () {
      final json = {
        'zadanie': {
          'idZadanie': '11',
          'nazwaZadania': 'Implementacja API',
        },
        'pliki': null,
        'ocena': null,
      };

      final details = ZadanieDetailsModel.fromJson(json);

      expect(details.idZadanie, 11);
      expect(details.nazwaZadania, 'Implementacja API');
      expect(details.tresc, 'Brak opisu');
      expect(details.status, 'Nie wysłano');
      expect(details.pliki, isEmpty);
      expect(details.ocena, isNull);
    });
  });
}