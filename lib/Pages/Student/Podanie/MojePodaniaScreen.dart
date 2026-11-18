import 'package:flutter/material.dart';
import 'package:projekt_izynierski/DataModels/podanie_model.dart';
import 'package:projekt_izynierski/Services/api_service.dart';
class _AttachmentDownloadTile extends StatefulWidget {
  final PodaniePlikModel plik;
  final ApiService apiService;

  const _AttachmentDownloadTile({
    required this.plik,
    required this.apiService,
  });

  @override
  State<_AttachmentDownloadTile> createState() => _AttachmentDownloadTileState();
}

class _AttachmentDownloadTileState extends State<_AttachmentDownloadTile> {
  bool _isDownloading = false;
  bool _isDownloaded = false;

  Future<void> _handleDownload() async {
    if (_isDownloading) return;

    setState(() {
      _isDownloading = true;
    });

    try {
      final savedFile = await widget.apiService.downloadPublicFile(widget.plik.nazwa);
      if (!mounted) return;

      setState(() {
        _isDownloading = false;
        _isDownloaded = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pobrano: ${savedFile.path.split('/').last}'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Błąd pobierania: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        dense: true,
        leading: const Icon(Icons.insert_drive_file),
        title: Text(widget.plik.fileName, overflow: TextOverflow.ellipsis),
        subtitle: _isDownloading
            ? const Text('Pobieranie...', style: TextStyle(fontSize: 11, color: Colors.blue))
            : (_isDownloaded
            ? const Text('Zapisano w Pobrane', style: TextStyle(fontSize: 11, color: Colors.green))
            : null),
        trailing: SizedBox(
          width: 36,
          height: 36,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _isDownloading
                ? const Padding(
              key: ValueKey('loading'),
              padding: EdgeInsets.all(6.0),
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
                : IconButton(
              key: ValueKey(_isDownloaded ? 'done' : 'idle'),
              padding: EdgeInsets.zero,
              icon: Icon(
                _isDownloaded ? Icons.check_circle : Icons.download,
                color: _isDownloaded ? Colors.green : Colors.blue,
              ),
              onPressed: _handleDownload,
            ),
          ),
        ),
        onTap: _handleDownload,
      ),
    );
  }
}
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
      builder: (modalContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(20.0),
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
                      : "Oczekuje na rozpatzenie...",
                  style: TextStyle(
                    fontStyle: (podanie.odpowiedz == null || podanie.odpowiedz!.isEmpty)
                        ? FontStyle.italic
                        : FontStyle.normal,
                    color: (podanie.odpowiedz == null || podanie.odpowiedz!.isEmpty)
                        ? Colors.grey
                        : null,
                  ),
                ),
                const Divider(height: 24),

                const Text("Załączniki:", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                FutureBuilder<List<PodaniePlikModel>>(
                  future: _apiService.fetchPodaniePliki(podanie.idPodanie),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) {
                      return Text(
                        "Błąd: ${snapshot.error}",
                        style: TextStyle(color: Colors.red.shade400),
                      );
                    }

                    final pliki = snapshot.data ?? [];
                    if (pliki.isEmpty) {
                      return const Text(
                        "Brak załączonych plików",
                        style: TextStyle(color: Colors.grey),
                      );
                    }

                    return Column(
                      children: pliki
                          .map((plik) => _AttachmentDownloadTile(
                        plik: plik,
                        apiService: _apiService,
                      ))
                          .toList(),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    print("Moje podanie");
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