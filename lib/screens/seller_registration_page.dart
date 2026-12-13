import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../constants.dart';
import '../services/database_service.dart';
import '../services/seller_state.dart';

class SellerRegistrationPage extends StatefulWidget {
  const SellerRegistrationPage({super.key});

  @override
  State<SellerRegistrationPage> createState() => _SellerRegistrationPageState();
}

class _SellerRegistrationPageState extends State<SellerRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaTokoController = TextEditingController();
  final _nomorHpController = TextEditingController();
  final _alasanController = TextEditingController();

  bool _submitting = false;
  String? _namaTokoWarning;

  static const _kategoriOptions = [
    'Makanan Berat',
    'Makanan Ringan',
    'Minuman',
    'Alat Tulis',
    'Aksesoris & Souvenir',
    'Lainnya',
  ];
  String _kategori = _kategoriOptions.first;

  @override
  void dispose() {
    _namaTokoController.dispose();
    _nomorHpController.dispose();
    _alasanController.dispose();
    super.dispose();
  }

  /// Mengecek apakah nama toko sudah dipakai oleh tenant lain di koleksi 'tenants'
  Future<bool> _isNamaTokoSudahAda(String namaToko, String currentUid) async {
    final normalized = namaToko.trim().toLowerCase();

    // 1. Cek cepat lewat field namaTokoLower
    final byLower = await FirebaseFirestore.instance
        .collection('tenants')
        .where('namaTokoLower', isEqualTo: normalized)
        .get();

    for (final doc in byLower.docs) {
      if (doc.id != currentUid) {
        return true;
      }
    }

    // 2. Fallback untuk data lama di 'tenants' yang belum punya field namaTokoLower
    final allTenants = await FirebaseFirestore.instance
        .collection('tenants')
        .get();

    for (final doc in allTenants.docs) {
      if (doc.id == currentUid) continue;
      final data = doc.data();
      final existingName = (data['namaToko'] ?? data['name'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      if (existingName.isNotEmpty && existingName == normalized) {
        return true;
      }
    }

    return false;
  }

  Future<void> _showDuplicateStoreWarning(String namaToko) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Nama Toko Sudah Ada',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Text(
          'Nama toko "$namaToko" sudah terdaftar oleh pengguna lain di BazarUSU. '
          'Silakan gunakan nama toko yang berbeda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Ganti Nama Toko',
              style: TextStyle(color: kDarkGreen, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _namaTokoWarning = null);

    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (!mounted) return;
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sesi login tidak ditemukan. Silakan login ulang.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      final namaToko = _namaTokoController.text.trim();
      final nomorHp = _nomorHpController.text.trim();
      final alasan = _alasanController.text.trim();

      // Cek apakah nama toko sudah dipakai pengguna lain
      final isDuplicate = await _isNamaTokoSudahAda(namaToko, user.uid);
      if (isDuplicate) {
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _namaTokoWarning =
              'Nama toko "$namaToko" sudah digunakan. Silakan pilih nama lain.';
        });
        await _showDuplicateStoreWarning(namaToko);
        return;
      }

      final tenantRef = FirebaseFirestore.instance
          .collection('tenants')
          .doc(user.uid);
      final existingTenant = await tenantRef.get();
      final isNewTenant = !existingTenant.exists;

      // 1. Simpan data toko ke Cloud Firestore koleksi 'tenants'
      await DatabaseService().registerTenant(
        uid: user.uid,
        namaToko: namaToko,
        kategori: _kategori,
        nomorHp: nomorHp,
        deskripsi: alasan,
      );

      // Pastikan field 'kategori', 'nomorHp', dan 'namaTokoLower' tersimpan
      await tenantRef.set({
        'namaToko': namaToko,
        'namaTokoLower': namaToko.toLowerCase(),
        'kategori': _kategori,
        'nomorHp': nomorHp,
      }, SetOptions(merge: true));

      // 2. Daftarkan / update Jenis Bazar di 'bazaar_categories' (hanya increment jika toko baru)
      await FirebaseFirestore.instance
          .collection('bazaar_categories')
          .doc(_kategori)
          .set({
            'nama': _kategori,
            if (isNewTenant) 'jumlahToko': FieldValue.increment(1),
            'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      // Simpan juga ke state lokal jika dipakai
      SellerAccountState.instance.submitApplication(
        namaToko: namaToko,
        kategori: _kategori,
        nomorHp: nomorHp,
        alasan: alasan,
      );

      if (!mounted) return;
      setState(() => _submitting = false);

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Pendaftaran Dikirim'),
          content: const Text(
            'Pendaftaran toko kamu berhasil dikirim! Admin akan meninjau '
            'dan memverifikasi data kamu sebelum toko diaktifkan.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.pop(context);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mendaftarkan toko: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        foregroundColor: kDarkGreen,
        title: const Text(
          'Daftar Jadi Penjual',
          style: TextStyle(color: kDarkGreen, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Isi data toko kamu di bawah ini. Admin akan meninjau '
                'dan memverifikasi sebelum akun penjual kamu aktif.',
                style: TextStyle(
                  fontSize: 13,
                  color: kDarkGreen.withValues(alpha: 0.75),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              const _FieldLabel('Nama Toko'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _namaTokoController,
                decoration: _fieldDecoration('Contoh: Kedai Ciau'),
                onChanged: (_) {
                  if (_namaTokoWarning != null) {
                    setState(() => _namaTokoWarning = null);
                  }
                },
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              if (_namaTokoWarning != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.redAccent,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _namaTokoWarning!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              const _FieldLabel('Kategori'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _kategori,
                decoration: _fieldDecoration(null),
                items: _kategoriOptions
                    .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                    .toList(),
                onChanged: (v) => setState(() => _kategori = v ?? _kategori),
              ),
              const SizedBox(height: 18),
              const _FieldLabel('Nomor WhatsApp'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nomorHpController,
                keyboardType: TextInputType.phone,
                decoration: _fieldDecoration('Contoh: 081234567890'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 18),
              const _FieldLabel('Alasan / Deskripsi Toko'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _alasanController,
                maxLines: 4,
                decoration: _fieldDecoration(
                  'Ceritakan singkat tentang toko kamu...',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kDarkGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Kirim Pendaftaran',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String? hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: kDarkGreen.withValues(alpha: 0.3)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: kDarkGreen.withValues(alpha: 0.3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kDarkGreen, width: 2),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: kDarkGreen,
      ),
    );
  }
}
