import 'package:flutter/material.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class ProwadzacyHome extends StatefulWidget {
  const ProwadzacyHome({super.key});

  @override
  State<ProwadzacyHome> createState() => _ProwadzacyHomeState();
}

class _ProwadzacyHomeState extends State<ProwadzacyHome> {
  final ApiService _apiService = ApiService();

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
                  Navigator.pushNamedAndRemoveUntil(context, '/Login', (route) => false);
                }
              },
              icon: const Icon(Icons.exit_to_app),
            )
          ],
        ),
      ),
      body: ListView(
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
          _buildMenuButton(
            context,
            iconData: Icons.book_outlined,
            title: "Moje kursy",
            onPressed: () => Navigator.pushNamed(context, '/ProwadzacyKursy'),
          ),
          _buildMenuButton(
            context,
            iconData: Icons.grading_outlined,
            title: "Wystawienie ocen",
            onPressed: () => Navigator.pushNamed(context, '/ProwadzacyOceny'),
          ),
          _buildMenuButton(
            context,
            iconData: Icons.handshake_outlined,
            title: "Konsultacje",
            onPressed: () => Navigator.pushNamed(context, '/ProwadzacyKonsultacje'),
          ),
          _buildMenuButton(
            context,
            iconData: Icons.meeting_room_outlined,
            title: "Rezerwacje sal",
            onPressed: () => Navigator.pushNamed(context, '/ProwadzacyRezerwacje'),
          ),
          _buildMenuButton(
            context,
            iconData: Icons.send_outlined,
            title: "Komunikaty",
            onPressed: () => Navigator.pushNamed(context, '/ProwadzacyKomunikaty'),
          ),
          _buildMenuButton(
            context,
            iconData: Icons.campaign_outlined,
            title: "Ogłoszenia i ankiety",
            onPressed: () => Navigator.pushNamed(context, '/Komunikaty'),
          ),
        ],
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
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}