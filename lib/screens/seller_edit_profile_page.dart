import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../constants.dart';
import '../services/database_service.dart';
import '../services/seller_profile_extra_state.dart';

class SellerEditProfilePage extends StatefulWidget {
  const SellerEditProfilePage({super.key});

  @override
  State<SellerEditProfilePage> createState() => _SellerEditProfilePageState();
}

class _SellerEditProfilePageState extends State<SellerEditProfilePage> {
  late final TextEditingController _descriptionController;
  late final TextEditingController _addressController;
  late final TextEditingController _majorController;
  late final TextEditingController _landmarkController;

  static const List<String> _usuFaculties = [
    'Fakultas Kedokteran (FK)',
    'Fakultas Hukum (FH)',
    'Fakultas Pertanian (FP)',
    'Fakultas Teknik (FT)',
    'Fakultas Ekonomi dan Bisnis (FEB)',
    'Fakultas Kedokteran Gigi (FKG)',
    'Fakultas Ilmu Budaya (FIB)',
    'Fakultas Matematika dan Ilmu Pengetahuan Alam (FMIPA)',
    'Fakultas Ilmu Sosial dan Ilmu Politik (FISIP)',
    'Fakultas Kesehatan Masyarakat (FKM)',
    'Fakultas Ilmu Komputer dan Teknologi Informasi (Fasilkom-TI)',
    'Fakultas Keperawatan (FKep)',
    'Fakultas Farmasi (FMIPA Farmasi / FF)',
    'Fakultas Psikologi (FPsi)',
    'Fakultas Kehutanan (FHut)',
    'Fakultas Vokasi (FV)',
    'Area Kampus Umum / Lapak Terbuka USU',
  ];

  String? _selectedFaculty;
  double? _latitude;
  double? _longitude;
  String? _gpsLabel;
  bool _locating = false;

  File? _photo; // foto baru (hanya untuk state lokal, tidak dipakai di web)
  Uint8List? _pickedBytes; // foto baru yang baru dipilih (untuk preview)
  Uint8List? _photoBytes; // foto lama dari Firestore
  String? _newPhotoBase64; // foto baru dalam bentuk base64

  String _namaToko = '-';
  String _kategori = '-';
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final extra = SellerProfileExtraState.instance.data.value;
    _descriptionController = TextEditingController(text: extra.description);
    _addressController = TextEditingController();
    _majorController = TextEditingController();
    _landmarkController = TextEditingController();
    _loadTenant();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _addressController.dispose();
    _majorController.dispose();
    _landmarkController.dispose();
    super.dispose();
  }

  String _composeFullAddress({
    String? faculty,
    required String major,
    required String landmark,
    required String manualAddress,
  }) {
    final parts = <String>[];
    if (faculty != null && faculty.trim().isNotEmpty) {
      parts.add(faculty.trim());
    }
    if (major.trim().isNotEmpty) {
      parts.add('Prodi/Jurusan: ${major.trim()}');
    }
    if (landmark.trim().isNotEmpty) {
      parts.add('Patokan: ${landmark.trim()}');
    }
    if (manualAddress.trim().isNotEmpty) {
      parts.add(manualAddress.trim());
    }
    return parts.join(' · ');
  }

  // Ambil data toko dari Firestore
  Future<void> _loadTenant() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final data = await DatabaseService().getTenant(user.uid);
      if (data != null && mounted) {
        Uint8List? fotoBytes;
        final foto = data['fotoBase64'] as String?;
        if (foto != null && foto.isNotEmpty) {
          try {
            fotoBytes = base64Decode(foto);
          } catch (e) {
            debugPrint('Foto toko di Firestore tidak valid: $e');
          }
        }

        final savedAddress =
            (data['alamatToko'] ??
                    data['alamat'] ??
                    data['address'] ??
                    data['lokasiBazar'] ??
                    '')
                .toString();
        final savedFaculty = (data['fakultas'] ?? data['faculty'])?.toString();
        final savedMajor = (data['jurusan'] ?? data['prodi'] ?? '').toString();
        final savedLandmark =
            (data['patokanLokasi'] ?? data['detailLokasi'] ?? '').toString();

        final rawLat = data['latitude'];
        final rawLng = data['longitude'];
        final lat = rawLat is num
            ? rawLat.toDouble()
            : double.tryParse(rawLat?.toString() ?? '');
        final lng = rawLng is num
            ? rawLng.toDouble()
            : double.tryParse(rawLng?.toString() ?? '');

        setState(() {
          _namaToko = (data['namaToko'] as String?) ?? '-';
          _kategori =
              (data['kategori'] as String?) ??
              (data['category'] as String?) ??
              '-';
          _descriptionController.text = (data['deskripsi'] as String?) ?? '';
          _addressController.text = savedAddress;
          if (savedFaculty != null && _usuFaculties.contains(savedFaculty)) {
            _selectedFaculty = savedFaculty;
          }
          _majorController.text = savedMajor;
          _landmarkController.text = savedLandmark;
          _latitude = lat;
          _longitude = lng;
          if (lat != null && lng != null) {
            _gpsLabel =
                'GPS tersimpan (${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)})';
          }
          _photoBytes = fotoBytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat data toko: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw 'Layanan lokasi (GPS) di perangkat belum aktif.';
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw 'Izin akses lokasi ditolak.';
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final coordText =
          'Koordinat GPS: ${pos.latitude.toStringAsFixed(6)}, ${pos.longitude.toStringAsFixed(6)}';

      if (!mounted) return;
      setState(() {
        _latitude = pos.latitude;
        _longitude = pos.longitude;
        _gpsLabel =
            'GPS aktif (${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)})';

        final currentAddr = _addressController.text.trim();
        if (!currentAddr.contains('Koordinat GPS:')) {
          _addressController.text = currentAddr.isEmpty
              ? coordText
              : '$currentAddr ($coordText)';
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lokasi GPS toko berhasil diambil.'),
            backgroundColor: kDarkGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal melacak lokasi: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _openLapakLocationSheet() async {
    String? tempFaculty = _selectedFaculty;
    final tempMajorController = TextEditingController(
      text: _majorController.text,
    );
    final tempLandmarkController = TextEditingController(
      text: _landmarkController.text,
    );
    bool tempLocating = false;
    double? tempLat = _latitude;
    double? tempLng = _longitude;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> grabLocationInSheet() async {
              if (tempLocating) return;
              setModalState(() => tempLocating = true);
              try {
                final enabled = await Geolocator.isLocationServiceEnabled();
                if (!enabled) {
                  throw 'Layanan lokasi (GPS) belum aktif.';
                }
                var perm = await Geolocator.checkPermission();
                if (perm == LocationPermission.denied) {
                  perm = await Geolocator.requestPermission();
                }
                if (perm == LocationPermission.denied ||
                    perm == LocationPermission.deniedForever) {
                  throw 'Izin lokasi ditolak.';
                }
                final pos = await Geolocator.getCurrentPosition(
                  locationSettings: const LocationSettings(
                    accuracy: LocationAccuracy.high,
                  ),
                );
                setModalState(() {
                  tempLat = pos.latitude;
                  tempLng = pos.longitude;
                });
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal melacak lokasi: $e'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              } finally {
                if (context.mounted) {
                  setModalState(() => tempLocating = false);
                }
              }
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Tambah Lokasi Lapak Baru',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: kDarkGreen,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: tempFaculty,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Pilih Fakultas',
                        hintText: 'Pilih fakultas USU',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: kDarkGreen),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: kDarkGreen),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: kDarkGreen,
                            width: 1.6,
                          ),
                        ),
                      ),
                      items: _usuFaculties
                          .map(
                            (fac) => DropdownMenuItem<String>(
                              value: fac,
                              child: Text(
                                fac,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: kDarkGreen,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) =>
                          setModalState(() => tempFaculty = val),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: tempMajorController,
                      style: const TextStyle(fontSize: 13.5, color: kDarkGreen),
                      decoration: InputDecoration(
                        hintText: 'Jurusan / Program Studi',
                        hintStyle: TextStyle(
                          color: kDarkGreen.withValues(alpha: 0.45),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: kDarkGreen.withValues(alpha: 0.15),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: kDarkGreen.withValues(alpha: 0.15),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: kDarkGreen,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: tempLandmarkController,
                      style: const TextStyle(fontSize: 13.5, color: kDarkGreen),
                      decoration: InputDecoration(
                        hintText: 'Letak / Detail Patokan Tempat',
                        hintStyle: TextStyle(
                          color: kDarkGreen.withValues(alpha: 0.45),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: kDarkGreen.withValues(alpha: 0.15),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: kDarkGreen.withValues(alpha: 0.15),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: kDarkGreen,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: tempLocating ? null : grabLocationInSheet,
                        icon: tempLocating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: kDarkGreen,
                                ),
                              )
                            : const Icon(
                                Icons.my_location,
                                size: 18,
                                color: kDarkGreen,
                              ),
                        label: Text(
                          tempLocating
                              ? 'Melacak lokasi...'
                              : 'Gunakan Lokasi Saat Ini',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: kDarkGreen,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: kDarkGreen.withValues(alpha: 0.25),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    if (tempLat != null && tempLng != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Titik GPS: \${tempLat!.toStringAsFixed(6)}, \${tempLng!.toStringAsFixed(6)}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: kDarkGreen.withValues(alpha: 0.7),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () {
                          final combined = _composeFullAddress(
                            faculty: tempFaculty,
                            major: tempMajorController.text,
                            landmark: tempLandmarkController.text,
                            manualAddress: '',
                          );

                          setState(() {
                            _selectedFaculty = tempFaculty;
                            _majorController.text = tempMajorController.text
                                .trim();
                            _landmarkController.text = tempLandmarkController
                                .text
                                .trim();
                            _latitude = tempLat;
                            _longitude = tempLng;
                            if (tempLat != null && tempLng != null) {
                              _gpsLabel = 'GPS aktif (\${tempLat!.toStringAsFixed(5)}, \${tempLng!.toStringAsFixed(5)})';
                            }
                            if (combined.isNotEmpty) {
                              _addressController.text = combined;
                            }
                          });
                          Navigator.pop(sheetContext);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kDarkGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                        child: const Text(
                          'Terapkan Lokasi Lapak',
                          style: TextStyle(fontWeight: FontWeight.bold),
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

    tempMajorController.dispose();
    tempLandmarkController.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 70, // dikompres supaya ukurannya kecil
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _pickedBytes = bytes;
      _photo = kIsWeb ? null : File(picked.path);
      _newPhotoBase64 = base64Encode(bytes);
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw 'Sesi login tidak ditemukan';

      final deskripsi = _descriptionController.text.trim();
      final manualAddr = _addressController.text.trim();
      final major = _majorController.text.trim();
      final landmark = _landmarkController.text.trim();

      final alamatToko = manualAddr.isNotEmpty
          ? manualAddr
          : _composeFullAddress(
              faculty: _selectedFaculty,
              major: major,
              landmark: landmark,
              manualAddress: '',
            );

      // Simpan deskripsi (+ foto kalau ada yang baru) lewat DatabaseService
      await DatabaseService().updateTenantData(
        uid: user.uid,
        deskripsi: deskripsi,
        fotoBase64: _newPhotoBase64,
      );

      // Simpan alamat toko, detail fakultas/prodi/patokan, & koordinat pelacakan ke Firestore
      // agar admin dapat membedakan lokasi/lapak secara otomatis
      await FirebaseFirestore.instance.collection('tenants').doc(user.uid).set({
        'alamatToko': alamatToko,
        'alamat': alamatToko,
        'address': alamatToko,
        'lokasiBazar': alamatToko,
        'fakultas': _selectedFaculty ?? '',
        'jurusan': major,
        'patokanLokasi': landmark,
        'latitude': _latitude,
        'longitude': _longitude,
        'locationTracked': _latitude != null && _longitude != null,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Perbarui state lokal aplikasi
      SellerProfileExtraState.instance.update(
        SellerProfileExtra(
          description: deskripsi,
          photo: _photo ?? SellerProfileExtraState.instance.data.value.photo,
        ),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil & lokasi toko berhasil disimpan.'),
            backgroundColor: kDarkGreen,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan profil toko: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  ImageProvider? get _avatarImage {
    if (_pickedBytes != null) return MemoryImage(_pickedBytes!);
    if (_photoBytes != null) return MemoryImage(_photoBytes!);
    return null;
  }

  Widget _buildAddressField() {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: kDarkGreen.withValues(alpha: 0.15)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _addressController,
          maxLines: 3,
          minLines: 2,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(
            fontSize: 13.5,
            color: kDarkGreen,
            height: 1.4,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            hintText: 'Contoh: Gedung Serbaguna USU / Stand Bazar No. 12...',
            hintStyle: TextStyle(color: kDarkGreen.withValues(alpha: 0.4)),
            counterStyle: TextStyle(
              fontSize: 11,
              color: kDarkGreen.withValues(alpha: 0.5),
            ),
            border: border,
            enabledBorder: border,
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: kDarkGreen, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _openLapakLocationSheet,
                icon: const Icon(
                  Icons.add_location_alt_outlined,
                  size: 16,
                  color: kDarkGreen,
                ),
                label: const Text(
                  'Detail Lapak USU',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: kDarkGreen,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: BorderSide(color: kDarkGreen.withValues(alpha: 0.25)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _locating ? null : _useCurrentLocation,
                icon: _locating
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: kDarkGreen,
                        ),
                      )
                    : const Icon(
                        Icons.my_location,
                        size: 16,
                        color: kDarkGreen,
                      ),
                label: Text(
                  _locating ? 'Melacak...' : 'Lacak GPS',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: kDarkGreen,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: BorderSide(color: kDarkGreen.withValues(alpha: 0.25)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_gpsLabel != null || _selectedFaculty != null) ...[
          const SizedBox(height: 6),
          Text(
            [
              if (_selectedFaculty != null && _selectedFaculty!.isNotEmpty)
                _selectedFaculty!,
              if (_gpsLabel != null) _gpsLabel!,
            ].join(' · '),
            style: TextStyle(
              fontSize: 11,
              color: kDarkGreen.withValues(alpha: 0.65),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDescriptionField() {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: kDarkGreen.withValues(alpha: 0.15)),
    );

    return TextField(
      controller: _descriptionController,
      maxLines: 5,
      minLines: 4,
      maxLength: 200,
      textCapitalization: TextCapitalization.sentences,
      style: const TextStyle(fontSize: 13.5, color: kDarkGreen, height: 1.4),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintText: 'Ceritakan tentang tokomu...',
        hintStyle: TextStyle(color: kDarkGreen.withValues(alpha: 0.4)),
        counterStyle: TextStyle(
          fontSize: 11,
          color: kDarkGreen.withValues(alpha: 0.5),
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: kDarkGreen, width: 1.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final avatar = _avatarImage;

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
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
                      'Edit Profil Toko',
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
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: kDarkGreen),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: GestureDetector(
                              onTap: _pickPhoto,
                              child: Column(
                                children: [
                                  CircleAvatar(
                                    radius: 46,
                                    backgroundColor: Colors.grey.shade300,
                                    backgroundImage: avatar,
                                    onBackgroundImageError: avatar == null
                                        ? null
                                        : (e, _) => debugPrint(
                                            'Gagal render foto toko: $e',
                                          ),
                                    child: avatar == null
                                        ? const Icon(
                                            Icons.camera_alt_outlined,
                                            size: 32,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Ubah foto toko',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: kDarkGreen,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: kDarkGreen.withValues(alpha: 0.1),
                              ),
                            ),
                            child: Column(
                              children: [
                                _InfoRow(label: 'Nama Toko', value: _namaToko),
                                Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                  color: kDarkGreen.withValues(alpha: 0.08),
                                ),
                                _InfoRow(label: 'Kategori', value: _kategori),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              'Nama toko & kategori diatur saat pendaftaran toko.',
                              style: TextStyle(
                                fontSize: 11,
                                color: kDarkGreen.withValues(alpha: 0.45),
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              'Alamat Toko / Lokasi Bazar',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: kDarkGreen.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildAddressField(),
                          const SizedBox(height: 14),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              'Deskripsi Toko',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: kDarkGreen.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildDescriptionField(),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: _saving ? null : _save,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: kDarkGreen,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: _saving
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Simpan Perubahan',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// Baris info read-only (label di kiri, nilai di kanan)
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: kDarkGreen.withValues(alpha: 0.6),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: kDarkGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
