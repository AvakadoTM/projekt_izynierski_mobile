import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:projekt_izynierski/DataModels/budynek_mapy.dart';
import 'package:file_selector/file_selector.dart';
import 'package:projekt_izynierski/DataModels/zadanie_details_model.dart';
import 'package:projekt_izynierski/DataModels/podanie_model.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:projekt_izynierski/DataModels/komunikat_model.dart';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:8000/api';
  final _storage = FlutterSecureStorage();

  Future<Map<String, String>> _getHeaders() async {
    final token = await getToken();
    if (token == null) throw Exception('Token not found');
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }
  Future<void> saveUserRole(String role) async {
    await _storage.write(key: 'user_role', value: role);
  }

  Future<String?> getUserRole() async {
    return await _storage.read(key: 'user_role');
  }

  Future<void> saveToken(String token) async {
    await _storage.write(key: 'auth_token', value: token);
  }

  Future<String?> getToken() async {
    return await _storage.read(key: 'auth_token');
  }

    Future<void> logoutStorage() async {
      await _storage.delete(key: 'auth_token');
      await _storage.delete(key: 'user_role');
    }

  Future<String> Login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      await saveToken(data['token']);

      String role = data['rol']?.toString() ?? '';
      if (role.isEmpty) {
        final userData = await fetchMojeDane();
        role = userData['rol']?.toString() ?? 'Student';
      }
      await saveUserRole(role);
      return role;
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Auth error');
    }
  }

  Future<Map<String, dynamic>> fetchMojeDane() async {
    final token = await getToken();
    if (token == null) throw Exception('Token not found');

    final response = await http.get(
      Uri.parse('$baseUrl/mojedane'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended. Login again');
    } else {
      throw Exception('Data loading error');
    }
  }

  Future<void> logout() async {
    final token = await getToken();
    if (token != null) {
      await http.post(
        Uri.parse('$baseUrl/logout'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    }
    await logoutStorage();
  }


  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }


  Future<Map<String, dynamic>> fetchPlanZajec() async {
    final headers = await _getHeaders();
    final response = await http.get(
        Uri.parse('$baseUrl/planzajec'), headers: headers);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended');
    } else {
      throw Exception('Loading error: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> fetchPlanZajecForGroup(int grupaId) async {
    final headers = await _getHeaders();

    final response = await http.get(
        Uri.parse('$baseUrl/planzajec/$grupaId'), headers: headers);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended');
    } else {
      throw Exception('Loading error: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> fetchOceny() async {
    final headers = await _getHeaders();


    final response = await http.get(
        Uri.parse('$baseUrl/student/ocenykoncowe'), headers: headers);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended');
    } else {
      throw Exception('Loading error: ${response.statusCode}');
    }
  }


  Future<Map<String, dynamic>> fetchFinances() async {
    final token = await getToken();
    if (token == null) throw Exception('Token not found');

    final response = await http.get(
      Uri.parse('$baseUrl/student/mojefinanse'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Błąd ładowania danych finansowych');
    }
  }

  Future<bool> sendPodanieM(
      {required String type, required String content}) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  Future<void> sendPodanie({
    required String temat,
    required String tresc,
    required List<String> filePaths,
  }) async {
    final token = await getToken();
    if (token == null) throw Exception('Token not found');

    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/student/zlozpodanie'),
    );

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    request.fields['temat'] = temat;
    request.fields['tresc'] = tresc;

    for (var path in filePaths) {
      request.files.add(
        await http.MultipartFile.fromPath('files[]', path),
      );
    }

    var streamedResponse = await request.send();

    if (streamedResponse.statusCode != 200 && streamedResponse.statusCode != 301 && streamedResponse.statusCode != 302) {
      throw Exception('Nie udało się wysłać podania (Kod: ${streamedResponse.statusCode})');
    }
  }


  Future<List<dynamic>> fetchKonsultacje({String? searchQuery}) async {
    final headers = await _getHeaders();


    final Uri uri = Uri.parse('$baseUrl/student/konsultacje').replace(
      queryParameters: (searchQuery != null && searchQuery.isNotEmpty)
          ? {'search': searchQuery}
          : null,
    );

    final response = await http.get(uri, headers: headers);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data is List) {
        return data;
      } else if (data is Map && data.containsKey('konsultacje')) {
        return data['konsultacje'];
      } else if (data is Map && data.containsKey('consultations')) {
        return data['consultations'];
      }
      return [];
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended');
    } else {
      throw Exception('Loading error: ${response.statusCode}');
    }
  }

  Future<List<BudynekMapy>> fetchBudynki() async {
    final token = await getToken();
    if (token == null) throw Exception('Token not found');
    final response = await http.get(
      Uri.parse('$baseUrl/mapa'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Błąd serwera: ${response.statusCode}',
      );
    }

    final decoded = jsonDecode(
      utf8.decode(response.bodyBytes),
    ) as Map<String, dynamic>;

    final sale = decoded['sale'] as List<dynamic>? ?? [];

    final Map<int, BudynekMapy> budynki = {};

    for (final item in sale) {
      final json = Map<String, dynamic>.from(item as Map);

      final lat = double.tryParse(
        json['szerokosc']?.toString() ?? '',
      );
      final lon = double.tryParse(
        json['dlugosc']?.toString() ?? '',
      );

      if (lat == null || lon == null ||
          !lat.isFinite || !lon.isFinite ||
          lat < -90 || lat > 90 ||
          lon < -180 || lon > 180) {
        continue;
      }

      final building = BudynekMapy.fromJson(json);
      final previous = budynki[building.id];

      if (previous == null) {
        budynki[building.id] = building;
      } else {
        budynki[building.id] = BudynekMapy(
          id: previous.id,
          nazwa: previous.nazwa,
          ulica: previous.ulica,
          nrBudynku: previous.nrBudynku,
          szerokosc: previous.szerokosc,
          dlugosc: previous.dlugosc,
          numerySal: [
            ...previous.numerySal,
            ...building.numerySal,
          ].toSet().toList(),
        );
      }
    }

    return budynki.values.toList();
  }

  Future<dynamic> fetchMojeKursy() async {
    final headers = await _getHeaders();

    final response = await http.get(
        Uri.parse('$baseUrl/student/mojekursy'), headers: headers);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Błąd ładowania kursów: ${response.statusCode}');
    }
  }

  Future<dynamic> fetchKursDetails(String nazwaKursu, int idKurs) async {
    final headers = await _getHeaders();
    headers['Accept'] = 'application/json';

    final encodedName = Uri.encodeComponent(nazwaKursu);
    final response = await http.get(
      Uri.parse('$baseUrl/student/mojekursy/$encodedName/$idKurs'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception(
          'Błąd ładowania szczegółów kursu: ${response.statusCode}');
    }
  }

  Future<void> zapiszNaKurs(int idKurs) async {
    final headers = await _getHeaders();
    headers['Accept'] = 'application/json';

    final response = await http.post(
      Uri.parse('$baseUrl/student/mojekursy/$idKurs'),
      headers: headers,
    );

    if (response.statusCode != 200 && response.statusCode != 302) {
      throw Exception('Nie udało się zapisać na kurs');
    }
  }
  Future<ZadanieDetailsModel> fetchZadanieDetails(int idZadanie) async {
    final headers = await _getHeaders();
    headers['Accept'] = 'application/json';

    final response = await http.get(
      Uri.parse('$baseUrl/student/kurs/$idZadanie'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = jsonDecode(response.body);
      return ZadanieDetailsModel.fromJson(data);
    } else {
      throw Exception('Błąd ładowania szczegółów zadania: ${response.statusCode}');
    }
  }


  Future<void> wyslijZadanie(int idZadanie, List<String> filePaths) async {
    final token = await getToken();
    if (token == null) throw Exception('Token not found');

    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/student/kurs/wyslijzadanie/$idZadanie'),
    );
    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    for (var path in filePaths) {
      request.files.add(
        await http.MultipartFile.fromPath('pliks[]', path),
      );
    }

    var streamedResponse = await request.send();
    if (streamedResponse.statusCode != 200 &&
        streamedResponse.statusCode != 301 &&
        streamedResponse.statusCode != 302) {
      throw Exception('Nie udało się wysłać zadania (Kod: ${streamedResponse.statusCode})');
    }
  }

  Future<void> usunPlikZadania(int idZadanie, int idPlik) async {
    final headers = await _getHeaders();

    final response = await http.post(
      Uri.parse('$baseUrl/student/kurs/redagujzadanie/$idZadanie/$idPlik'),
      headers: headers,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się usunąć pliku (Kod: ${response.statusCode})');
    }
  }

  Future<List<PodanieModel>> fetchMojePodania() async {
    final token = await getToken();
    if (token == null) throw Exception('Token not found');

    final response = await http.get(
      Uri.parse('$baseUrl/student/edziekanat'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      final List rawList = (decoded is Map && decoded.containsKey('podania'))
          ? decoded['podania']
          : (decoded is List ? decoded : []);

      return rawList.map((item) => PodanieModel.fromJson(item)).toList();
    } else {
      throw Exception('Błąd pobierania podań (Kod: ${response.statusCode})');
    }
  }
  Future<List<PodaniePlikModel>> fetchPodaniePliki(int idPodanie) async {
    final token = await getToken();
    if (token == null) throw Exception('Token not found');

    final response = await http.get(
      Uri.parse('$baseUrl/student/edziekanat/$idPodanie'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      final List rawPliki = (decoded is Map && decoded['listaplikow'] is List)
          ? decoded['listaplikow']
          : [];
      return rawPliki.map((item) => PodaniePlikModel.fromJson(item)).toList();
    } else {
      throw Exception('Błąd pobierania plików podania: ${response.statusCode}');
    }
    }


  Future<File> downloadPublicFile(String storagePath, {String defaultFolder = 'podania'}) async {
    final token = await getToken();
    final rootUrl = baseUrl.replaceAll('/api', '');


    String cleanPath = storagePath.startsWith('/') ? storagePath.substring(1) : storagePath;

        if (!cleanPath.contains('/')) {
      cleanPath = '$defaultFolder/$cleanPath';
    }

        final encodedPath = cleanPath
        .split('/')
        .map((segment) => Uri.encodeComponent(segment))
        .join('/');

    final fileUrl = '$rootUrl/storage/$encodedPath';
    print('Pobieranie pliku z URL: $fileUrl');

    final response = await http.get(
      Uri.parse(fileUrl),
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final fileName = cleanPath.split('/').last;
      Directory? dir;
      if (Platform.isAndroid) {
        dir = Directory('/storage/emulated/0/Download');
        if (!await dir.exists()) {
          dir = await getExternalStorageDirectory();
        }
      } else {
        dir = await getApplicationDocumentsDirectory();
      }

      final file = File('${dir!.path}/$fileName');
      await file.writeAsBytes(response.bodyBytes);
      return file;
    } else {
      throw Exception('Nie udało się pobrać pliku (Kod: ${response.statusCode}, URL: $fileUrl)');
    }
  }
  Future<List<KomunikatModel>> fetchPowiadomienia() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/powiadomienia'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      final List rawList = (decoded is Map && decoded['powiadomienia'] is List)
          ? decoded['powiadomienia']
          : [];
      return rawList.map((item) => KomunikatModel.fromJson(item)).toList();
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended');
    } else {
      throw Exception('Błąd pobierania powiadomień (Kod: ${response.statusCode})');
    }
  }

  Future<OgloszeniaIAnkietyData> fetchOgloszeniaIAnkiety() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/ogloszeniaiankiety'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      final List rawOgloszenia = (decoded is Map && decoded['ogloszenia'] is List)
          ? decoded['ogloszenia']
          : [];
      final List rawAnkiety = (decoded is Map && decoded['ankiety'] is List)
          ? decoded['ankiety']
          : [];

      return OgloszeniaIAnkietyData(
        ogloszenia: rawOgloszenia.map((e) => KomunikatModel.fromJson(e)).toList(),
        ankiety: rawAnkiety.map((e) => AnkietaModel.fromJson(e)).toList(),
      );
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended');
    } else {
      throw Exception('Błąd pobierania ogłoszeń i ankiet (Kod: ${response.statusCode})');
    }
  }
  // --- PROWADZACY ---

  Future<List<dynamic>> fetchProwadzacyKursy() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/prowadzacy/mojekursy'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      return (decoded is Map && decoded['mojekursy'] is List)
          ? decoded['mojekursy']
          : [];
    } else {
      throw Exception('Błąd ładowania kursów: ${response.statusCode}');
    }
  }

  Future<dynamic> fetchTworzenieKursuData() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/prowadzacy/tworzeniekursu'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Błąd ładowania formularza kursu: ${response.statusCode}');
    }
  }

  Future<void> stworzKurs({
    required String nazwa,
    required String kod,
    required int semester,
    required int przedmiotId,
    required int kierunekId,
  }) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/prowadzacy/tworzeniekursu'),
      headers: headers,
      body: jsonEncode({
        'nazwa': nazwa,
        'kod': kod,
        'semester': semester,
        'przedmiot': przedmiotId,
        'kierunek': kierunekId,
      }),
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się utworzyć kursu (Kod: ${response.statusCode})');
    }
  }

  Future<dynamic> fetchProwadzacyKursDetails(String nazwaKursu, int idKurs) async {
    final headers = await _getHeaders();
    final encodedName = Uri.encodeComponent(nazwaKursu);
    final response = await http.get(
      Uri.parse('$baseUrl/prowadzacy/mojekursy/$encodedName/$idKurs'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Błąd ładowania szczegółów kursu: ${response.statusCode}');
    }
  }

  Future<void> dodajMaterialyKursu(int idKurs, List<String> filePaths) async {
    final token = await getToken();
    if (token == null) throw Exception('Token not found');

    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/prowadzacy/dodajmaterialy/$idKurs'),
    );
    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    for (var path in filePaths) {
      request.files.add(
        await http.MultipartFile.fromPath('pliks[]', path),
      );
    }

    var streamedResponse = await request.send();
    if (streamedResponse.statusCode != 200 &&
        streamedResponse.statusCode != 301 &&
        streamedResponse.statusCode != 302) {
      throw Exception('Nie udało się dodać materiałów (Kod: ${streamedResponse.statusCode})');
    }
  }

  Future<void> usunMaterialKursu(int idKurs, int idPlik) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/prowadzacy/usunmaterialy/$idKurs/$idPlik'),
      headers: headers,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się usunąć materiału (Kod: ${response.statusCode})');
    }
  }

  Future<void> dodajZadanieKursu({
    required int kursId,
    required String nazwaZadania,
    required String opis,
    required String termin,
    required bool czyNaOcene,
  }) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/prowadzacy/dodajzadanie/$kursId'),
      headers: headers,
      body: jsonEncode({
        'nazwaZadania': nazwaZadania,
        'opis': opis,
        'termin': termin,
        'czyNaOcene': czyNaOcene ? 1 : 0,
      }),
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się dodać zadania (Kod: ${response.statusCode})');
    }
  }

  Future<void> usunZadanieKursu(int kursId, int idZadanie) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/prowadzacy/usunzadanie/$kursId/$idZadanie'),
      headers: headers,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się usunąć zadania (Kod: ${response.statusCode})');
    }
  }

  Future<void> usunStudentaZKursu(int idStudent, int idKurs) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/prowadzacy/usunstudentazkursu/$idStudent/$idKurs'),
      headers: headers,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się usunąć studenta (Kod: ${response.statusCode})');
    }
  }

  Future<dynamic> fetchSprawdzenieZadania(int idZadanie, {int? studentId}) async {
    final headers = await _getHeaders();
    final uri = Uri.parse('$baseUrl/prowadzacy/otworzzadanie/$idZadanie').replace(
      queryParameters: studentId != null ? {'student_id': studentId.toString()} : null,
    );
    final response = await http.get(uri, headers: headers);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Błąd ładowania zadania: ${response.statusCode}');
    }
  }

  Future<void> ocenZadanie(int idZadanie, int studentId, String ocena) async {
    final headers = await _getHeaders();
    final encodedOcena = Uri.encodeComponent(ocena);
    final response = await http.post(
      Uri.parse('$baseUrl/prowadzacy/ocenieniezadania/$idZadanie/$studentId/$encodedOcena'),
      headers: headers,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się wystawić oceny (Kod: ${response.statusCode})');
    }
  }
  Future<dynamic> fetchWystawienieOcen({int? zajecieId}) async {
    final headers = await _getHeaders();
    final uri = Uri.parse('$baseUrl/prowadzacy/wystawienieocen').replace(
      queryParameters: zajecieId != null ? {'zajecie_id': zajecieId.toString()} : null,
    );

    final response = await http.get(uri, headers: headers);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended');
    } else {
      throw Exception('Błąd ładowania ocen (Kod: ${response.statusCode})');
    }
  }

  Future<void> wystawOceneKoncowa({
    required int zajecieId,
    required int studentId,
    required String ocena,
  }) async {
    final headers = await _getHeaders();
    final encodedOcena = Uri.encodeComponent(ocena);

    final response = await http.post(
      Uri.parse('$baseUrl/prowadzacy/ocenekoncowe/wystawienieoceny/$zajecieId/$studentId/$encodedOcena'),
      headers: headers,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się zapisać oceny (Kod: ${response.statusCode})');
    }
  }
  Future<List<dynamic>> fetchProwadzacyKonsultacje() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/prowadzacy/konsultacje'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      return (decoded is Map && decoded['rezerwowanekonsultacje'] is List)
          ? decoded['rezerwowanekonsultacje']
          : [];
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended');
    } else {
      throw Exception('Błąd ładowania konsultacji (Kod: ${response.statusCode})');
    }
  }

  Future<dynamic> fetchKonsultacjaFormData() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/prowadzacy/stworzkonsultacje'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Błąd ładowania budynków i sal (Kod: ${response.statusCode})');
    }
  }

  Future<void> stworzKonsultacje({
    required String data,
    required String godpocz,
    required String godkon,
    required int budynekId,
    required int salaId,
  }) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/prowadzacy/tworzeniekonsultacji'),
      headers: headers,
      body: jsonEncode({
        'data': data,
        'godpocz': godpocz,
        'godkon': godkon,
        'budynek': budynekId,
        'sala': salaId,
      }),
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się utworzyć konsultacji (Kod: ${response.statusCode})');
    }
  }

  Future<void> usunKonsultacje(int idRezerwacja) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/prowadzacy/konsultacja/usun/$idRezerwacja'),
      headers: headers,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się usunąć konsultacji (Kod: ${response.statusCode})');
    }
  }
  Future<List<dynamic>> fetchProwadzacyRezerwacje() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/prowadzacy/rezerwacje'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded is List) return decoded;
      if (decoded is Map) {
        return decoded['rezerwacje'] ?? decoded['rezerwowanesale'] ?? [];
      }
      return [];
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended');
    } else {
      throw Exception('Błąd ładowania rezerwacji (Kod: ${response.statusCode})');
    }
  }

  Future<dynamic> fetchRezerwacjaFormData() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/prowadzacy/zarezerwujsale'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Błąd ładowania formularza rezerwacji (Kod: ${response.statusCode})');
    }
  }

  Future<void> stworzRezerwacjeSali({
    required String data,
    required String godpocz,
    required String godkon,
    required int budynekId,
    required int salaId,
    required String typ,
    int? zajecieId,
  }) async {
    final headers = await _getHeaders();
    final Map<String, dynamic> payload = {
      'data': data,
      'godpocz': godpocz,
      'godkon': godkon,
      'budynek': budynekId,
      'sala': salaId,
      'typ': typ,
    };

    if (zajecieId != null) {
      payload['zajecie'] = zajecieId;
    }

    final response = await http.post(
      Uri.parse('$baseUrl/prowadzacy/tworzenierezerwacji'),
      headers: headers,
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się zarezerwować sali (Kod: ${response.statusCode})');
    }
  }

  Future<void> usunRezerwacjeSali(int idRezerwacja) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/prowadzacy/rezerwacja/usun/$idRezerwacja'),
      headers: headers,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się usunąć rezerwacji (Kod: ${response.statusCode})');
    }
  }
  Future<dynamic> fetchProwadzacyKomunikatyData() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/prowadzacy/komunikaty'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended');
    } else {
      throw Exception('Błąd ładowania danych odbiorców (Kod: ${response.statusCode})');
    }
  }

  Future<void> wyslijKomunikatProwadzacy({
    required String targetType,
    required dynamic targetId,
    required String tytul,
    required String tresc,
  }) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/prowadzacy/komunikaty'),
      headers: headers,
      body: jsonEncode({
        'target_type': targetType,
        'target_id': targetId,
        'tytul': tytul,
        'tresc': tresc,
      }),
    );

    if (response.statusCode != 200 &&
        response.statusCode != 301 &&
        response.statusCode != 302) {
      throw Exception('Nie udało się wysłać komunikatu (Kod: ${response.statusCode})');
    }
  }
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/ustawienia/haslo'),
      headers: headers,
      body: jsonEncode({
        'current_password': currentPassword,
        'new_password': newPassword,
        'new_password_confirmation': newPasswordConfirmation,
      }),
    );

    if (response.statusCode == 200 ||
        response.statusCode == 301 ||
        response.statusCode == 302) {
      return;
    } else if (response.statusCode == 422) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        if (decoded['errors'] is Map) {
          final errors = decoded['errors'] as Map;
          if (errors.isNotEmpty) {
            final firstErrorList = errors.values.first;
            if (firstErrorList is List && firstErrorList.isNotEmpty) {
              throw Exception(firstErrorList.first.toString());
            }
          }
        }
        if (decoded['message'] != null) {
          throw Exception(decoded['message'].toString());
        }
      }
      throw Exception('Nieprawidłowe dane hasła.');
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Sesja wygasła.');
    } else {
      throw Exception('Błąd zmiany hasła (Kod: ${response.statusCode})');
    }
  }
  Future<dynamic> fetchStudentDashboard() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/stronaglowna/student'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended');
    } else {
      throw Exception('Błąd ładowania pulpitu studenta: ${response.statusCode}');
    }
  }

  Future<dynamic> fetchProwadzacyDashboard() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/stronaglowna/prowadzacy'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 401) {
      await logoutStorage();
      throw Exception('Session ended');
    } else {
      throw Exception('Błąd ładowania pulpitu prowadzącego: ${response.statusCode}');
    }
  }
  }

