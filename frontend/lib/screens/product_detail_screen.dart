import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/product.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({
    required this.product,
    required this.showAddToCart,
    this.onAddToCart,
    super.key,
  });

  final Product product;
  final bool showAddToCart;
  final VoidCallback? onAddToCart;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CafeColors.canvas,
      appBar: AppBar(title: const Text('Detail menu')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(aspectRatio: 1.12, child: _buildImage()),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  product.categoryName.toUpperCase(),
                  style: GoogleFonts.dmSans(
                    color: CafeColors.caramel,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              _availabilityBadge(),
            ],
          ),
          const SizedBox(height: 7),
          Text(product.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            formatRupiah(product.price),
            style: GoogleFonts.dmSans(
              color: CafeColors.coffee,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Tentang menu ini',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            product.description?.trim().isNotEmpty == true
                ? product.description!.trim()
                : 'Belum ada deskripsi untuk menu ini.',
            style: const TextStyle(
              color: CafeColors.muted,
              fontSize: 15,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CafeColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: CafeColors.line),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.local_cafe_outlined, color: CafeColors.coffee),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Disiapkan setelah dipesan. Nikmati selagi hangat.',
                    style: TextStyle(color: CafeColors.espresso, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: showAddToCart
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                child: FilledButton.icon(
                  onPressed: onAddToCart,
                  icon: Icon(
                    product.isAvailable
                        ? Icons.add_shopping_cart
                        : Icons.remove_shopping_cart_outlined,
                  ),
                  label: Text(
                    product.isAvailable
                        ? 'Tambah ke keranjang · ${formatRupiah(product.price)}'
                        : 'Menu sedang habis',
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildImage() {
    final imagePath = product.imagePath;
    if (imagePath == null || imagePath.isEmpty) return _imagePlaceholder();
    return Image.network(
      imagePath,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _imagePlaceholder(),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: CafeColors.soft,
      alignment: Alignment.center,
      child: const Icon(
        Icons.local_cafe_outlined,
        size: 64,
        color: CafeColors.coffee,
      ),
    );
  }

  Widget _availabilityBadge() {
    final color = product.isAvailable
        ? const Color(0xFF3D6A4D)
        : CafeColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: product.isAvailable ? const Color(0xFFE8F0E7) : CafeColors.soft,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        product.isAvailable ? 'Tersedia' : 'Habis',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
