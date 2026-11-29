import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/product.dart';
import '../services/api_service.dart';
import '../services/cart_controller.dart';
import '../utils/formatters.dart';
import 'add_product_screen.dart';
import 'cart_screen.dart';
import 'login_screen.dart';
import 'orders_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final CartController _cart = CartController();
  List<Product> _products = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _role = 'customer';

  bool get _isAdmin => _role == 'admin';

  @override
  void initState() {
    super.initState();
    _cart.addListener(_onCartChanged);
    _fetchProducts();
    _getRole();
  }

  @override
  void dispose() {
    _cart.removeListener(_onCartChanged);
    _cart.dispose();
    super.dispose();
  }

  void _onCartChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _getRole() async {
    final role = await ApiService.getRole();
    if (mounted && role != null) {
      setState(() => _role = role);
    }
  }

  Future<void> _fetchProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final response = await ApiService.get('/products');
      final body = jsonDecode(response.body);
      if (!mounted) return;

      if (response.statusCode != 200) {
        setState(() {
          _errorMessage = _responseMessage(
            response.body,
            'Gagal memuat produk',
          );
          _isLoading = false;
        });
        return;
      }

      final rawProducts = body is Map<String, dynamic> ? body['data'] : null;
      if (rawProducts is! List) {
        setState(() {
          _errorMessage = 'Format data produk dari server tidak valid';
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _products = rawProducts
            .whereType<Map<String, dynamic>>()
            .map(Product.fromJson)
            .toList();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Tidak dapat memuat produk: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _openProductForm({Product? product}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddProductScreen(product: product)),
    );
    if (saved == true) _fetchProducts();
  }

  Future<void> _deleteProduct(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('Produk "${product.name}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final response = await ApiService.delete('/products/${product.id}');
      if (!mounted) return;
      if (response.statusCode == 200) {
        _showMessage('Produk berhasil dihapus');
        await _fetchProducts();
      } else {
        _showMessage(_responseMessage(response.body, 'Produk gagal dihapus'));
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage('Tidak dapat menghapus produk: $error');
    }
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _openOrders() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OrdersScreen(isAdmin: _isAdmin)),
    );
  }

  void _openCart() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CartScreen(cart: _cart)),
    );
  }

  String _responseMessage(String body, String fallback) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic> && decoded['message'] is String) {
        return decoded['message'] as String;
      }
    } on FormatException {
      return fallback;
    }
    return fallback;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F3EE),
      appBar: AppBar(
        title: Text(
          'Kopi Kita',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: const Color(0xFF3E2723),
          ),
        ),
        backgroundColor: const Color(0xFFF7F3EE),
        actions: [
          IconButton(
            tooltip: _isAdmin ? 'Pesanan masuk' : 'Pesanan saya',
            onPressed: _openOrders,
            icon: Icon(
              _isAdmin ? Icons.receipt_long_outlined : Icons.receipt_long,
              color: const Color(0xFF6F4E37),
            ),
          ),
          if (!_isAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: IconButton(
                tooltip: 'Keranjang',
                onPressed: _openCart,
                icon: Badge(
                  label: Text('${_cart.itemCount}'),
                  isLabelVisible: _cart.itemCount > 0,
                  backgroundColor: const Color(0xFFB36B3C),
                  child: const Icon(
                    Icons.shopping_bag_outlined,
                    color: Color(0xFF6F4E37),
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout, color: Color(0xFF6F4E37)),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchProducts,
        color: const Color(0xFF6F4E37),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            _buildWelcomeCard(),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isAdmin ? 'Kelola menu' : 'Menu favorit',
                    style: GoogleFonts.poppins(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF3E2723),
                    ),
                  ),
                ),
                Text(
                  '${_products.length} produk',
                  style: TextStyle(color: Colors.brown.shade400),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFF6F4E37)),
                ),
              )
            else if (_errorMessage != null)
              _buildErrorState()
            else if (_products.isEmpty)
              _buildEmptyState()
            else
              ..._products.map(_buildProductCard),
          ],
        ),
      ),
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openProductForm(),
              backgroundColor: const Color(0xFF6F4E37),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Produk'),
            )
          : null,
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF6F4E37), Color(0xFF9A7152)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isAdmin ? 'Kelola kedai' : 'Selamat datang',
                  style: GoogleFonts.poppins(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isAdmin ? 'Menu hari ini' : 'Temukan kopi favoritmu',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 19,
                    height: 1.25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  _isAdmin
                      ? 'Perbarui produk dan pantau pesanan masuk.'
                      : 'Diracik segar, menemani harimu.',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.coffee, size: 48, color: Colors.white70),
        ],
      ),
    );
  }

  Widget _buildProductCard(Product product) {
    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: product.imagePath != null && product.imagePath!.isNotEmpty
                  ? Image.network(
                      product.imagePath!,
                      width: 82,
                      height: 82,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _imagePlaceholder(),
                    )
                  : _imagePlaceholder(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF3E2723),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    product.categoryName,
                    style: TextStyle(
                      color: Colors.brown.shade300,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatRupiah(product.price),
                    style: const TextStyle(
                      color: Color(0xFF6F4E37),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (!product.isAvailable)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Habis',
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            if (_isAdmin)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit produk',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openProductForm(product: product),
                    icon: const Icon(Icons.edit_outlined),
                    color: const Color(0xFF6F4E37),
                  ),
                  IconButton(
                    tooltip: 'Hapus produk',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _deleteProduct(product),
                    icon: const Icon(Icons.delete_outline),
                    color: Colors.redAccent,
                  ),
                ],
              )
            else
              IconButton.filledTonal(
                tooltip: 'Tambah ke keranjang',
                onPressed: product.isAvailable
                    ? () {
                        _cart.add(product);
                        _showMessage(
                          '${product.name} ditambahkan ke keranjang',
                        );
                      }
                    : null,
                style: IconButton.styleFrom(
                  foregroundColor: const Color(0xFF6F4E37),
                  backgroundColor: const Color(0xFFF1E7DC),
                ),
                icon: const Icon(Icons.add),
              ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 82,
      height: 82,
      color: const Color(0xFFE9E1D8),
      child: const Icon(Icons.coffee, color: Color(0xFF8A6B52), size: 32),
    );
  }

  Widget _buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 44),
      child: Column(
        children: [
          Icon(Icons.coffee_outlined, size: 54, color: Color(0xFFB7A798)),
          SizedBox(height: 12),
          Text('Belum ada produk. Tarik ke bawah untuk memuat ulang.'),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 48, color: Colors.brown),
          const SizedBox(height: 10),
          Text(_errorMessage!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _fetchProducts,
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}
