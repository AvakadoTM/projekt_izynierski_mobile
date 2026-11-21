import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'package:projekt_izynierski/DataModels/zadanie_details_model.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class ZadanieScreen extends StatefulWidget {
  final int idZadanie;

  const ZadanieScreen({super.key, required this.idZadanie});

  @override
  State<ZadanieScreen> createState() => _ZadanieScreenState();
}

class _ZadanieScreenState extends State<ZadanieScreen> {
  List<String> _selectedFilePaths = [];
  bool _isSubmitting = false;

  Future<void> _pickFiles() async {
    try {
      final List<XFile> result = await openFiles();
      if (result.isNotEmpty) {
        setState(() {
          for (var file in result) {
            if (!_selectedFilePaths.contains(file.path)) {
              _selectedFilePaths.add(file.path);
            }
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Błąd wyboru plików: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _removeSelectedFile(int index) {
    setState(() {
      _selectedFilePaths.removeAt(index);
    });
  }

  Future<void> _submitZadanie() async {
    if (_selectedFilePaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Najpierw wybierz przynajmniej jeden plik!')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await _apiService.wyslijZadanie(widget.idZadanie, _selectedFilePaths);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Zadanie zostało wysłane pomyślnie!'),
          backgroundColor: Colors.green,
        ),
      );

      setState(() {
        _selectedFilePaths.clear();
      });
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Błąd wysyłania: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _deleteServerFile(int idPlik) async {
    try {
      await _apiService.usunPlikZadania(widget.idZadanie, idPlik);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Plik został usunięty'),
          backgroundColor: Colors.green,
        ),
      );
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Błąd usuwania: $e'), backgroundColor: Colors.red),
      );
    }
  }
  final ApiService _apiService = ApiService();
  late Future<ZadanieDetailsModel> _zadanieFuture;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _zadanieFuture = _apiService.fetchZadanieDetails(widget.idZadanie);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Szczegóły zadania"),
      ),
      body: FutureBuilder<ZadanieDetailsModel>(
        future: _zadanieFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting || _isUploading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Błąd: ${snapshot.error}"));
          }
          if (!snapshot.hasData) {
            return const Center(child: Text("Brak danych"));
          }

          final zadanie = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              Text(
                zadanie.nazwaZadania,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text("Status: ", style: TextStyle(fontWeight: FontWeight.bold)),
                  Chip(
                    label: Text(zadanie.status, style: const TextStyle(color: Colors.white)),
                    backgroundColor: zadanie.status == 'Wysłane' ? Colors.green : Colors.orange,
                  ),
                ],
              ),
              if (zadanie.terminOddania != null) ...[
                const SizedBox(height: 4),
                Text("Termin oddania: ${zadanie.terminOddania}", style: const TextStyle(color: Colors.grey)),
              ],
              const Divider(height: 24),

              const Text("Treść zadania:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(zadanie.tresc, style: const TextStyle(fontSize: 15)),
              const Divider(height: 24),


              const Text("Ocena:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                zadanie.ocena != null ? zadanie.ocena!.skalaOceny : "Brak oceny",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: zadanie.ocena != null ? Colors.green : Colors.grey,
                ),
              ),
              const Divider(height: 24),

              const Text(
                "Twoje pliki / rozwiązania:",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),

              if (zadanie.pliki.isEmpty)
                const Text("Brak przesłanych plików", style: TextStyle(color: Colors.grey))
              else
                ...zadanie.pliki.map((plik) {
                  final fileName = plik.nazwa.split('/').last;
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: ListTile(
                      leading: const Icon(Icons.insert_drive_file),
                      title: Text(fileName, overflow: TextOverflow.ellipsis),
                      onTap: () async {
                        try {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Pobieranie: $fileName...')),
                          );
                          final saved = await _apiService.downloadPublicFile(
                            plik.nazwa,
                            defaultFolder: 'zadania',
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Zapisano: ${saved.path.split('/').last}'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Błąd pobierania: $e'), backgroundColor: Colors.red),
                          );
                        }
                      },
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.download, color: Colors.blue),
                            tooltip: 'Pobierz plik',
                            onPressed: () async {
                              try {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Pobieranie: $fileName...')),
                                );
                                final saved = await _apiService.downloadPublicFile(
                                  plik.nazwa,
                                  defaultFolder: 'zadania',
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Zapisano: ${saved.path.split('/').last}'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              } catch (e) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Błąd pobierania: $e'), backgroundColor: Colors.red),
                                );
                              }
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            tooltip: 'Usuń plik',
                            onPressed: () => _deleteServerFile(plik.idPlik),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

              const SizedBox(height: 16),


              if (_selectedFilePaths.isNotEmpty) ...[
                const Text(
                  "Wybrane pliki do wysłania:",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                ..._selectedFilePaths.asMap().entries.map((entry) {
                  final index = entry.key;
                  final fileName = entry.value.split(RegExp('[/\\\\]')).last;
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: ListTile(
                      dense: true,
                      leading: const Icon(Icons.attach_file, color: Colors.orange),
                      title: Text(fileName, overflow: TextOverflow.ellipsis),
                      trailing: IconButton(
                        icon: const Icon(Icons.close, color: Colors.red, size: 20),
                        onPressed: () => _removeSelectedFile(index),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 12),
              ],


              OutlinedButton.icon(
                onPressed: _isSubmitting ? null : _pickFiles,
                icon: const Icon(Icons.note_add),
                label: const Text("Wybierz pliki"),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 12),


              _isSubmitting
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton.icon(
                onPressed: _selectedFilePaths.isEmpty ? null : _submitZadanie,
                icon: const Icon(Icons.send),
                label: const Text(
                  "Wyślij zadanie",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}