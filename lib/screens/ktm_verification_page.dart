import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../constants.dart';
import '../widgets/auth_widgets.dart';
import 'ktm_pending_page.dart';

class KtmVerificationPage extends StatefulWidget {
  final String userName;
  final String userNim;

  const KtmVerificationPage({
    super.key,
    required this.userName,
    required this.userNim,
  });

  @override
  State<KtmVerificationPage> createState() => _KtmVerificationPageState();
}

class _KtmVerificationPageState extends State<KtmVerificationPage> {
  Uint8List? _imageBytes;
  bool _isSubmitting = false;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 50,
      );

      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        if (!mounted) return;
        setState(() {
          _imageBytes = bytes;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil gambar: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<bool> _confirmMediaAccess(ImageSource source) async {
    final isGallery = source == ImageSource.gallery;
    final title = isGallery
        ? 'Konfirmasi Akses Galeri'
        : 'Konfirmasi Akses Kamera';
    final description = isGallery
        ? kIsWeb
              ? 'Bazar USU memerlukan akses untuk memilih file foto KTM dari perangkat Anda guna verifikasi status mahasiswa USU. Lanjutkan?'
              : 'Bazar USU memerlukan izin mengakses galeri untuk memilih foto KTM Anda guna keperluan verifikasi mahasiswa USU. Apakah Anda mengizinkan?'
        : 'Bazar USU memerlukan izin mengakses kamera untuk memotret foto KTM Anda guna keperluan verifikasi mahasiswa USU. Apakah Anda mengizinkan?';

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: kDarkGreen,
          ),
        ),
        content: Text(
          description,
          style: const TextStyle(fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tolak'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kDarkGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Izinkan & Lanjutkan'),
          ),
        ],
      ),
    );

    return confirmed == true;
  }

  Future<void> _requestAndPickImage(ImageSource source) async {
    final allowed = await _confirmMediaAccess(source);
    if (!allowed || !mounted) return;
    await _pickImage(source);
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Wrap(
              children: [
                const ListTile(
                  title: Text(
                    'Pilih Sumber Foto KTM',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if (!kIsWeb)
                  ListTile(
                    leading: const Icon(Icons.camera_alt, color: kDarkGreen),
                    title: const Text('Ambil lewat Kamera'),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _requestAndPickImage(ImageSource.camera);
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.photo_library, color: kDarkGreen),
                  title: Text(
                    kIsWeb ? 'Pilih File KTM' : 'Pilih dari Galeri/File',
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _requestAndPickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submitVerification() async {
    if (_isSubmitting) return;

    if (_imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harap unggah foto KTM terlebih dahulu!'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi login tidak ditemukan.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final base64Ktm = base64Encode(_imageBytes!);

      // Batas aman ukuran string dokumen Firestore (~750 KB karakter)
      if (base64Ktm.length > 750000) {
        throw Exception(
          'Ukuran foto terlalu besar untuk disimpan ke Firestore. Coba pilih foto dengan resolusi lebih kecil.',
        );
      }

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'ktmPhoto': base64Ktm,
        'ktmStatus': 'pending',
        'nim': widget.userNim.trim(),
        'nama': widget.userName.trim(),
        'submittedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Foto KTM berhasil dikirim! Menunggu verifikasi admin.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const KtmPendingPage()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim verifikasi: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi KTM'),
        backgroundColor: kDarkGreen,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Halo ${widget.userName},',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: kDarkGreen,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'NIM: ${widget.userNim}',
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Untuk memverifikasi status Anda sebagai mahasiswa USU, silakan unggah foto Kartu Tanda Mahasiswa (KTM) Anda.',
              style: TextStyle(fontSize: 14, color: Colors.black87),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _isSubmitting ? null : _showImagePickerOptions,
              child: Container(
                height: 220,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _imageBytes != null
                        ? kDarkGreen
                        : Colors.grey.shade400,
                    width: 2,
                  ),
                ),
                child: _imageBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(_imageBytes!, fit: BoxFit.cover),
                            Positioned(
                              bottom: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.edit,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Ubah',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            size: 48,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Ketuk untuk Unggah / Pilih File KTM',
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 32),
            _isSubmitting
                ? const Center(
                    child: CircularProgressIndicator(color: kDarkGreen),
                  )
                : AuthButton(
                    text: 'Selesaikan Pendaftaran',
                    onPressed: _submitVerification,
                  ),
          ],
        ),
      ),
    );
  }
}
