import 'package:flutter/material.dart';
import 'package:projekt_izynierski/Pages/Prowadzacy/ProwadzacyKursDetailScreen.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class ProwadzacyKursyScreen extends StatefulWidget {
  const ProwadzacyKursyScreen({super.key});

  @override
  State<ProwadzacyKursyScreen> createState() => _ProwadzacyKursyScreenState();
}

class _ProwadzacyKursyScreenState extends State<ProwadzacyKursyScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<dynamic>> _kursyFuture;

  @override
  void initState() {
    super.initState();
    _loadKursy();
  }

  void _loadKursy() {
    setState(() {
      _kursyFuture = _apiService.fetchProwadzacyKursy();
    });
  }

  Future<void> _showCreateKursDialog() async {
    try {
      final formData = await _apiService.fetchTworzenieKursuData();
      if (!mounted) return;

      final List<dynamic> przedmioty = formData['przedmioty'] ?? [];
      final List<dynamic> kierunki = formData['kierunki'] ?? [];

      final nazwaCtrl = TextEditingController();
      final kodCtrl = TextEditingController();
      final semesterCtrl = TextEditingController(text: '1');
      int? selectedPrzedmiot = przedmioty.isNotEmpty
          ? int.tryParse(przedmioty.first['idPrzedmiot'].toString())
          : null;
      int? selectedKierunek = kierunki.isNotEmpty
          ? int.tryParse(kierunki.first['idKierunek'].toString())
          : null;
      bool isSaving = false;

      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (modalContext) {
          return StatefulBuilder(
            builder: (context, setModalState) {
              return Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 20,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        "Utwórz nowy kurs",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: nazwaCtrl,
                        decoration: const InputDecoration(
                          labelText: "Nazwa kursu",
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: kodCtrl,
                        decoration: const InputDecoration(
                          labelText: "Kod kursu (np. BD0016)",
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: semesterCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: "Semestr",
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        value: selectedPrzedmiot,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: "Przedmiot",
                          border: OutlineInputBorder(),
                        ),
                        items: przedmioty.map((p) {
                          final id = int.tryParse(p['idPrzedmiot'].toString()) ?? 0;
                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(p['nazwa']?.toString() ?? ''),
                          );
                        }).toList(),
                        onChanged: (val) => setModalState(() => selectedPrzedmiot = val),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        value: selectedKierunek,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: "Kierunek",
                          border: OutlineInputBorder(),
                        ),
                        items: kierunki.map((k) {
                          final id = int.tryParse(k['idKierunek'].toString()) ?? 0;
                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(k['nazwa']?.toString() ?? ''),
                          );
                        }).toList(),
                        onChanged: (val) => setModalState(() => selectedKierunek = val),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: isSaving
                            ? null
                            : () async {
                          if (nazwaCtrl.text.trim().isEmpty ||
                              kodCtrl.text.trim().isEmpty ||
                              selectedPrzedmiot == null ||
                              selectedKierunek == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Wypełnij wszystkie pola!")),
                            );
                            return;
                          }
                          setModalState(() => isSaving = true);
                          try {
                            await _apiService.stworzKurs(
                              nazwa: nazwaCtrl.text.trim(),
                              kod: kodCtrl.text.trim(),
                              semester: int.tryParse(semesterCtrl.text.trim()) ?? 1,
                              przedmiotId: selectedPrzedmiot!,
                              kierunekId: selectedKierunek!,
                            );
                            if (!mounted) return;
                            Navigator.pop(modalContext);
                            _loadKursy();
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text("Kurs został utworzony!"),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            setModalState(() => isSaving = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Błąd: $e"), backgroundColor: Colors.red),
                            );
                          }
                        },
                        child: isSaving
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                            : const Text("Utwórz kurs", style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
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
    return Scaffold(
      appBar: AppBar(title: const Text("Moje kursy")),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        onPressed: _showCreateKursDialog,
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadKursy(),
        child: FutureBuilder<List<dynamic>>(
          future: _kursyFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text("Błąd: ${snapshot.error}"));
            }

            final kursy = snapshot.data ?? [];
            if (kursy.isEmpty) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.35),
                  const Center(
                    child: Text(
                      "Nie prowadzisz jeszcze żadnych kursów",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
                    ),
                  ),
                ],
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: kursy.length,
              itemBuilder: (context, index) {
                final kurs = kursy[index];
                final idKurs = int.tryParse((kurs['idkurs'] ?? kurs['idKurs'] ?? 0).toString()) ?? 0;
                final nazwa = kurs['nazwa']?.toString() ?? 'Kurs';
                final kod = kurs['kod']?.toString() ?? '';

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          nazwa,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        if (kod.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text("Kod: $kod", style: const TextStyle(color: Colors.grey)),
                        ],
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ProwadzacyKursDetailScreen(
                                  idKurs: idKurs,
                                  nazwaKursu: nazwa,
                                ),
                              ),
                            );
                          },
                          child: const Text("Otwórz kurs"),
                        ),
                      ],
                    ),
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