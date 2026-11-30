import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/product.dart';
import '../services/api_service.dart';
import '../services/cart_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'add_product_screen.dart';
import 'cart_screen.dart';
import 'orders_screen.dart';
import 'product_detail_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final CartController _cart = CartController();
  final TextEditingController _searchController = TextEditingController();
  List<Product> _products = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _role = 'customer';
  String _searchQuery = '';
  String _selectedCategory = 'Semua';
  int _selectedTab = 0;

  bool get _isAdmin => _role == 'admin';
  List<String> get _categories => [
    'Semua',
    ..._products.map((product) => product.categoryName).toSet(),
  ];

  List<Product> get _visibleProducts {
    return _products.where((product) {
      final matchesCategory =
          _selectedCategory == 'Semua' ||
          product.categoryName == _selectedCategory;
      final matchesSearch = product.name.toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
      return matchesCategory && matchesSearch;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _cart.addListener(_onCartChanged);
    _searchController.addListener(_onSearchChanged);
    _fetchProducts();
    _getRole();
  }

  @override
  void dispose() {
    _cart.removeListener(_onCartChanged);
    _cart.dispose();
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    super.dispose();
  }

  void _onCartChanged() {
    if (mounted) setState(() {});
  }

  void _onSearchChanged() {
    setState(() => _searchQuery = _searchController.text.trim());
  }

  Future<void> _getRole() async {
    final role = await ApiService.getRole();
    if (mounted && role != null) {
      setState(() {
        _role = role;
        if (_isAdmin && _selectedTab == 2) _selectedTab = 0;
      });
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
        if (!_categories.contains(_selectedCategory)) {
          _selectedCategory = 'Semua';
        }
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
    if (saved == true && mounted) _fetchProducts();
  }

  void _openProductDetails(Product product) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(
          product: product,
          showAddToCart: !_isAdmin,
          onAddToCart: product.isAvailable
              ? () {
                  _cart.add(product);
                  Navigator.pop(context);
                  _showMessage('${product.name} ditambahkan ke keranjang');
                }
              : null,
        ),
      ),
    );
  }

  void _openProfile() {
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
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
    final destinations = <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.storefront_outlined),
        selectedIcon: Icon(Icons.storefront),
        label: 'Menu',
      ),
      NavigationDestination(
        icon: Icon(
          _isAdmin ? Icons.inbox_outlined : Icons.receipt_long_outlined,
        ),
        selectedIcon: Icon(_isAdmin ? Icons.inbox : Icons.receipt_long),
        label: _isAdmin ? 'Pesanan' : 'Riwayat',
      ),
      if (!_isAdmin)
        NavigationDestination(
          icon: Badge(
            label: Text('${_cart.itemCount}'),
            isLabelVisible: _cart.itemCount > 0,
            backgroundColor: CafeColors.caramel,
            child: const Icon(Icons.shopping_bag_outlined),
          ),
          selectedIcon: Badge(
            label: Text('${_cart.itemCount}'),
            isLabelVisible: _cart.itemCount > 0,
            backgroundColor: CafeColors.caramel,
            child: const Icon(Icons.shopping_bag),
          ),
          label: 'Keranjang',
        ),
    ];

    return Scaffold(
      backgroundColor: CafeColors.canvas,
      body: _selectedTab == 0
          ? _buildMenuTab()
          : _selectedTab == 1
          ? OrdersScreen(isAdmin: _isAdmin)
          : CartScreen(cart: _cart),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        destinations: destinations,
        onDestinationSelected: (index) {
          setState(() => _selectedTab = index);
        },
        backgroundColor: CafeColors.surface,
        indicatorColor: CafeColors.soft,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 68,
      ),
    );
  }

  Widget _buildMenuTab() {
    return Scaffold(
      backgroundColor: CafeColors.canvas,
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            const Icon(Icons.local_cafe_outlined, size: 20),
            const SizedBox(width: 8),
            Text(
              'KOPI KITA',
              style: GoogleFonts.dmSans(
                fontSize: 13,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Profil',
            onPressed: _openProfile,
            icon: const Icon(Icons.account_circle_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchProducts,
        color: CafeColors.coffee,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
          children: [
            _buildEditorialHeading(),
            const SizedBox(height: 22),
            _buildSearchField(),
            const SizedBox(height: 22),
            if (!_isLoading && _products.isNotEmpty) _buildCategories(),
            const SizedBox(height: 22),
            _buildMenuContent(),
          ],
        ),
      ),
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openProductForm(),
              backgroundColor: CafeColors.espresso,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Produk baru'),
            )
          : null,
    );
  }

  Widget _buildEditorialHeading() {
    final hour = DateTime.now().hour;
    final greeting = hour < 11
        ? 'PAGI YANG BAIK'
        : hour < 15
        ? 'JEDA SIANG'
        : 'SORE MENJELANG';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: GoogleFonts.dmSans(
            fontSize: 10,
            letterSpacing: 2,
            fontWeight: FontWeight.w800,
            color: CafeColors.caramel,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _isAdmin ? 'Ruang kerja\nkedai.' : 'Temukan jeda\ndi harimu.',
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: 9),
        Text(
          _isAdmin
              ? 'Atur menu dan ikuti pesanan yang sedang berjalan.'
              : 'Kopi yang diracik baik, dinikmati tanpa terburu-buru.',
          style: const TextStyle(
            color: CafeColors.muted,
            fontSize: 14,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Cari kopi atau camilan',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: _searchController.clear,
                icon: const Icon(Icons.close),
              ),
      ),
    );
  }

  Widget _buildCategories() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final selected = category == _selectedCategory;
          return ChoiceChip(
            label: Text(category),
            selected: selected,
            onSelected: (_) => setState(() => _selectedCategory = category),
            showCheckmark: false,
            selectedColor: CafeColors.espresso,
            backgroundColor: CafeColors.surface,
            side: BorderSide(
              color: selected ? CafeColors.espresso : CafeColors.line,
            ),
            labelStyle: TextStyle(
              color: selected ? Colors.white : CafeColors.coffee,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          );
        },
      ),
    );
  }

  Widget _buildMenuContent() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: CircularProgressIndicator(color: CafeColors.coffee),
        ),
      );
    }
    if (_errorMessage != null) {
      return _buildMessageState(
        icon: Icons.cloud_off_outlined,
        message: _errorMessage!,
        action: TextButton(
          onPressed: _fetchProducts,
          child: const Text('Coba lagi'),
        ),
      );
    }

    final products = _visibleProducts;
    if (products.isEmpty) {
      return _buildMessageState(
        icon: Icons.search_off,
        message: _products.isEmpty
            ? 'Menu sedang disiapkan.'
            : 'Tidak ada menu yang cocok dengan pencarianmu.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _isAdmin ? 'Produk kedai' : 'Pilihan hari ini',
                style: Theme.of(
                  context,
                ).textTheme.headlineSmall?.copyWith(fontSize: 22),
              ),
            ),
            Text(
              '${products.length} item',
              style: const TextStyle(color: CafeColors.muted, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 14),
        GridView.builder(
          itemCount: products.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 250,
          ),
          itemBuilder: (context, index) => _buildProductCard(products[index]),
        ),
      ],
    );
  }

  Widget _buildProductCard(Product product) {
    return Material(
      color: CafeColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: CafeColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openProductDetails(product),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildProductImage(product),
                  if (!product.isAvailable)
                    Container(
                      color: CafeColors.espresso.withValues(alpha: 0.62),
                      alignment: Alignment.center,
                      child: const Text(
                        'HABIS',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ),
                  if (_isAdmin)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(12),
                        child: PopupMenuButton<String>(
                          tooltip: 'Kelola produk',
                          onSelected: (action) {
                            if (action == 'edit') {
                              _openProductForm(product: product);
                            } else if (action == 'delete') {
                              _deleteProduct(product);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.edit_outlined),
                                title: Text('Edit'),
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                                title: Text('Hapus'),
                              ),
                            ),
                          ],
                          icon: const Icon(
                            Icons.more_horiz,
                            color: CafeColors.espresso,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.categoryName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      fontSize: 9,
                      letterSpacing: 1.15,
                      fontWeight: FontWeight.w800,
                      color: CafeColors.caramel,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: CafeColors.espresso,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          formatRupiah(product.price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CafeColors.coffee,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!_isAdmin)
                        SizedBox(
                          width: 31,
                          height: 31,
                          child: IconButton.filled(
                            padding: EdgeInsets.zero,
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
                              backgroundColor: CafeColors.espresso,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.add, size: 18),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage(Product product) {
    final imagePath = product.imagePath;
    if (imagePath == null || imagePath.isEmpty) {
      return _productImagePlaceholder();
    }
    return Image.network(
      imagePath,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _productImagePlaceholder(),
    );
  }

  Widget _productImagePlaceholder() {
    return Container(
      color: CafeColors.soft,
      alignment: Alignment.center,
      child: const Icon(
        Icons.local_cafe_outlined,
        color: CafeColors.coffee,
        size: 42,
      ),
    );
  }

  Widget _buildMessageState({
    required IconData icon,
    required String message,
    Widget? action,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 38),
      child: Column(
        children: [
          Icon(icon, size: 44, color: CafeColors.muted),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          ?action,
        ],
      ),
    );
  }
}
