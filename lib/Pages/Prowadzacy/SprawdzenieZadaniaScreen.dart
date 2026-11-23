import 'package:flutter/material.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class SprawdzenieZadaniaScreen extends StatefulWidget {
  final int idZadanie;
  final String nazwaZadania;

  const SprawdzenieZadaniaScreen({
    super.key,
    required this.idZadanie,
    required this.nazwaZadania,
  });

  @override
  State<SprawdzenieZadaniaScreen> createState() => _SprawdzenieZadaniaScreenState();
}

class _SprawdzenieZadaniaScreenState extends State<SprawdzenieZadaniaScreen> {
  final ApiService _apiService = ApiService();
  late Future<dynamic> _zadanieFuture;

  int? _selectedStudentId;
  String _selectedOcena = 'Dostateczny';
  bool _isSavingOcena = false;

  final List<String> _skalaOcen = [
    'Niedostateczny',
    'Dostateczny',
    'Dostateczny plus',
    'Dobry',
    'Dobry plus',
    'Bardzo dobry',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData({int? studentId}) {
    setState(() {
      _selectedStudentId = studentId;
      _zadanieFuture = _apiService.fetchSprawdzenieZadania(
        widget.idZadanie,
        studentId: studentId,
      );
    });
  }

  Future<void> _submitOcena() async {
    if (_selectedStudentId == null) return;
    setState(() => _isSavingOcena = true);
    try {
      await _apiService.ocenZadanie(widget.idZadanie, _selectedStudentId!, _selectedOcena);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Ocena została wystawiona"), backgroundColor: Colors.green),
      );
      _loadData(studentId: null);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Błąd: $e"), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSavingOcena = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Sprawdzenie: ${widget.nazwaZadania}")),
      body: FutureBuilder<dynamic>(
        future: _zadanieFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Błąd: ${snapshot.error}"));
          }

          final data = Map<String, dynamic>.from(snapshot.data as Map);
          final List<dynamic> studenci = data['studenci'] ?? [];
          final List<dynamic> pliks = data['pliks'] ?? [];
          final String terminOddania = data['terminOddania']?.toString() ?? '-';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text("Termin oddania: $terminOddania", style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 16),
              const Text("Lista studentów do oceny:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (studenci.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text("Wszyscy studenci zostali już ocenieni."),
                  ),
                )
              else
                ...studenci.map((s) {
                  final idStudent = int.tryParse(s['idStudent'].toString()) ?? 0;
                  final indeks = s['index']?.toString() ?? '-';
                  final user = s['user'] ?? {};
                  final fullName = "${user['name'] ?? ''} ${user['surname'] ?? ''}".trim();
                  final isSelected = _selectedStudentId == idStudent;

                  return Card(
                    color: isSelected ? Colors.orange.withValues(alpha: 0.2) : null,
                    child: ListTile(
                      leading: CircleAvatar(child: Text(indeks)),
                      title: Text(fullName),
                      subtitle: Text("Indeks: $indeks"),
                      trailing: isSelected ? const Icon(Icons.check_circle, color: Colors.orange) : null,
                      onTap: () => _loadData(studentId: idStudent),
                    ),
                  );
                }),
              if (_selectedStudentId != null) ...[
                const Divider(height: 32),
                const Text("Wystaw ocenę:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedOcena,
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                  items: _skalaOcen
                      .map((o) => DropdownMenuItem<String>(value: o, child: Text(o)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedOcena = val);
                  },
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _isSavingOcena ? null : _submitOcena,
                  child: Text(
                    _isSavingOcena ? "Zapisywanie..." : "Zapisz ocenę",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 20),
                const Text("Przesłane pliki studenta:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (pliks.isEmpty)
                  const Text("Student nie przesłał żadnych plików", style: TextStyle(color: Colors.grey))
                else
                  ...pliks.map((p) {
                    final nazwa = p['nazwa']?.toString() ?? '';
                    final fileName = nazwa.split('/').last;
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.attach_file),
                        title: Text(fileName, overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.download, color: Colors.blue),
                        onTap: () async {
                          try {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Pobieranie: $fileName...')),
                            );
                            final saved = await _apiService.downloadPublicFile(nazwa, defaultFolder: 'zadania');
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Zapisano: ${saved.path.split('/').last}'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Błąd: $e'), backgroundColor: Colors.red),
                            );
                          }
                        },
                      ),
                    );
                  }),
              ],
            ],
          );
        },
      ),
    );
  }
}