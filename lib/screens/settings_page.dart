import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../constants.dart';
import 'notification_page.dart'; // sesuaikan dengan nama file & path aslinya

// Versi aplikasi
const String kAppVersion = 'Bazar USU v1.0.0';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final User? currentUser = FirebaseAuth.instance.currentUser;

  void _openChangePasswordForm(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _ChangePasswordSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return const Scaffold(
        backgroundColor: kBg,
        body: Center(child: Text('Pengguna belum masuk.')),
      );
    }

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                    color: kDarkGreen,
                  ),
                  const Expanded(
                    child: Text(
                      'Pengaturan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: kDarkGreen,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(currentUser!.uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  final data = snapshot.hasData && snapshot.data!.exists
                      ? snapshot.data!.data() as Map<String, dynamic>
                      : <String, dynamic>{};

                  final email =
                      (currentUser!.email ??
                              data['email'] ??
                              'email@students.usu.ac.id')
                          .toString();

                  final telepon =
                      (data['telepon'] ?? data['noHp'] ?? '+62 8xx-xxxx-xxxx')
                          .toString();

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    children: [
                      // ========== 1. AKUN & KEAMANAN ==========
                      const _SectionLabel('Akun & Keamanan'),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: kDarkGreen.withValues(alpha: 0.12),
                          ),
                        ),
                        child: Column(
                          children: [
                            _SettingsTile(
                              icon: Icons.lock_outline,
                              label: 'Ubah Kata Sandi',
                              onTap: () => _openChangePasswordForm(context),
                            ),
                            Divider(
                              height: 1,
                              indent: 58,
                              color: kDarkGreen.withValues(alpha: 0.08),
                            ),
                            _EmailInfoTile(value: email),
                            Divider(
                              height: 1,
                              indent: 58,
                              color: kDarkGreen.withValues(alpha: 0.08),
                            ),
                            _PhoneProfileTile(value: telepon),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // ========== 2. INFORMASI TAMBAHAN & TINDAKAN AKUN ==========
                      const _SectionLabel('Informasi Tambahan & Tindakan Akun'),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: kDarkGreen.withValues(alpha: 0.12),
                          ),
                        ),
                        child: const _VersionInfoTile(),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== LABEL SECTION ====================
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: kDarkGreen.withValues(alpha: 0.55),
      ),
    );
  }
}

// ==================== TILE MENU BIASA ====================
class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: kLightGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 17,
                color: kDarkGreen.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 13.5, color: kDarkGreen),
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 18,
              color: kDarkGreen.withValues(alpha: 0.4),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== TILE EMAIL (TANPA BADGE VERIFIKASI) ====================
class _EmailInfoTile extends StatelessWidget {
  final String value;
  const _EmailInfoTile({required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: kLightGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.email_outlined,
              size: 17,
              color: kDarkGreen,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Email',
                  style: TextStyle(fontSize: 11.5, color: Colors.black54),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kDarkGreen,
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

// ==================== TILE NOMOR PONSEL ====================
class _PhoneProfileTile extends StatelessWidget {
  final String value;
  const _PhoneProfileTile({required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: kLightGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.phone_iphone_outlined,
              size: 17,
              color: kDarkGreen,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Nomor Ponsel',
                  style: TextStyle(fontSize: 11.5, color: Colors.black54),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kDarkGreen,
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

// ==================== INFO VERSI APLIKASI ====================
class _VersionInfoTile extends StatelessWidget {
  const _VersionInfoTile();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: kLightGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.info_outline, size: 17, color: kDarkGreen),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Versi Aplikasi',
                  style: TextStyle(fontSize: 11.5, color: Colors.black54),
                ),
                const SizedBox(height: 2),
                Text(
                  kAppVersion,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kDarkGreen,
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

// ==================== FORM UBAH KATA SANDI ====================
class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet();

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _newPasswordController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  int _passwordStrengthScore(String password) {
    if (password.isEmpty) return 0;
    int score = 0;
    if (password.length >= 6) score++;
    if (password.length >= 8) score++;
    if (RegExp(r'[A-Za-z]').hasMatch(password) &&
        RegExp(r'[0-9]').hasMatch(password)) {
      score++;
    }
    if (RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
      score++;
    }
    return score.clamp(0, 4);
  }

  (String label, Color color, double progress) _strengthMeta(int score) {
    switch (score) {
      case 0:
      case 1:
        return ('Lemah', Colors.redAccent, 0.25);
      case 2:
        return ('Cukup', Colors.orange, 0.5);
      case 3:
        return ('Kuat', Colors.blue, 0.75);
      default:
        return ('Sangat Kuat', kDarkGreen, 1.0);
    }
  }

  InputDecoration _decoration(
    String hint, {
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return InputDecoration(
      isDense: true,
      hintText: hint,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: kDarkGreen.withValues(alpha: 0.3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kDarkGreen, width: 2),
      ),
      suffixIcon: IconButton(
        onPressed: onToggle,
        icon: Icon(
          obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 19,
          color: kDarkGreen.withValues(alpha: 0.6),
        ),
      ),
    );
  }

  Widget _buildStrengthIndicator(String password) {
    if (password.isEmpty) return const SizedBox.shrink();

    final score = _passwordStrengthScore(password);
    final (label, color, progress) = _strengthMeta(score);

    final hasMinLen = password.length >= 8;
    final hasLetterAndDigit =
        RegExp(r'[A-Za-z]').hasMatch(password) &&
        RegExp(r'[0-9]').hasMatch(password);
    final hasUpperAndSymbol =
        RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[^A-Za-z0-9]').hasMatch(password);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kekuatan Kata Sandi',
                style: TextStyle(fontSize: 11, color: Colors.black54),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '• Minimal 8 karakter ${hasMinLen ? "✓" : ""}\n'
            '• Kombinasi huruf & angka ${hasLetterAndDigit ? "✓" : ""}\n'
            '• Huruf kapital & simbol (opsional, makin kuat) ${hasUpperAndSymbol ? "✓" : ""}',
            style: TextStyle(
              fontSize: 11,
              height: 1.35,
              color: kDarkGreen.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final oldPassword = _oldPasswordController.text;
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (oldPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
      _showError('Semua field wajib diisi!');
      return;
    }
    if (newPassword.length < 8) {
      _showError('Kata sandi baru minimal 8 karakter.');
      return;
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(newPassword) ||
        !RegExp(r'[0-9]').hasMatch(newPassword)) {
      _showError('Kata sandi baru harus mengandung huruf dan angka.');
      return;
    }
    if (newPassword != confirmPassword) {
      _showError('Konfirmasi kata sandi tidak cocok.');
      return;
    }
    if (newPassword == oldPassword) {
      _showError('Kata sandi baru tidak boleh sama dengan kata sandi lama.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      _showError('Akun tidak valid atau belum masuk.');
      return;
    }

    final (_, strengthColor, _) = _strengthMeta(
      _passwordStrengthScore(newPassword),
    );

    // Konfirmasi ganda sebelum menyimpan perubahan kata sandi baru
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Konfirmasi Perubahan Kata Sandi',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: kDarkGreen,
          ),
        ),
        content: RichText(
          text: TextSpan(
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: Colors.black87,
            ),
            children: [
              const TextSpan(
                text: 'Kamu akan mengganti kata sandi untuk akun:\n',
              ),
              TextSpan(
                text: '${user.email}\n\n',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const TextSpan(text: 'Tingkat kekuatan sandi baru: '),
              TextSpan(
                text: _strengthMeta(_passwordStrengthScore(newPassword)).$1,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: strengthColor,
                ),
              ),
              const TextSpan(
                text: '\n\nPastikan kata sandi sudah sesuai dan tidak dibagikan ke siapa pun. Lanjutkan?',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kDarkGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Ubah Kata Sandi'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoading = true);

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: oldPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);

      // Kirim notifikasi ke aplikasi & antrean email keamanan
      try {
        await NotificationService.instance.notifyPasswordChanged(
          userId: user.uid,
          email: user.email!,
        );
      } catch (_) {
        // Tetap lanjut agar gagal kirim notif tidak membatalkan status ganti sandi
      }

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kata sandi berhasil diperbarui. Notifikasi dikirim ke aplikasi & email.',
          ),
          backgroundColor: kDarkGreen,
        ),
      );
    } on FirebaseAuthException catch (e) {
      String message = 'Terjadi kesalahan.';
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        message = 'Kata sandi lama salah.';
      } else if (e.code == 'weak-password') {
        message = 'Kata sandi baru terlalu lemah.';
      } else if (e.code == 'requires-recent-login') {
        message = 'Sesi telah kedaluwarsa. Silakan login ulang.';
      } else if (e.code == 'too-many-requests') {
        message = 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
      } else {
        message = e.message ?? message;
      }
      _showError(message);
    } catch (e) {
      _showError('Gagal memperbarui kata sandi: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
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
              'Ubah Kata Sandi',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: kDarkGreen,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Kata Sandi Lama',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: kDarkGreen.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _oldPasswordController,
              obscureText: _obscureOld,
              decoration: _decoration(
                'Masukkan kata sandi lama',
                obscure: _obscureOld,
                onToggle: () => setState(() => _obscureOld = !_obscureOld),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Kata Sandi Baru',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: kDarkGreen.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _newPasswordController,
              obscureText: _obscureNew,
              decoration: _decoration(
                'Minimal 8 karakter, huruf & angka',
                obscure: _obscureNew,
                onToggle: () => setState(() => _obscureNew = !_obscureNew),
              ),
            ),
            _buildStrengthIndicator(_newPasswordController.text),
            const SizedBox(height: 14),
            Text(
              'Konfirmasi Kata Sandi Baru',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: kDarkGreen.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _confirmPasswordController,
              obscureText: _obscureConfirm,
              decoration: _decoration(
                'Ulangi kata sandi baru',
                obscure: _obscureConfirm,
                onToggle: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kDarkGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Simpan Perubahan',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
