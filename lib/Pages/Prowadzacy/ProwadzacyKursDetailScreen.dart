import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:projekt_izynierski/Pages/Prowadzacy/SprawdzenieZadaniaScreen.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class ProwadzacyKursDetailScreen extends StatefulWidget {
  final int idKurs;
  final String nazwaKursu;

  const ProwadzacyKursDetailScreen({
    super.key,
    required this.idKurs,
    required this.nazwaKursu,
  });

  @override
  State<ProwadzacyKursDetailScreen> createState() => _ProwadzacyKursDetailScreenState();
}

class _ProwadzacyKursDetailScreenState extends State<ProwadzacyKursDetailScreen> {
  final ApiService _apiService = ApiService();
  late Future<dynamic> _detailsFuture;

  bool _isEditingMaterials = false;
  List<String> _newMaterialPaths = [];
  bool _isUploadingMaterials = false;

  bool _isEditingZadania = false;
  final _zadanieNazwaCtrl = TextEditingController();
  final _zadanieOpisCtrl = TextEditingController();
  final _zadanieTerminCtrl = TextEditingController();
  bool _czyNaOcene = true;
  bool _isSavingZadanie = false;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  @override
  void dispose() {
    _zadanieNazwaCtrl.dispose();
    _zadanieOpisCtrl.dispose();
    _zadanieTerminCtrl.dispose();
    super.dispose();
  }

  void _loadDetails() {
    setState(() {
      _detailsFuture = _apiService.fetchProwadzacyKursDetails(widget.nazwaKursu, widget.idKurs);
    });
  }

  Future<void> _pickMaterials() async {
    final files = await openFiles();
    if (files.isNotEmpty) {
      setState(() {
        for (var f in files) {
          if (!_newMaterialPaths.contains(f.path)) {
            _newMaterialPaths.add(f.path);
          }
        }
      });
    }
  }

  Future<void> _uploadMaterials() async {
    if (_newMaterialPaths.isEmpty) return;
    setState(() => _isUploadingMaterials = true);
    try {
      await _apiService.dodajMaterialyKursu(widget.idKurs, _newMaterialPaths);
      if (!mounted) return;
      setState(() {
        _newMaterialPaths.clear();
        _isEditingMaterials = false;
      });
      _loadDetails();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Materiały zostały dodane"), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Błąd: $e"), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isUploadingMaterials = false);
    }
  }

  Future<void> _deleteMaterial(int idPlik) async {
    try {
      await _apiService.usunMaterialKursu(widget.idKurs, idPlik);
      if (!mounted) return;
      _loadDetails();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Materiał usunięty"), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Błąd: $e"), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _selectTerminDate() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: DateTime(now.year + 3),
    );
    if (pickedDate != null) {
      final formatted =
          "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')} 23:59:00";
      setState(() {
        _zadanieTerminCtrl.text = formatted;
      });
    }
  }

  Future<void> _createZadanie() async {
    if (_zadanieNazwaCtrl.text.trim().isEmpty || _zadanieTerminCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Podaj nazwę zadania i termin oddania!")),
      );
      return;
    }

    setState(() => _isSavingZadanie = true);
    try {
      await _apiService.dodajZadanieKursu(
        kursId: widget.idKurs,
        nazwaZadania: _zadanieNazwaCtrl.text.trim(),
        opis: _zadanieOpisCtrl.text.trim(),
        termin: _zadanieTerminCtrl.text.trim(),
        czyNaOcene: _czyNaOcene,
      );
      if (!mounted) return;
      setState(() {
        _zadanieNazwaCtrl.clear();
        _zadanieOpisCtrl.clear();
        _zadanieTerminCtrl.clear();
        _isEditingZadania = false;
      });
      _loadDetails();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Zadanie zostało dodane"), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Błąd: $e"), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSavingZadanie = false);
    }
  }

  Future<void> _deleteZadanie(int idZadanie) async {
    try {
      await _apiService.usunZadanieKursu(widget.idKurs, idZadanie);
      if (!mounted) return;
      _loadDetails();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Zadanie usunięte"), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Błąd: $e"), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _removeStudent(int idStudent) async {
    try {
      await _apiService.usunStudentaZKursu(idStudent, widget.idKurs);
      if (!mounted) return;
      _loadDetails();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Student usunięty z kursu"), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Błąd: $e"), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.nazwaKursu),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: "Materiały"),
              Tab(text: "Zadania"),
              Tab(text: "Dodatkowa informacja"),
              Tab(text: "Użytkownicy"),
            ],
          ),
        ),
        body: FutureBuilder<dynamic>(
          future: _detailsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text("Błąd: ${snapshot.error}"));
            }

            final data = Map<String, dynamic>.from(snapshot.data as Map);
            final kurs = data['kurs'] ?? {};
            final List<dynamic> materialy = data['materialy'] ?? [];
            final List<dynamic> zadania = data['zadania'] ?? [];
            final przedmiot = data['przedmiot'] ?? {};
            final sylabus = data['sylabus'] ?? {};
            final List<dynamic> literatura = data['literatura'] ?? [];
            final List<dynamic> studenci = data['studenci'] ?? [];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  color: Colors.black12,
                  child: Text(
                    "Kod do kursu: ${kurs['kod'] ?? '-'}",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildMaterialyTab(materialy),
                      _buildZadaniaTab(zadania),
                      _buildInfoTab(przedmiot, sylabus, literatura),
                      _buildStudenciTab(studenci),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMaterialyTab(List<dynamic> materialy) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (_isEditingMaterials && _newMaterialPaths.isNotEmpty) ...[
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                onPressed: _isUploadingMaterials ? null : _uploadMaterials,
                child: Text(_isUploadingMaterials ? "Zapisywanie..." : "Zapisz zmiany"),
              ),
              const SizedBox(width: 8),
            ],
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _isEditingMaterials ? Colors.red : Colors.orange,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                setState(() {
                  _isEditingMaterials = !_isEditingMaterials;
                  if (!_isEditingMaterials) _newMaterialPaths.clear();
                });
              },
              child: Text(_isEditingMaterials ? "Zakończ edytowanie" : "Edytuj"),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_isEditingMaterials) ...[
          OutlinedButton.icon(
            onPressed: _pickMaterials,
            icon: const Icon(Icons.upload_file),
            label: const Text("Wybierz pliki z urządzenia"),
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
          if (_newMaterialPaths.isNotEmpty) ...[
            const SizedBox(height: 8),
            ..._newMaterialPaths.asMap().entries.map((entry) {
              final fileName = entry.value.split(RegExp('[/\\\\]')).last;
              return Card(
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.attach_file, color: Colors.orange),
                  title: Text(fileName, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () => setState(() => _newMaterialPaths.removeAt(entry.key)),
                  ),
                ),
              );
            }),
          ],
          const Divider(height: 24),
        ],
        if (materialy.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 32),
            child: Center(child: Text("Brak materiałów", style: TextStyle(color: Colors.grey))),
          )
        else
          ...materialy.map((m) {
            final nazwa = m['nazwa']?.toString() ?? '';
            final fileName = nazwa.split('/').last;
            final idPlik = int.tryParse(m['idPlik'].toString()) ?? 0;

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                leading: const Icon(Icons.insert_drive_file),
                title: Text(fileName, overflow: TextOverflow.ellipsis),
                trailing: _isEditingMaterials
                    ? TextButton(
                  onPressed: () => _deleteMaterial(idPlik),
                  child: const Text("Usuń", style: TextStyle(color: Colors.red)),
                )
                    : IconButton(
                  icon: const Icon(Icons.download, color: Colors.blue),
                  onPressed: () async {
                    try {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Pobieranie: $fileName...')),
                      );
                      final saved = await _apiService.downloadPublicFile(nazwa, defaultFolder: 'materialy');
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
              ),
            );
          }),
      ],
    );
  }

  Widget _buildZadaniaTab(List<dynamic> zadania) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _isEditingZadania ? Colors.red : Colors.orange,
              foregroundColor: Colors.white,
            ),
            onPressed: () => setState(() => _isEditingZadania = !_isEditingZadania),
            child: Text(_isEditingZadania ? "Zakończ edytowanie" : "Edytuj"),
          ),
        ),
        const SizedBox(height: 12),
        if (_isEditingZadania) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text("Dodaj nowe zadanie", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _zadanieNazwaCtrl,
                    decoration: const InputDecoration(labelText: "Nazwa zadania", border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _zadanieOpisCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: "Opis", border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _zadanieTerminCtrl,
                    readOnly: true,
                    onTap: _selectTerminDate,
                    decoration: const InputDecoration(
                      labelText: "Termin oddania",
                      suffixIcon: Icon(Icons.calendar_today),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text("Czy na ocenę?"),
                    value: _czyNaOcene,
                    onChanged: (val) => setState(() => _czyNaOcene = val ?? true),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                    onPressed: _isSavingZadanie ? null : _createZadanie,
                    child: Text(_isSavingZadanie ? "Zapisywanie..." : "Zapisz zadanie"),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (zadania.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 32),
            child: Center(child: Text("Brak zadań w tym kursie", style: TextStyle(color: Colors.grey))),
          )
        else
          ...zadania.map((z) {
            final idZadanie = int.tryParse(z['idZadanie'].toString()) ?? 0;
            final nazwa = z['nazwaZadania']?.toString() ?? 'Zadanie';
            final termin = z['TerminOddania']?.toString() ?? '';

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                title: Text(nazwa, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: termin.isNotEmpty ? Text("Termin: $termin") : null,
                trailing: _isEditingZadania
                    ? TextButton(
                  onPressed: () => _deleteZadanie(idZadanie),
                  child: const Text("Usuń", style: TextStyle(color: Colors.red)),
                )
                    : const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: _isEditingZadania
                    ? null
                    : () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SprawdzenieZadaniaScreen(
                        idZadanie: idZadanie,
                        nazwaZadania: nazwa,
                      ),
                    ),
                  );
                },
              ),
            );
          }),
      ],
    );
  }

  Widget _buildInfoTab(dynamic przedmiot, dynamic sylabus, List<dynamic> literatura) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text("Informacje o przedmiocie", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Przedmiot: ${przedmiot['nazwa'] ?? '-'}"),
                Text("Semestr: ${przedmiot['semestr'] ?? przedmiot['Semester'] ?? '-'}"),
                Text("ECTS: ${przedmiot['ECTS'] ?? '-'}"),
                Text("Liczba godzin: ${przedmiot['liczbaGodzin'] ?? '-'}"),
                Text("Egzamin: ${(przedmiot['czyEgzamin'] == 1 || przedmiot['czyEgzamin'] == true) ? 'Tak' : 'Nie'}"),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text("Opis przedmiotu", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(sylabus['opis']?.toString() ?? 'Brak opisu'),
          ),
        ),
        const SizedBox(height: 16),
        const Text("Warunki zaliczenia", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(sylabus['warunkiZaliczenia']?.toString() ?? 'Brak danych'),
          ),
        ),
        const SizedBox(height: 16),
        const Text("Literatura", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (literatura.isEmpty)
          const Text("Brak literatury", style: TextStyle(color: Colors.grey))
        else
          ...literatura.map((lit) => Card(
            child: ListTile(
              title: Text(lit['tytul']?.toString() ?? ''),
              subtitle: Text(lit['autor']?.toString() ?? lit['opis']?.toString() ?? ''),
            ),
          )),
      ],
    );
  }

  Widget _buildStudenciTab(List<dynamic> studenci) {
    if (studenci.isEmpty) {
      return const Center(child: Text("Brak zapisanych studentów", style: TextStyle(color: Colors.grey)));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: studenci.length,
      itemBuilder: (context, index) {
        final s = studenci[index];
        final user = s['user'] ?? {};
        final idStudent = int.tryParse(s['idStudent'].toString()) ?? 0;
        final indeks = s['index']?.toString() ?? '-';
        final fullName = "${user['name'] ?? ''} ${user['surname'] ?? ''}".trim();

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: CircleAvatar(child: Text(indeks)),
            title: Text(fullName.isNotEmpty ? fullName : "Student #$idStudent"),
            subtitle: Text("Indeks: $indeks"),
            trailing: TextButton(
              onPressed: () => _removeStudent(idStudent),
              child: const Text("Usuń", style: TextStyle(color: Colors.red)),
            ),
          ),
        );
      },
    );
  }
}