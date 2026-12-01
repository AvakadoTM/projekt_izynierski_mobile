import 'package:flutter/material.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final ApiService _apiService = ApiService();

  Map<String, dynamic>? _ostatniePowiadomienie;
  Map<String, dynamic>? _aktualneZadanie;
  bool _loadingDashboard = true;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    try {
      final data = await _apiService.fetchStudentDashboard();
      if (!mounted) return;
      setState(() {
        _ostatniePowiadomienie = data['powiadomienie'] is Map
            ? Map<String, dynamic>.from(data['powiadomienie'])
            : null;
        _aktualneZadanie = data['zadanie'] is Map
            ? Map<String, dynamic>.from(data['zadanie'])
            : null;
        _loadingDashboard = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingDashboard = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () {
                Navigator.pushNamed(context, '/Profil');
              },
              icon: const Icon(Icons.person_2_rounded),
            ),
            const Text("Moja Uczelnia", style: TextStyle(fontSize: 22)),
            IconButton(
              onPressed: () async {
                await _apiService.logout();
                if (context.mounted) {
                  Navigator.pushNamedAndRemoveUntil(
                      context, '/Login', (route) => false);
                }
              },
              icon: const Icon(Icons.exit_to_app),
            )
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboard,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            if (!_loadingDashboard &&
                (_ostatniePowiadomienie != null || _aktualneZadanie != null)) ...[
              if (_ostatniePowiadomienie != null)
                _buildInfoCard(
                  icon: Icons.notifications_active_outlined,
                  accentColor: Colors.orange,
                  badge: 'Powiadomienie',
                  title: _ostatniePowiadomienie!['temat']?.toString() ??
                      'Nowe powiadomienie',
                  subtitle: _ostatniePowiadomienie!['tresc']?.toString() ?? '',
                  onTap: () => Navigator.pushNamed(context, '/Komunikaty'),
                ),
              if (_aktualneZadanie != null)
                _buildTaskCard(_aktualneZadanie!),
              const SizedBox(height: 8),
            ],
            _buildMenuButton(
              context,
              iconData: Icons.stars_outlined,
              title: "Moje oceny",
              onPressed: () => Navigator.pushNamed(context, '/Oceny'),
            ),
            _buildMenuButton(
              context,
              iconData: Icons.money_outlined,
              title: "Moje finansy",
              onPressed: () => Navigator.pushNamed(context, '/Finansy'),
            ),
            _buildMenuButton(
              context,
              iconData: Icons.mail_outlined,
              title: "Komunikaty",
              onPressed: () => Navigator.pushNamed(context, '/Komunikaty'),
            ),
            _buildMenuButton(
              context,
              iconData: Icons.my_library_books_outlined,
              title: "EPodanie",
              onPressed: () => Navigator.pushNamed(context, '/EPodania'),
            ),
            _buildMenuButton(
              context,
              iconData: Icons.handshake_outlined,
              title: "Konsultacje",
              onPressed: () => Navigator.pushNamed(context, '/Konsultacje'),
            ),
            _buildMenuButton(
              context,
              iconData: Icons.book_outlined,
              title: "Moje kursy",
              onPressed: () => Navigator.pushNamed(context, '/Przedmioty'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 1) Navigator.pushNamed(context, '/Plan');
          if (index == 2) Navigator.pushNamed(context, '/Map');
          if (index == 3) Navigator.pushNamed(context, '/Ustawienia');
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Plan'),
          BottomNavigationBarItem(icon: Icon(Icons.map_outlined), label: 'Mapa'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), label: 'Opcje'),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required Color accentColor,
    required String badge,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: accentColor.withValues(alpha: 0.4)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: accentColor.withValues(alpha: 0.15),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      badge.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(fontSize: 13, color: Colors.grey),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTaskCard(Map<String, dynamic> zadanie) {
    final nazwaZadania =
        zadanie['nazwaZadania']?.toString() ?? 'Aktualne zadanie';
    final kursNazwa = (zadanie['kurs'] is Map)
        ? (zadanie['kurs']['nazwa']?.toString() ?? '')
        : '';
    final termin = zadanie['TerminOddania']?.toString() ?? '';
    final status = (zadanie['pivot'] is Map)
        ? (zadanie['pivot']['status']?.toString() ?? 'Nie wysłane')
        : 'Nie wysłane';

    final isSent = status == 'Wysłane' || status == 'Ocenione';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.blue.withValues(alpha: 0.4)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.pushNamed(context, '/Przedmioty'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'AKTUALNE ZADANIE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: (isSent ? Colors.green : Colors.amber)
                          .withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isSent ? Colors.green : Colors.amber[800],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                nazwaZadania,
                style:
                const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (kursNazwa.isNotEmpty)
                    Flexible(
                      child: Text(
                        kursNazwa,
                        style:
                        const TextStyle(fontSize: 12, color: Colors.grey),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  if (termin.isNotEmpty)
                    Text(
                      'Termin: ${termin.length >= 16 ? termin.substring(0, 16) : termin}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuButton(BuildContext context,
      {required IconData iconData,
        required String title,
        required VoidCallback onPressed}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          alignment: Alignment.centerLeft,
        ),
        onPressed: onPressed,
        child: Row(
          children: [
            Icon(iconData, size: 24),
            const SizedBox(width: 16),
            Text(title,
                style:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}