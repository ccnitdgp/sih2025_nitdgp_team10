import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../main.dart';
import '../l10n/app_localizations.dart';

class AppDrawer extends StatefulWidget {
  final int currentIndex;
  final Function(int) onItemSelected;

  const AppDrawer({
    super.key,
    required this.currentIndex,
    required this.onItemSelected,
  });

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  Map<String, dynamic>? _patientData;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final cachedPatient = ApiService().patient;

    if (cachedPatient != null) {
      setState(() {
        _patientData = cachedPatient;
      });
    } else {
      setState(() => _isLoading = true);
      try {
        final profile = await ApiService().getProfile();
        if (mounted) {
          setState(() {
            _patientData = profile;
            _isLoading = false;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  void _showQrDialog(BuildContext context, String phoneNumber) {
    const String doctorFrontendUrl = "http://localhost:5174";
    final String dataPayload = "$doctorFrontendUrl/patients/$phoneNumber";
    final String qrApiUrl =
        "https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=$dataPayload";

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Show to Doctor",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            SizedBox(height: 200, width: 200, child: Image.network(qrApiUrl)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final String name = _patientData?['name'] ?? "Guest User";
    final String identifier =
        _patientData?['migrant_health_id'] ??
        _patientData?['phoneNumber'] ??
        "Loading...";
    final String? phoneForQr = _patientData?['phoneNumber'];

    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            accountName: _isLoading
                ? const Text("Loading...")
                : Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
            accountEmail: Text(identifier),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person, size: 40, color: Colors.blue),
            ),
            otherAccountsPictures: [
              if (!_isLoading && phoneForQr != null)
                GestureDetector(
                  onTap: () => _showQrDialog(context, phoneForQr),
                  child: const CircleAvatar(
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.qr_code, color: Colors.white),
                  ),
                ),
            ],
            decoration: const BoxDecoration(color: Colors.blue),
          ),

          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildNavItem(0, t.dashboard, Icons.dashboard),
                // NEW ITEM: Nearby Hospitals (Index 1)
                _buildNavItem(1, "Nearby Hospitals", Icons.local_hospital),
                // Shifted remaining items down by 1 index
                _buildNavItem(2, t.prescriptions, Icons.medication),
                _buildNavItem(3, t.labReports, Icons.biotech),
                const Divider(),
                _buildNavItem(4, t.profile, Icons.person),

                const Divider(),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.language, color: Colors.grey),
                          SizedBox(width: 32),
                          Text(
                            "Language",
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      DropdownButton<String>(
                        value: Localizations.localeOf(context).languageCode,
                        underline: Container(),
                        items: const [
                          DropdownMenuItem(value: 'en', child: Text('English')),
                          DropdownMenuItem(
                            value: 'ml',
                            child: Text('മലയാളം'),
                          ), // Malayalam
                          DropdownMenuItem(
                            value: 'hi',
                            child: Text('हिंदी'),
                          ), // Hindi
                          DropdownMenuItem(
                            value: 'bn',
                            child: Text('বাংলা'),
                          ), // Bengali
                          DropdownMenuItem(
                            value: 'as',
                            child: Text('অসমীয়া'),
                          ), // 
                        ],
                        onChanged: (String? languageCode) {
                          if (languageCode != null) {
                            JeevanRakshakApp.setLocale(
                              context,
                              Locale(languageCode),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, String title, IconData icon) {
    return ListTile(
      leading: Icon(
        icon,
        color: widget.currentIndex == index ? Colors.blue : Colors.grey,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: widget.currentIndex == index ? Colors.blue : Colors.black,
          fontWeight: widget.currentIndex == index
              ? FontWeight.bold
              : FontWeight.normal,
        ),
      ),
      selected: widget.currentIndex == index,
      onTap: () => widget.onItemSelected(index),
    );
  }
}
