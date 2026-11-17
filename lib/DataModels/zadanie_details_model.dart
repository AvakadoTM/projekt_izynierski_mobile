class PlikModel {
  final int idPlik;
  final String nazwa;
  final String? typ;
  final int? rozmiar;

  PlikModel({
    required this.idPlik,
    required this.nazwa,
    this.typ,
    this.rozmiar,
  });

  factory PlikModel.fromJson(Map<String, dynamic> json) {
    return PlikModel(
      idPlik: int.parse(json['idPlik'].toString()),
      nazwa: json['nazwa']?.toString() ?? '',
      typ: json['typ']?.toString(),
      rozmiar: json['rozmiar'] != null ? int.tryParse(json['rozmiar'].toString()) : null,
    );
  }


  String get fileName => nazwa.split('/').last;
}

class OcenaModel {
  final int idOcena;
  final String skalaOceny;
  final String? komentarz;

  OcenaModel({
    required this.idOcena,
    required this.skalaOceny,
    this.komentarz,
  });

  factory OcenaModel.fromJson(Map<String, dynamic> json) {
    return OcenaModel(
      idOcena: int.tryParse(json['idOcena']?.toString() ?? '0') ?? 0,
      skalaOceny: json['skalaOceny']?.toString() ?? '-',
      komentarz: json['komentarz']?.toString(),
    );
  }
}

class ZadanieDetailsModel {
  final int idZadanie;
  final String nazwaZadania;
  final String tresc;
  final String? terminOddania;
  final String status;
  final List<PlikModel> pliki;
  final OcenaModel? ocena;

  ZadanieDetailsModel({
    required this.idZadanie,
    required this.nazwaZadania,
    required this.tresc,
    this.terminOddania,
    required this.status,
    required this.pliki,
    this.ocena,
  });

  factory ZadanieDetailsModel.fromJson(Map<String, dynamic> json) {
    final zadanieData = json['zadanie'] ?? {};

    final String parsedStatus = zadanieData['pivot']?['status']?.toString() ?? 'Nie wysłano';

    var rawPliki = json['pliki'];
    List<PlikModel> parsedPliki = [];
    if (rawPliki is List) {
      parsedPliki = rawPliki.map((p) => PlikModel.fromJson(p)).toList();
    }

    OcenaModel? parsedOcena;
    if (json['ocena'] != null && json['ocena'] is Map<String, dynamic>) {
      parsedOcena = OcenaModel.fromJson(json['ocena']);
    }

    return ZadanieDetailsModel(
      idZadanie: int.tryParse(zadanieData['idZadanie']?.toString() ?? '0') ?? 0,
      nazwaZadania: zadanieData['nazwaZadania']?.toString() ?? 'Zadanie',
      tresc: zadanieData['tresc']?.toString() ?? 'Brak opisu',
      terminOddania: zadanieData['TerminOddania']?.toString(),
      status: parsedStatus,
      pliki: parsedPliki,
      ocena: parsedOcena,
    );
  }
}