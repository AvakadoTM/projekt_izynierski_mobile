import 'package:flutter/material.dart';
import 'package:projekt_izynierski/DataModels/podanie_model.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class MojePodaniaScreen extends StatefulWidget {
  const MojePodaniaScreen({super.key});

  @override
  State<MojePodaniaScreen> createState() => _MojePodaniaScreenState();
}

class _MojePodaniaScreenState extends State<MojePodaniaScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<PodanieModel>> _podaniaFuture;

  @override
  void initState() {
    super.initState();
    _loadPodania();
  }

  void _loadPodania() {
    setState(() {
      _podaniaFuture = _apiService.fetchMojePodania();
    });
  }

  Color _getStatusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('zaakceptowan') || s.contains('pozytywn') || s.contains('rozpatrzon')|| s.contains('przyj')) {
      return Colors.green;
    } else if (s.contains('odrzucon') || s.contains('negatywn')) {
      return Colors.red;
    }
    return Colors.orange;
  }

  void _showPodanieDetails(PodanieModel podanie) {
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      podanie.temat,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Chip(
                    label: Text(podanie.status, style: const TextStyle(color: Colors.white)),
                    backgroundColor: _getStatusColor(podanie.status),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text("Data złożenia: ${podanie.data}", style: const TextStyle(color: Colors.grey)),
              const Divider(height: 24),
              const Text("Treść podania:", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(podanie.tresc),
              const Divider(height: 24),
              const Text("Odpowiedź dziekanatu:", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                (podanie.odpowiedz != null && podanie.odpowiedz!.isNotEmpty)
                    ? podanie.odpowiedz!
                    : "Oczekuje na rozpatrzenie...",
                style: TextStyle(
                  fontStyle: (podanie.odpowiedz == null || podanie.odpowiedz!.isEmpty)
                      ? FontStyle.italic
                      : FontStyle.normal,
                  color: (podanie.odpowiedz == null || podanie.odpowiedz!.isEmpty)
                      ? Colors.grey
                      : null,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Moje podania"),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadPodania(),
        child: FutureBuilder<List<PodanieModel>>(
          future: _podaniaFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text("Błąd: ${snapshot.error}"));
            }

            final podania = snapshot.data ?? [];

            if (podania.isEmpty) {
              return const Center(
                child: Text(
                  "Nie złożyłeś jeszcze żadnych podań",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(12.0),
              itemCount: podania.length,
              itemBuilder: (context, index) {
                final item = podania[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    title: Text(
                      item.temat,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Data: ${item.data}"),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _getStatusColor(item.status),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              item.status,
                              style: const TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => _showPodanieDetails(item),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}