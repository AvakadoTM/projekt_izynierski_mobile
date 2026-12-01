import 'package:flutter/material.dart';
import 'package:projekt_izynierski/DataModels/komunikat_model.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class ProwadzacyHome extends StatefulWidget {
  const ProwadzacyHome({super.key});

  @override
  State<ProwadzacyHome> createState() => _ProwadzacyHomeState();
}

class _ProwadzacyHomeState extends State<ProwadzacyHome> {
  final ApiService _apiService = ApiService();

  List<dynamic> _dzisiejszeZajecia = [];
  KomunikatModel? _ostatniePowiadomienie;
  bool _loadingDashboard = true;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    try {
      final results = await Future.wait([
        _apiService.fetchProwadzacyDashboard(),
        _apiService.fetchPowiadomienia(),
      ]);

      final dashboardData = results[0] as Map<String, dynamic>;
      final powiadomienia = results[1] as List<KomunikatModel>;

      final rawZajecia = dashboardData['zajecia'] is List
          ? dashboardData['zajecia'] as List
          : [];

      if (!mounted) return;
      setState(() {
        _dzisiejszeZajecia =
            rawZajecia.map((e) => Map<String, dynamic>.from(e)).toList();
        _ostatniePowiadomienie =
        powiadomienia.isNotEmpty ? powiadomienia.first : null;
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
            const Padding(
              padding: EdgeInsets.only(bottom: 8.0, left: 4.0),
              child: Text(
                "Panel prowadzącego",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
            ),
            if (!_loadingDashboard &&
                (_ostatniePowiadomienie != null ||
                    _dzisiejszeZajecia.isNotEmpty)) ...[
              if (_ostatniePowiadomienie != null)
                _buildNotificationCard(_ostatniePowiadomienie!),
              if (_dzisiejszeZajecia.isNotEmpty) _buildTodayClassesCard(),
              const SizedBox(height: 8),
            ],
            _buildMenuButton(
              context,
              iconData: Icons.book_outlined,
              title: "Moje kursy",
              onPressed: () =>
                  Navigator.pushNamed(context, '/ProwadzacyKursy'),
            ),
            _buildMenuButton(
              context,
              iconData: Icons.grading_outlined,
              title: "Wystawienie ocen",
              onPressed: () =>
                  Navigator.pushNamed(context, '/ProwadzacyOceny'),
            ),
            _buildMenuButton(
              context,
              iconData: Icons.handshake_outlined,
              title: "Konsultacje",
              onPressed: () =>
                  Navigator.pushNamed(context, '/ProwadzacyKonsultacje'),
            ),
            _buildMenuButton(
              context,
              iconData: Icons.meeting_room_outlined,
              title: "Rezerwacje sal",
              onPressed: () =>
                  Navigator.pushNamed(context, '/ProwadzacyRezerwacje'),
            ),
            _buildMenuButton(
              context,
              iconData: Icons.send_outlined,
              title: "Komunikaty",
              onPressed: () =>
                  Navigator.pushNamed(context, '/ProwadzacyKomunikaty'),
            ),
            _buildMenuButton(
              context,
              iconData: Icons.campaign_outlined,
              title: "Ogłoszenia i ankiety",
              onPressed: () => Navigator.pushNamed(context, '/Komunikaty'),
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

  Widget _buildNotificationCard(KomunikatModel komunikat) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.orange.withValues(alpha: 0.4)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.pushNamed(context, '/Komunikaty'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: Colors.orange.withValues(alpha: 0.15),
                child: const Icon(Icons.notifications_active_outlined,
                    color: Colors.orange, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NOWE POWIADOMIENIE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      komunikat.temat,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (komunikat.tresc.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        komunikat.tresc,
                        style:
                        const TextStyle(fontSize: 13, color: Colors.grey),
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

  Widget _buildTodayClassesCard() {
    final pierwsze = _dzisiejszeZajecia.first;
    final nazwa = pierwsze['nazwa']?.toString() ?? 'Zajęcia';
    final typ = pierwsze['TypZajec']?.toString() ?? '';
    final start = pierwsze['GodzinaRozpoczecia']?.toString() ?? '';
    final end = pierwsze['GodzinaZakonczenia']?.toString() ?? '';
    final sala = pierwsze['numerSali']?.toString() ?? '';
    final budynek = pierwsze['NazwaBudynku']?.toString() ?? '';

    final timeStr = (start.length >= 5 && end.length >= 5)
        ? '${start.substring(0, 5)} - ${end.substring(0, 5)}'
        : '';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.teal.withValues(alpha: 0.4)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.pushNamed(context, '/Plan'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'DZISIEJSZE ZAJĘCIA',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.teal.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${_dzisiejszeZajecia.length} zajęcia',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                typ.isNotEmpty ? '$nazwa ($typ)' : nazwa,
                style:
                const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (timeStr.isNotEmpty)
                    Text(
                      timeStr,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  if (sala.isNotEmpty || budynek.isNotEmpty)
                    Flexible(
                      child: Text(
                        'Sala $sala • $budynek',
                        style:
                        const TextStyle(fontSize: 12, color: Colors.grey),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuButton(
      BuildContext context, {
        required IconData iconData,
        required String title,
        required VoidCallback onPressed,
      }) {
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