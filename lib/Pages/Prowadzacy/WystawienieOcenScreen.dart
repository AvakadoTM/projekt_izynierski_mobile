import 'package:flutter/material.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class WystawienieOcenScreen extends StatefulWidget {
  const WystawienieOcenScreen({super.key});

  @override
  State<WystawienieOcenScreen> createState() => _WystawienieOcenScreenState();
}

class _WystawienieOcenScreenState extends State<WystawienieOcenScreen> {
  final ApiService _apiService = ApiService();

  bool _isLoading = true;
  String? _errorMessage;

  List<dynamic> _zajecia = [];
  List<dynamic> _studenci = [];
  int? _selectedZajecieId;


  final Map<int, String> _selectedGrades = {};
  final Set<int> _savingStudents = {};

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

  Future<void> _loadData({int? zajecieId}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final rawData = await _apiService.fetchWystawienieOcen(zajecieId: zajecieId);
      if (!mounted) return;

      final data = Map<String, dynamic>.from(rawData as Map);
      final List<dynamic> loadedZajecia = data['zajecia'] ?? [];
      final List<dynamic> loadedStudenci = data['studenci'] ?? [];

      setState(() {
        _zajecia = loadedZajecia;
        _studenci = loadedStudenci;
        _selectedZajecieId = zajecieId;

        for (final s in loadedStudenci) {
          final idStudent = int.tryParse(s['idStudent'].toString()) ?? 0;
          final existing = s['existingOcena']?.toString() ?? '';
          if (_skalaOcen.contains(existing)) {
            _selectedGrades[idStudent] = existing;
          } else {
            _selectedGrades.putIfAbsent(idStudent, () => 'Dostateczny');
          }
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _saveGrade(int idStudent) async {
    if (_selectedZajecieId == null) return;
    final chosenGrade = _selectedGrades[idStudent] ?? 'Dostateczny';

    setState(() {
      _savingStudents.add(idStudent);
    });

    try {
      await _apiService.wystawOceneKoncowa(
        zajecieId: _selectedZajecieId!,
        studentId: idStudent,
        ocena: chosenGrade,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Zapisano ocenę: $chosenGrade'),
          backgroundColor: Colors.green,
        ),
      );

      await _loadData(zajecieId: _selectedZajecieId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Błąd: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _savingStudents.remove(idStudent);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Wystawienie ocen końcowych"),
      ),
      body: _isLoading && _zajecia.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null && _zajecia.isEmpty
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Błąd: $_errorMessage", textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => _loadData(zajecieId: _selectedZajecieId),
                child: const Text("Spróbuj ponownie"),
              ),
            ],
          ),
        ),
      )
          : RefreshIndicator(
        onRefresh: () => _loadData(zajecieId: _selectedZajecieId),
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            const Text(
              "Przedmiot",
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              value: _selectedZajecieId,
              isExpanded: true,
              hint: const Text("Wybierz przedmiot"),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
              items: _zajecia.map((z) {
                final id = int.tryParse((z['idZajęcie'] ?? z['idZajecie'] ?? 0).toString()) ?? 0;
                final nazwa = z['NazwaPrzedmiotu']?.toString() ?? 'Przedmiot';
                final typ = z['TypZajec']?.toString() ?? '';
                final label = typ.isNotEmpty ? "$nazwa, $typ" : nazwa;

                return DropdownMenuItem<int>(
                  value: id,
                  child: Text(label, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  _loadData(zajecieId: val);
                }
              },
            ),
            const SizedBox(height: 20),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_selectedZajecieId == null)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(
                  child: Text(
                    "Wybierz przedmiot, aby zobaczyć listę studentów.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: Colors.grey),
                  ),
                ),
              )
            else if (_studenci.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: Center(
                    child: Text(
                      "Brak studentów przypisanych do tych zajęć.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, color: Colors.grey),
                    ),
                  ),
                )
              else
                ..._studenci.map((s) {
                  final idStudent = int.tryParse(s['idStudent'].toString()) ?? 0;
                  final indeks = s['index']?.toString() ?? '-';
                  final user = s['user'] ?? {};
                  final fullName = "${user['name'] ?? ''} ${user['surname'] ?? ''}".trim();
                  final existingOcena = s['existingOcena']?.toString() ?? '';
                  final isSaving = _savingStudents.contains(idStudent);

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  fullName.isNotEmpty ? fullName : "Student #$idStudent",
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.blueGrey.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  "Indeks: $indeks",
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "Obecna ocena: ${existingOcena.isNotEmpty ? existingOcena : 'Brak oceny'}",
                            style: TextStyle(
                              color: existingOcena.isNotEmpty ? Colors.green : Colors.grey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _selectedGrades[idStudent] ?? 'Dostateczny',
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: "Ocena",
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  ),
                                  items: _skalaOcen
                                      .map((o) => DropdownMenuItem<String>(
                                    value: o,
                                    child: Text(o, overflow: TextOverflow.ellipsis),
                                  ))
                                      .toList(),
                                  onChanged: isSaving
                                      ? null
                                      : (val) {
                                    if (val != null) {
                                      setState(() {
                                        _selectedGrades[idStudent] = val;
                                      });
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                height: 48,
                                width: 48,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.orange,
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  onPressed: isSaving ? null : () => _saveGrade(idStudent),
                                  child: isSaving
                                      ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                      : const Icon(Icons.add, size: 24),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
          ],
        ),
      ),
    );
  }
}