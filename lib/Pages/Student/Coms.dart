import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:projekt_izynierski/DataModels/komunikat_model.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class Coms extends StatefulWidget {
  const Coms({super.key});

  @override
  State<Coms> createState() => _ComsState();
}

class _ComsState extends State<Coms> {
  final ApiService _apiService = ApiService();
  late Future<AllMessagesData> _dataFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _dataFuture = _fetchAllMessages();
    });
  }

  Future<AllMessagesData> _fetchAllMessages() async {
    final results = await Future.wait([
      _apiService.fetchPowiadomienia(),
      _apiService.fetchOgloszeniaIAnkiety(),
    ]);

    final powiadomienia = results[0] as List<KomunikatModel>;
    final ogloszeniaAnkiety = results[1] as OgloszeniaIAnkietyData;

    return AllMessagesData(
      powiadomienia: powiadomienia,
      ogloszenia: ogloszeniaAnkiety.ogloszenia,
      ankiety: ogloszeniaAnkiety.ankiety,
    );
  }

  void _showKomunikatDetails(KomunikatModel item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    item.czyOgloszenie ? Icons.campaign : Icons.notifications_active,
                    color: item.czyOgloszenie ? Colors.orange : Colors.blue,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.temat,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              if (item.data != null && item.data!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  item.data!,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
              const Divider(height: 24),
              Text(
                item.tresc,
                style: const TextStyle(fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  void _showAnkietaDetails(AnkietaModel ankieta) {
    final surveyUrl = (ankieta.link != null && ankieta.link!.isNotEmpty)
        ? ankieta.link!
        : 'https://example.test/ankiety/${10000 + ankieta.idAnkieta}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.poll, color: Colors.green),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      ankieta.tytul,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              if (ankieta.opis.isNotEmpty) ...[
                Text(
                  ankieta.opis,
                  style: const TextStyle(fontSize: 15, height: 1.4),
                ),
                const SizedBox(height: 16),
              ],
              const Text(
                "Link do ankiety:",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        surveyUrl,
                        style: const TextStyle(color: Colors.blue),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy, size: 20),
                      tooltip: 'Kopiuj link',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: surveyUrl));
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Link do ankiety skopiowany do schowka'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKomunikatList(
      List<KomunikatModel> items,
      String emptyMessage,
      IconData icon,
      Color iconColor,
      ) {
    if (items.isEmpty) {
      return ListView(
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.3),
          Center(
            child: Text(
              emptyMessage,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: iconColor.withValues(alpha: 0.15),
              child: Icon(icon, color: iconColor),
            ),
            title: Text(
              item.temat,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                item.tresc,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _showKomunikatDetails(item),
          ),
        );
      },
    );
  }

  Widget _buildAnkietyList(List<AnkietaModel> ankiety) {
    if (ankiety.isEmpty) {
      return ListView(
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.3),
          const Center(
            child: Text(
              "Brak aktywnych ankiet",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: ankiety.length,
      itemBuilder: (context, index) {
        final ankieta = ankiety[index];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.green.withValues(alpha: 0.15),
              child: const Icon(Icons.poll, color: Colors.green),
            ),
            title: Text(
              ankieta.tytul,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                ankieta.opis.isNotEmpty ? ankieta.opis : "Kliknij, aby otworzyć ankietę",
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _showAnkietaDetails(ankieta),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Wiadomości i ogłoszenia"),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.notifications), text: "Powiadomienia"),
              Tab(icon: Icon(Icons.campaign), text: "Ogłoszenia"),
              Tab(icon: Icon(Icons.poll), text: "Ankiety"),
            ],
          ),
        ),
        body: FutureBuilder<AllMessagesData>(
          future: _dataFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("Błąd: ${snapshot.error}", textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _loadData,
                        child: const Text("Spróbuj ponownie"),
                      ),
                    ],
                  ),
                ),
              );
            }

            final data = snapshot.data ??
                AllMessagesData(powiadomienia: [], ogloszenia: [], ankiety: []);

            return TabBarView(
              children: [
                RefreshIndicator(
                  onRefresh: () async => _loadData(),
                  child: _buildKomunikatList(
                    data.powiadomienia,
                    "Brak nowych powiadomień",
                    Icons.notifications,
                    Colors.blue,
                  ),
                ),
                RefreshIndicator(
                  onRefresh: () async => _loadData(),
                  child: _buildKomunikatList(
                    data.ogloszenia,
                    "Brak ogłoszeń",
                    Icons.campaign,
                    Colors.orange,
                  ),
                ),
                RefreshIndicator(
                  onRefresh: () async => _loadData(),
                  child: _buildAnkietyList(data.ankiety),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}