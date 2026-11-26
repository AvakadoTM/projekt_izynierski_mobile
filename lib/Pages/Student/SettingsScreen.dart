import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:projekt_izynierski/Services/theme_notifier.dart';
import 'package:projekt_izynierski/Services/api_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final ApiService _apiService = ApiService();

  bool _isDarkMode = false;
  bool _isLocationEnabled = true;
  bool _isPushEnabled = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDarkMode = prefs.getBool('isDarkMode') ?? false;
      _isLocationEnabled = prefs.getBool('isLocationEnabled') ?? true;
      _isPushEnabled = prefs.getBool('isPushEnabled') ?? true;
      _isLoading = false;
    });
  }

  Future<void> _saveSetting(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  void _showChangePasswordModal() {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool isSaving = false;
    String? inlineError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> submit() async {
              final current = currentCtrl.text.trim();
              final next = newCtrl.text.trim();
              final confirm = confirmCtrl.text.trim();

              if (current.isEmpty || next.isEmpty || confirm.isEmpty) {
                setModalState(() => inlineError = 'Wypełnij wszystkie pola');
                return;
              }
              if (next.length < 8) {
                setModalState(() =>
                inlineError = 'Nowe hasło musi mieć co najmniej 8 znaków');
                return;
              }
              if (next != confirm) {
                setModalState(
                        () => inlineError = 'Nowe hasła nie są identyczne');
                return;
              }

              setModalState(() {
                isSaving = true;
                inlineError = null;
              });

              try {
                await _apiService.changePassword(
                  currentPassword: current,
                  newPassword: next,
                  newPasswordConfirmation: confirm,
                );

                if (!mounted) return;
                Navigator.pop(modalContext);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                    content: Text('Hasło zostało zmienione.'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                setModalState(() {
                  isSaving = false;
                  inlineError = e.toString().replaceAll('Exception: ', '');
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
                      'Zmiana hasła',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: currentCtrl,
                      obscureText: obscureCurrent,
                      decoration: InputDecoration(
                        labelText: 'Aktualne hasło',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(obscureCurrent
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: () => setModalState(
                                  () => obscureCurrent = !obscureCurrent),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newCtrl,
                      obscureText: obscureNew,
                      decoration: InputDecoration(
                        labelText: 'Nowe hasło',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(obscureNew
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: () =>
                              setModalState(() => obscureNew = !obscureNew),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmCtrl,
                      obscureText: obscureConfirm,
                      decoration: InputDecoration(
                        labelText: 'Powtórz nowe hasło',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(obscureConfirm
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: () => setModalState(
                                  () => obscureConfirm = !obscureConfirm),
                        ),
                      ),
                    ),
                    if (inlineError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        inlineError!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: isSaving ? null : submit,
                        child: isSaving
                            ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                            : const Text(
                          'Zapisz hasło',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Ustawienia"),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.brightness_6, color: Colors.blue),
            title: const Text("Ciemny motyw",
                style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text("Włącz ciemny tryb interfejsu"),
            value: _isDarkMode,
            onChanged: (bool value) async {
              setState(() {
                _isDarkMode = value;
              });
              await _saveSetting('isDarkMode', value);
              themeNotifier.value =
              value ? ThemeMode.dark : ThemeMode.light;
            },
          ),
          const Divider(height: 1),
          SwitchListTile(
            secondary: const Icon(Icons.location_on, color: Colors.red),
            title: const Text("Lokalizacja dla mapy",
                style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle:
            const Text("Zezwalaj na dostęp do lokalizacji urządzenia"),
            value: _isLocationEnabled,
            onChanged: (bool value) {
              setState(() {
                _isLocationEnabled = value;
              });
              _saveSetting('isLocationEnabled', value);
            },
          ),
          const Divider(height: 1),
          SwitchListTile(
            secondary:
            const Icon(Icons.notifications, color: Colors.orange),
            title: const Text("Powiadomienia Push",
                style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle:
            const Text("Otrzymuj powiadomienia o zmianach i planie"),
            value: _isPushEnabled,
            onChanged: (bool value) {
              setState(() {
                _isPushEnabled = value;
              });
              _saveSetting('isPushEnabled', value);
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.lock_reset, color: Colors.green),
            title: const Text("Zmiana hasła",
                style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text("Zaktualizuj swoje hasło logowania"),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showChangePasswordModal,
          ),
          const Divider(height: 1),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 3,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 0) Navigator.pushNamed(context, '/Home');
          if (index == 1) Navigator.pushNamed(context, '/Plan');
          if (index == 2) Navigator.pushNamed(context, '/Map');
        },
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today), label: 'Plan'),
          BottomNavigationBarItem(
              icon: Icon(Icons.map_outlined), label: 'Mapa'),
          BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined), label: 'Opcje'),
        ],
      ),
    );
  }
}