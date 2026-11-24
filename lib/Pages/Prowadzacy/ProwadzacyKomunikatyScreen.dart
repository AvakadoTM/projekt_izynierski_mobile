import 'package:flutter/material.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class ProwadzacyKomunikatyScreen extends StatefulWidget {
  const ProwadzacyKomunikatyScreen({super.key});

  @override
  State<ProwadzacyKomunikatyScreen> createState() => _ProwadzacyKomunikatyScreenState();
}

class _ProwadzacyKomunikatyScreenState extends State<ProwadzacyKomunikatyScreen> {
  final ApiService _apiService = ApiService();

  bool _isLoading = true;
  bool _isSending = false;
  String? _errorMessage;

  List<dynamic> _kierunki = [];
  List<dynamic> _kursy = [];
  List<dynamic> _grupy = [];

  String _selectedAdresat = 'kierunek';
  int? _selectedOdbiorcaId;

  final TextEditingController _studentIndexCtrl = TextEditingController();
  final TextEditingController _tematCtrl = TextEditingController();
  final TextEditingController _trescCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadFormData();
  }

  @override
  void dispose() {
    _studentIndexCtrl.dispose();
    _tematCtrl.dispose();
    _trescCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFormData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final rawData = await _apiService.fetchProwadzacyKomunikatyData();
      if (!mounted) return;

      final data = Map<String, dynamic>.from(rawData as Map);
      setState(() {
        _kierunki = data['kierunki'] ?? [];
        _kursy = data['kursy'] ?? [];
        _grupy = data['grupy'] ?? [];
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

  int _extractId(dynamic item, List<String> possibleKeys) {
    if (item is Map) {
      for (final key in possibleKeys) {
        if (item[key] != null) {
          final parsed = int.tryParse(item[key].toString());
          if (parsed != null && parsed > 0) return parsed;
        }
      }
      for (final entry in item.entries) {
        if (entry.key.toString().toLowerCase().startsWith('id') && entry.value != null) {
          final parsed = int.tryParse(entry.value.toString());
          if (parsed != null && parsed > 0) return parsed;
        }
      }
    }
    return 0;
  }

  List<DropdownMenuItem<int>> _buildOdbiorcaItems() {
    final Set<int> seenIds = {};
    final List<DropdownMenuItem<int>> items = [];

    switch (_selectedAdresat) {
      case 'kierunek':
        for (final item in _kierunki) {
          final id = _extractId(item, ['idKierunek', 'id']);
          if (id <= 0 || seenIds.contains(id)) continue;
          seenIds.add(id);

          final nazwa = item['nazwa']?.toString() ?? 'Kierunek #$id';
          items.add(DropdownMenuItem<int>(
            value: id,
            child: Text(nazwa, overflow: TextOverflow.ellipsis),
          ));
        }
        break;

      case 'kurs':
        for (final item in _kursy) {
          final id = _extractId(item, ['idkurs', 'idKurs', 'id']);
          if (id <= 0 || seenIds.contains(id)) continue;
          seenIds.add(id);

          final nazwa = item['nazwa']?.toString() ?? 'Kurs #$id';
          final kod = item['kod']?.toString() ?? '';
          final label = kod.isNotEmpty ? "$nazwa ($kod)" : nazwa;
          items.add(DropdownMenuItem<int>(
            value: id,
            child: Text(label, overflow: TextOverflow.ellipsis),
          ));
        }
        break;

      case 'grupa':
        for (final item in _grupy) {
          final id = _extractId(item, ['idGrupaStudenta', 'idGrupa_studenta', 'idGrupa', 'id']);
          if (id <= 0 || seenIds.contains(id)) continue;
          seenIds.add(id);

          final nazwa = item['nazwa']?.toString() ??
              item['numerGrupy']?.toString() ??
              'Grupa #$id';
          final typ = item['typ']?.toString() ?? item['typGrupy']?.toString() ?? '';
          final label = typ.isNotEmpty ? "$nazwa ($typ)" : nazwa;
          items.add(DropdownMenuItem<int>(
            value: id,
            child: Text(label, overflow: TextOverflow.ellipsis),
          ));
        }
        break;
    }

    return items;
  }

  String _getDropdownLabel() {
    switch (_selectedAdresat) {
      case 'kierunek':
        return 'Wybierz kierunek';
      case 'kurs':
        return 'Wybierz kurs';
      case 'grupa':
        return 'Wybierz grupę';
      default:
        return 'Wybierz odbiorcę';
    }
  }

  Future<void> _sendKomunikat() async {
    final tytul = _tematCtrl.text.trim();
    final tresc = _trescCtrl.text.trim();

    dynamic targetId;
    if (_selectedAdresat == 'student') {
      final indexText = _studentIndexCtrl.text.trim();
      if (indexText.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Wpisz numer indeksu studenta!")),
        );
        return;
      }
      targetId = int.tryParse(indexText) ?? indexText;
    } else {
      if (_selectedOdbiorcaId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Wybierz odbiorcę z listy!")),
        );
        return;
      }
      targetId = _selectedOdbiorcaId;
    }

    if (tytul.isEmpty || tresc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Wpisz temat oraz treść komunikatu!")),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      await _apiService.wyslijKomunikatProwadzacy(
        targetType: _selectedAdresat,
        targetId: targetId,
        tytul: tytul,
        tresc: tresc,
      );

      if (!mounted) return;
      setState(() {
        _tematCtrl.clear();
        _trescCtrl.clear();
        _studentIndexCtrl.clear();
        _selectedOdbiorcaId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Komunikat został wysłany!"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Błąd: ${e.toString().replaceAll('Exception: ', '')}"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dropdownItems = _selectedAdresat != 'student' ? _buildOdbiorcaItems() : <DropdownMenuItem<int>>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text("Nowy komunikat"),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Błąd: $_errorMessage", textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadFormData,
                child: const Text("Spróbuj ponownie"),
              ),
            ],
          ),
        ),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Adresat",
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _buildAdresatChip("Kierunek", "kierunek"),
                _buildAdresatChip("Kurs", "kurs"),
                _buildAdresatChip("Grupa", "grupa"),
                _buildAdresatChip("Student", "student"),
              ],
            ),
            const SizedBox(height: 16),
            if (_selectedAdresat == 'student')
              TextField(
                controller: _studentIndexCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Numer indeksu studenta",
                  hintText: "Np. 100001",
                  prefixIcon: Icon(Icons.badge_outlined),
                  border: OutlineInputBorder(),
                ),
              )
            else
              DropdownButtonFormField<int>(
                value: dropdownItems.any((item) => item.value == _selectedOdbiorcaId)
                    ? _selectedOdbiorcaId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: _getDropdownLabel(),
                  border: const OutlineInputBorder(),
                ),
                items: dropdownItems,
                onChanged: (val) {
                  setState(() {
                    _selectedOdbiorcaId = val;
                  });
                },
              ),
            const SizedBox(height: 16),
            TextField(
              controller: _tematCtrl,
              decoration: const InputDecoration(
                labelText: "Temat",
                hintText: "Wpisz temat komunikatu...",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _trescCtrl,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: "Treść komunikatu",
                hintText: "Wpisz treść wiadomości dla studentów...",
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
                onPressed: _isSending ? null : _sendKomunikat,
                child: _isSending
                    ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
                    : const Text(
                  "Wyślij",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdresatChip(String label, String value) {
    final isSelected = _selectedAdresat == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: Colors.orange,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : null,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (selected) {
        if (selected && _selectedAdresat != value) {
          setState(() {
            _selectedAdresat = value;
            _selectedOdbiorcaId = null;
          });
        }
      },
    );
  }
}