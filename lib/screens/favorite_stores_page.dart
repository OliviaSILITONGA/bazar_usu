import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../constants.dart';
import '../services/favorite_stores_state.dart';
import 'store_detail_page.dart';

class FavoriteStoresPage extends StatelessWidget {
  const FavoriteStoresPage({super.key});

  Stream<Map<String, int>> _productCountByStoreStream() {
    return FirebaseFirestore.instance.collection('products').snapshots().map((
      snapshot,
    ) {
      final counts = <String, int>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final storeName = (data['storeName'] ?? data['namaToko'] ?? '')
            .toString()
            .trim()
            .toLowerCase();
        if (storeName.isNotEmpty) {
          counts[storeName] = (counts[storeName] ?? 0) + 1;
        }
      }
      return counts;
    });
  }

  Stream<Map<String, String>> _storeImagesByNameStream() {
    return FirebaseFirestore.instance.collection('tenants').snapshots().map((
      snapshot,
    ) {
      final images = <String, String>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final name =
            (data['namaToko'] ?? data['storeName'] ?? data['name'] ?? '')
                .toString()
                .trim()
                .toLowerCase();
        final img =
            (data['fotoBase64'] ??
                    data['imageBase64'] ??
                    data['foto'] ??
                    data['imageUrl'] ??
                    data['image'] ??
                    '')
                .toString()
                .trim();
        if (name.isNotEmpty && img.isNotEmpty) {
          images[name] = img;
        }
      }
      return images;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _TopBar(title: 'Toko Favorit'),
            Expanded(
              child: StreamBuilder<List<StoreProfileData>>(
                stream: FavoriteStoresState.instance.favoriteStoresStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: kDarkGreen),
                    );
                  }

                  final stores = snapshot.data ?? [];

                  if (stores.isEmpty) {
                    return const _EmptyFavorites();
                  }

                  return StreamBuilder<Map<String, int>>(
                    stream: _productCountByStoreStream(),
                    builder: (context, countSnapshot) {
                      final productCounts =
                          countSnapshot.data ?? const <String, int>{};

                      return StreamBuilder<Map<String, String>>(
                        stream: _storeImagesByNameStream(),
                        builder: (context, imageSnapshot) {
                          final tenantImages =
                              imageSnapshot.data ?? const <String, String>{};

                          return ListView.separated(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            itemCount: stores.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final profile = stores[index];
                              final key = profile.name.trim().toLowerCase();
                              final liveCount =
                                  productCounts[key] ?? profile.products.length;
                              final resolvedImage = tenantImages[key] ?? '';

                              return _FavoriteStoreTile(
                                profile: profile,
                                productCount: liveCount,
                                imageSource: resolvedImage,
                              );
                            },
                          );
                        },
                      );
                    },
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

// ==================== TOP BAR ====================
class _TopBar extends StatelessWidget {
  final String title;
  const _TopBar({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            color: kDarkGreen,
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: kDarkGreen,
              ),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }
}

// ==================== ITEM TOKO FAVORIT ====================
class _FavoriteStoreTile extends StatelessWidget {
  final StoreProfileData profile;
  final int productCount;
  final String imageSource;

  const _FavoriteStoreTile({
    required this.profile,
    required this.productCount,
    required this.imageSource,
  });

  Widget _buildStoreAvatar() {
    final fallback = Icon(
      Icons.storefront_outlined,
      color: kDarkGreen.withValues(alpha: 0.7),
      size: 26,
    );

    if (imageSource.isEmpty) {
      return fallback;
    }

    if (imageSource.startsWith('http://') ||
        imageSource.startsWith('https://')) {
      return Image.network(
        imageSource,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    try {
      final cleanBase64 = imageSource.contains(',')
          ? imageSource.split(',').last
          : imageSource;
      return Image.memory(
        base64Decode(cleanBase64),
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    } catch (_) {
      return fallback;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StoreDetailPage(storeName: profile.name),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kDarkGreen.withValues(alpha: 0.12)),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kLightGreen,
                border: Border.all(color: kDarkGreen.withValues(alpha: 0.3)),
              ),
              clipBehavior: Clip.antiAlias,
              child: _buildStoreAvatar(),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.name,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: kDarkGreen,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star, size: 13, color: Colors.amber),
                      const SizedBox(width: 3),
                      Text(
                        profile.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        '|',
                        style: TextStyle(color: Colors.black26, fontSize: 12),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$productCount Produk',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () =>
                  FavoriteStoresState.instance.remove(profile.name),
              icon: const Icon(
                Icons.favorite,
                color: Colors.redAccent,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== STATE KOSONG ====================
class _EmptyFavorites extends StatelessWidget {
  const _EmptyFavorites();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.favorite_border,
              size: 48,
              color: kDarkGreen.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 14),
            Text(
              'Belum ada toko favorit',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: kDarkGreen.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tekan "Ikuti" di halaman detail toko untuk menambahkannya ke sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: kDarkGreen.withValues(alpha: 0.5),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
