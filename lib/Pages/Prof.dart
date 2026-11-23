import 'package:flutter/material.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class Prof extends StatefulWidget {
  const Prof({super.key});

  @override
  State<Prof> createState() => _ProfState();
}

class _ProfState extends State<Prof> {
  final ApiService _apiService = ApiService();
  late Future<dynamic> _userDataFuture;

  @override
  void initState() {
    super.initState();
    _userDataFuture = _apiService.fetchMojeDane();
  }

  void _goBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/Home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mój Profil"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _goBack,
        ),
      ),
      body: FutureBuilder<dynamic>(
        future: _userDataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Błąd: ${snapshot.error}",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/Login',
                            (route) => false,
                      );
                    },
                    child: const Text("Zaloguj się ponownie!"),
                  ),
                ],
              ),
            );
          }

          if (snapshot.hasData) {
            final userData = Map<String, dynamic>.from(snapshot.data as Map);

            final String name = userData['name']?.toString() ?? '';
            final String surname = userData['surname']?.toString() ?? '';
            final String email = userData['email']?.toString() ?? '';
            final String role = userData['rol']?.toString() ?? 'Brak roli';
            final String phone = userData['numerTelefonu']?.toString() ?? 'Brak';
            final String birthDate = userData['DataUrodzenia']?.toString() ?? 'Brak';
            final String payoutAccount = userData['kontoBankowe']?.toString() ?? 'Brak';

            final bool isProwadzacy = role == 'Prowadzący';

            // Поля преподавателя
            final String tytulNaukowy = userData['TytulNaukowy']?.toString() ?? 'Brak';
            final String katedra = userData['katedra']?.toString() ?? 'Brak';

            // Поля студента (безопасное преобразование в String)
            final String studentCard = userData['index']?.toString() ?? 'Brak';
            final String wydzial = userData['wydzial']?.toString() ?? 'Brak';
            final String kierunek = userData['kierunek']?.toString() ?? 'Brak';
            final String? specjalizacja = userData['Specjalnosc']?.toString();
            final String rokStudiow = userData['rok']?.toString() ?? '-';
            final String semestr = userData['semester']?.toString() ?? '-';
            final String trybStudiow = userData['trybStudiow']?.toString() ?? 'Stacjonarne';

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Text(
                    isProwadzacy && tytulNaukowy != 'Brak' && tytulNaukowy.isNotEmpty
                        ? "$tytulNaukowy $name $surname"
                        : "$name $surname",
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    role.toUpperCase(),
                    style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Dane osobowe",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
                          ),
                          const Divider(),
                          _buildInfoRow("Email", email),
                          _buildInfoRow("Telefon", phone),
                          _buildInfoRow("Data urodzenia", birthDate),
                          _buildInfoRow("Konto do wypłat", payoutAccount),
                          const SizedBox(height: 20),
                          const Text(
                            "Dane akademickie",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
                          ),
                          const Divider(),
                          if (isProwadzacy) ...[
                            _buildInfoRow("Tytuł naukowy", tytulNaukowy),
                            _buildInfoRow("Katedra", katedra),
                          ] else ...[
                            _buildInfoRow("Nr legitymacji", studentCard),
                            _buildInfoRow("Wydział", wydzial),
                            _buildInfoRow("Kierunek", kierunek),
                            if (specjalizacja != null && specjalizacja.isNotEmpty)
                              _buildInfoRow("Specjalizacja", specjalizacja),
                            _buildInfoRow("Rok / Semestr", "$rokStudiow rok, $semestr semestr"),
                            _buildInfoRow("Tryb studiów", trybStudiow),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return const Center(child: Text("Brak danych"));
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}