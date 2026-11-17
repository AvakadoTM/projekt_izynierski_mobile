class PodanieModel {
  final int idPodanie;
  final String temat;
  final String tresc;
  final String data;
  final String status;
  final String? odpowiedz;

  PodanieModel({
    required this.idPodanie,
    required this.temat,
    required this.tresc,
    required this.data,
    required this.status,
    this.odpowiedz,
  });

  factory PodanieModel.fromJson(Map<String, dynamic> json) {
    return PodanieModel(
      idPodanie: int.tryParse(json['idPodanie']?.toString() ?? '0') ?? 0,
      temat: json['temat']?.toString() ?? 'Brak tematu',
      tresc: json['tresc']?.toString() ?? '',
      data: json['data']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Wysłano',
      odpowiedz: json['odpowiedz']?.toString(),
    );
  }
}