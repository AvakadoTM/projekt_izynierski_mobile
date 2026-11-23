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
  List<dynamic> _studenci = [];

  String _selectedAdresat = 'kierunek';
  int? _selectedOdbiorcaId;

  final TextEditingController _tematCtrl = TextEditingController();
  final TextEditingController _trescCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadFormData();
  }

  @override
  void dispose() {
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
        _studenci = data['studenci'] ?? [];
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

  List<DropdownMenuItem<int>> _buildOdbiorcaItems() {
    switch (_selectedAdresat) {
      case 'kierunek':
        return _kierunki.map((item) {
          final id = int.tryParse((item['idKierunek'] ?? item['id'] ?? 0).toString()) ?? 0;
          final nazwa = item['nazwa']?.toString() ?? 'Kierunek #$id';
          return DropdownMenuItem<int>(
            value: id,
            child: Text(nazwa, overflow: TextOverflow.ellipsis),
          );
        }).toList();

      case 'kurs':
        return _kursy.map((item) {
          final id = int.tryParse((item['idkurs'] ?? item['idKurs'] ?? item['id'] ?? 0).toString()) ?? 0;
          final nazwa = item['nazwa']?.toString() ?? 'Kurs #$id';
          final kod = item['kod']?.toString() ?? '';
          final label = kod.isNotEmpty ? "$nazwa ($kod)" : nazwa;
          return DropdownMenuItem<int>(
            value: id,
            child: Text(label, overflow: TextOverflow.ellipsis),
          );
        }).toList();

      case 'grupa':
        return _grupy.map((item) {
          final id = int.tryParse((item['idGrupa'] ?? item['id'] ?? 0).toString()) ?? 0;
          final nazwa = item['nazwa']?.toString() ?? item['numerGrupy']?.toString() ?? 'Grupa #$id';
          return DropdownMenuItem<int>(
            value: id,
            child: Text(nazwa, overflow: TextOverflow.ellipsis),
          );
        }).toList();

      case 'student':
        return _studenci.map((item) {
          final id = int.tryParse((item['idStudent'] ?? item['id'] ?? 0).toString()) ?? 0;
          final indeks = item['index']?.toString() ?? '';
          final user = item['user'] ?? {};
          final name = "${user['name'] ?? item['name'] ?? ''} ${user['surname'] ?? item['surname'] ?? ''}".trim();
          final label = indeks.isNotEmpty ? "$indeks - $name" : name;
          return DropdownMenuItem<int>(
            value: id,
            child: Text(label.isNotEmpty ? label : 'Student #$id', overflow: TextOverflow.ellipsis),
          );
        }).toList();

      default:
        return [];
    }
  }

  String _getDropdownLabel() {
    switch (_selectedAdresat) {
      case 'kierunek':
        return 'Wybierz kierunek';
      case 'kurs':
        return 'Wybierz kurs';
      case 'grupa':
        return 'Wybierz grupę';
      case 'student':
        return 'Wybierz studenta';
      default:
        return 'Wybierz odbiorcę';
    }
  }

  Future<void> _sendKomunikat() async {
    final temat = _tematCtrl.text.trim();
    final tresc = _trescCtrl.text.trim();

    if (_selectedOdbiorcaId == null || temat.isEmpty || tresc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Wypełnij wszystkie pola i wybierz odbiorcę!")),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      await _apiService.wyslijKomunikatProwadzacy(
        adresat: _selectedAdresat,
        odbiorcaId: _selectedOdbiorcaId!,
        temat: temat,
        tresc: tresc,
      );

      if (!mounted) return;
      setState(() {
        _tematCtrl.clear();
        _trescCtrl.clear();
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
    final dropdownItems = _buildOdbiorcaItems();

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