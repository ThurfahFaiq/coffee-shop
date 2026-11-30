import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, String?> _profile = const {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await ApiService.getSavedProfile();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _isLoading = false;
    });
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu masuk kembali untuk menggunakan akun ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF9D3D32),
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;
    await ApiService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile['name']?.trim();
    final email = _profile['email']?.trim();
    final role = _profile['role'];

    return Scaffold(
      backgroundColor: CafeColors.canvas,
      appBar: AppBar(title: const Text('Profil')),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: CafeColors.coffee),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: CafeColors.espresso,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 38,
                        backgroundColor: CafeColors.caramel,
                        child: Text(
                          _initials(name),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        name?.isNotEmpty == true ? name! : 'Pengguna Kopi Kita',
                        textAlign: TextAlign.center,
                        style: Theme.of(
                          context,
                        ).textTheme.titleLarge?.copyWith(color: Colors.white),
                      ),
                      if (email?.isNotEmpty == true) ...[
                        const SizedBox(height: 4),
                        Text(
                          email!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Informasi akun',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                _profileInfo(
                  icon: Icons.person_outline,
                  label: 'Nama pengguna',
                  value: name?.isNotEmpty == true ? name! : 'Belum tersedia',
                ),
                const SizedBox(height: 10),
                _profileInfo(
                  icon: Icons.alternate_email,
                  label: 'Email',
                  value: email?.isNotEmpty == true ? email! : 'Belum tersedia',
                ),
                const SizedBox(height: 10),
                _profileInfo(
                  icon: Icons.badge_outlined,
                  label: 'Jenis akun',
                  value: role == 'admin' ? 'Administrator' : 'Customer',
                ),
                const SizedBox(height: 36),
                OutlinedButton.icon(
                  onPressed: _confirmLogout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar dari akun'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF9D3D32),
                    minimumSize: const Size.fromHeight(54),
                    side: const BorderSide(color: Color(0xFFE6C8C3)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  String _initials(String? name) {
    final words = (name ?? '').trim().split(RegExp(r'\s+'));
    if (words.isEmpty || words.first.isEmpty) return 'K';
    return words.take(2).map((word) => word[0].toUpperCase()).join();
  }

  Widget _profileInfo({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CafeColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CafeColors.line),
      ),
      child: Row(
        children: [
          Icon(icon, color: CafeColors.coffee),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: CafeColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    color: CafeColors.espresso,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
