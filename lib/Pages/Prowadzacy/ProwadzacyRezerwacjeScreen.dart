import 'package:flutter/material.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class ProwadzacyRezerwacjeScreen extends StatefulWidget {
  const ProwadzacyRezerwacjeScreen({super.key});

  @override
  State<ProwadzacyRezerwacjeScreen> createState() => _ProwadzacyRezerwacjeScreenState();
}

class _ProwadzacyRezerwacjeScreenState extends State<ProwadzacyRezerwacjeScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<dynamic>> _rezerwacjeFuture;

  final List<String> _typyRezerwacji = [
    'Egzamin',
    'Zaliczenie',
    'Odrabianie',
    'Poprawa',
    'Inne',
  ];

  @override
  void initState() {
    super.initState();
    _loadRezerwacje();
  }

  void _loadRezerwacje() {
    setState(() {
      _rezerwacjeFuture = _apiService.fetchProwadzacyRezerwacje();
    });
  }

  Color _getStatusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('zatwierdzon') || s.contains('zaakceptowan')) {
      return Colors.green;
    } else if (s.contains('odrzucon')) {
      return Colors.red;
    }
    return Colors.orange;
  }

  Future<void> _deleteRezerwacja(int idRezerwacja) async {
    try {
      await _apiService.usunRezerwacjeSali(idRezerwacja);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rezerwacja została usunięta'),
          backgroundColor: Colors.green,
        ),
      );
      _loadRezerwacje();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Błąd: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showCreateRezerwacjaModal() async {
    try {
      final rawForm = await _apiService.fetchRezerwacjaFormData();
      if (!mounted) return;

      final formData = Map<String, dynamic>.from(rawForm as Map);
      final List<dynamic> budynki = formData['budynki'] ?? [];
      final List<dynamic> wszystkieSale = formData['sali'] ?? [];
      final List<dynamic> zajecia = formData['zajecia'] ?? [];

      final dataCtrl = TextEditingController();
      final godPoczCtrl = TextEditingController();
      final godKonCtrl = TextEditingController();

      int? selectedBudynekId = budynki.isNotEmpty
          ? int.tryParse(budynki.first['idBudynek'].toString())
          : null;

      List<dynamic> filteredSale = wszystkieSale
          .where((s) => int.tryParse(s['Budynek_idBudynek'].toString()) == selectedBudynekId)
          .toList();

      int? selectedSalaId = filteredSale.isNotEmpty
          ? int.tryParse(filteredSale.first['idSala'].toString())
          : null;

      String selectedTyp = _typyRezerwacji.first;
      bool dlaKonkretnychZajec = false;
      int? selectedZajecieId = zajecia.isNotEmpty
          ? int.tryParse((zajecia.first['idZajęcie'] ?? zajecia.first['idZajecie'] ?? 0).toString())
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
              Future<void> pickDate() async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: now,
                  firstDate: now,
                  lastDate: DateTime(now.year + 2),
                );
                if (picked != null) {
                  setModalState(() {
                    dataCtrl.text =
                    "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
                  });
                }
              }

              Future<void> pickTime(TextEditingController targetCtrl) async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: const TimeOfDay(hour: 10, minute: 0),
                );
                if (picked != null) {
                  setModalState(() {
                    targetCtrl.text =
                    "${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}:00";
                  });
                }
              }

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
                        "Nowa rezerwacja sali",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: dataCtrl,
                        readOnly: true,
                        onTap: pickDate,
                        decoration: const InputDecoration(
                          labelText: "Data",
                          hintText: "YYYY-MM-DD",
                          suffixIcon: Icon(Icons.calendar_today),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: godPoczCtrl,
                              readOnly: true,
                              onTap: () => pickTime(godPoczCtrl),
                              decoration: const InputDecoration(
                                labelText: "Godzina rozpoczęcia",
                                suffixIcon: Icon(Icons.access_time),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: godKonCtrl,
                              readOnly: true,
                              onTap: () => pickTime(godKonCtrl),
                              decoration: const InputDecoration(
                                labelText: "Godzina zakończenia",
                                suffixIcon: Icon(Icons.access_time),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        value: selectedBudynekId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: "Budynek",
                          border: OutlineInputBorder(),
                        ),
                        items: budynki.map((b) {
                          final id = int.tryParse(b['idBudynek'].toString()) ?? 0;
                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(b['nazwa']?.toString() ?? '', overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setModalState(() {
                            selectedBudynekId = val;
                            filteredSale = wszystkieSale
                                .where((s) => int.tryParse(s['Budynek_idBudynek'].toString()) == val)
                                .toList();
                            selectedSalaId = filteredSale.isNotEmpty
                                ? int.tryParse(filteredSale.first['idSala'].toString())
                                : null;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        value: selectedSalaId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: "Sala",
                          border: OutlineInputBorder(),
                        ),
                        items: filteredSale.map((s) {
                          final id = int.tryParse(s['idSala'].toString()) ?? 0;
                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text("Sala ${s['numerSali'] ?? ''}"),
                          );
                        }).toList(),
                        onChanged: (val) => setModalState(() => selectedSalaId = val),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: selectedTyp,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: "Typ rezerwacji",
                          border: OutlineInputBorder(),
                        ),
                        items: _typyRezerwacji
                            .map((t) => DropdownMenuItem<String>(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => selectedTyp = val);
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text("Dla konkretnych zajęć"),
                        value: dlaKonkretnychZajec,
                        onChanged: (val) {
                          setModalState(() {
                            dlaKonkretnychZajec = val ?? false;
                          });
                        },
                      ),
                      if (dlaKonkretnychZajec) ...[
                        const SizedBox(height: 4),
                        DropdownButtonFormField<int>(
                          value: selectedZajecieId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: "Wybierz zajęcie",
                            border: OutlineInputBorder(),
                          ),
                          items: zajecia.map((z) {
                            final id = int.tryParse((z['idZajęcie'] ?? z['idZajecie'] ?? 0).toString()) ?? 0;
                            final nazwa = z['NazwaPrzedmiotu']?.toString() ?? 'Przedmiot';
                            final typ = z['TypZajec']?.toString() ?? '';
                            final label = typ.isNotEmpty ? "$nazwa, $typ" : nazwa;
                            return DropdownMenuItem<int>(
                              value: id,
                              child: Text(label, overflow: TextOverflow.ellipsis),
                            );
                          }).toList(),
                          onChanged: (val) => setModalState(() => selectedZajecieId = val),
                        ),
                      ],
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
                          if (dataCtrl.text.isEmpty ||
                              godPoczCtrl.text.isEmpty ||
                              godKonCtrl.text.isEmpty ||
                              selectedBudynekId == null ||
                              selectedSalaId == null ||
                              (dlaKonkretnychZajec && selectedZajecieId == null)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Wypełnij wszystkie pola!")),
                            );
                            return;
                          }

                          setModalState(() => isSaving = true);
                          try {
                            await _apiService.stworzRezerwacjeSali(
                              data: dataCtrl.text,
                              godpocz: godPoczCtrl.text,
                              godkon: godKonCtrl.text,
                              budynekId: selectedBudynekId!,
                              salaId: selectedSalaId!,
                              typ: selectedTyp,
                              zajecieId: dlaKonkretnychZajec ? selectedZajecieId : null,
                            );
                            if (!mounted) return;
                            Navigator.pop(modalContext);
                            _loadRezerwacje();
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text("Wniosek o rezerwację sali został wysłany!"),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            setModalState(() => isSaving = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Błąd: ${e.toString().replaceAll('Exception: ', '')}"),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                        child: isSaving
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                            : const Text("Wyślij", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
        SnackBar(
          content: Text("Błąd: ${e.toString().replaceAll('Exception: ', '')}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Moje rezerwacje sal"),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        onPressed: _showCreateRezerwacjaModal,
        icon: const Icon(Icons.add),
        label: const Text("Zarezerwuj salę"),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadRezerwacje(),
        child: FutureBuilder<List<dynamic>>(
          future: _rezerwacjeFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text("Błąd: ${snapshot.error}"));
            }

            final rezerwacje = snapshot.data ?? [];
            if (rezerwacje.isEmpty) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.35),
                  const Center(
                    child: Text(
                      "Brak zarezerwowanych sal",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
                    ),
                  ),
                ],
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.only(left: 12, right: 12, top: 12, bottom: 80),
              itemCount: rezerwacje.length,
              itemBuilder: (context, index) {
                final item = rezerwacje[index];
                final idRezerwacja = int.tryParse(item['idRezerwacja'].toString()) ?? 0;
                final data = item['data']?.toString() ?? '-';
                final godzPocz = item['GodzinaRozpoczecia']?.toString() ?? '';
                final godzKon = item['GodzinaZakonczenia']?.toString() ?? '';
                final budynek = item['nazwa']?.toString() ?? '-';
                final sala = item['numerSali']?.toString() ?? '-';
                final status = item['statusRezerwacji']?.toString() ?? 'Wysłana';
                final typ = item['typRezerwacji']?.toString() ?? item['typ']?.toString() ?? '';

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
                            Row(
                              children: [
                                const Icon(Icons.calendar_today, size: 16, color: Colors.orange),
                                const SizedBox(width: 6),
                                Text(
                                  data,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _getStatusColor(status),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                status,
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.access_time, size: 16, color: Colors.grey),
                            const SizedBox(width: 6),
                            Text("$godzPocz - $godzKon"),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                "$budynek, sala $sala",
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        if (typ.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.label_outline, size: 16, color: Colors.grey),
                              const SizedBox(width: 6),
                              Text(
                                "Typ: $typ",
                                style: const TextStyle(fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ],
                        const Divider(height: 20),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => _deleteRezerwacja(idRezerwacja),
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const Text("Usuń"),
                          ),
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