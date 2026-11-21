class KomunikatModel {
  final int idKomunikat;
  final String temat;
  final String tresc;
  final bool czyOgloszenie;
  final String? data;

  KomunikatModel({
    required this.idKomunikat,
    required this.temat,
    required this.tresc,
    required this.czyOgloszenie,
    this.data,
  });

  factory KomunikatModel.fromJson(Map<String, dynamic> json) {
    return KomunikatModel(
      idKomunikat: int.tryParse(json['idKomunikat']?.toString() ?? '0') ?? 0,
      temat: json['temat']?.toString() ?? 'Brak tematu',
      tresc: json['tresc']?.toString() ?? '',
      czyOgloszenie: json['czyOgloszenie'] == 1 || json['czyOgloszenie'] == true,
      data: (json['data'] ?? json['dataUtworzenia'] ?? json['created_at'])?.toString(),
    );
  }
}

class AnkietaModel {
  final int idAnkieta;
  final String tytul;
  final String opis;
  final String? link;

  AnkietaModel({
    required this.idAnkieta,
    required this.tytul,
    required this.opis,
    this.link,
  });

  factory AnkietaModel.fromJson(Map<String, dynamic> json) {
    return AnkietaModel(
      idAnkieta: int.tryParse(json['idAnkieta']?.toString() ?? '0') ?? 0,
      tytul: (json['tytul'] ?? json['temat'] ?? json['nazwa'] ?? 'Ankieta').toString(),
      opis: (json['opis'] ?? json['tresc'] ?? '').toString(),
      link: (json['link'] ?? json['url'])?.toString(),
    );
  }
}

class OgloszeniaIAnkietyData {
  final List<KomunikatModel> ogloszenia;
  final List<AnkietaModel> ankiety;

  OgloszeniaIAnkietyData({
    required this.ogloszenia,
    required this.ankiety,
  });
}

class AllMessagesData {
  final List<KomunikatModel> powiadomienia;
  final List<KomunikatModel> ogloszenia;
  final List<AnkietaModel> ankiety;

  AllMessagesData({
    required this.powiadomienia,
    required this.ogloszenia,
    required this.ankiety,
  });
}