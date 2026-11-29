import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/api_service.dart';
import '../services/cart_controller.dart';
import '../utils/formatters.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({required this.cart, super.key});

  final CartController cart;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tableController = TextEditingController();
  final _notesController = TextEditingController();
  String _orderType = 'takeaway';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _tableController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (widget.cart.items.isEmpty || !_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final response = await ApiService.post('/orders', {
        'order_type': _orderType,
        'table_number': _orderType == 'dine_in'
            ? _tableController.text.trim()
            : null,
        'notes': _notesController.text.trim(),
        'payment_method_id': null,
        'items': widget.cart.items
            .map(
              (item) => {
                'product_id': item.product.id,
                'quantity': item.quantity,
              },
            )
            .toList(),
      });

      if (!mounted) return;
      if (response.statusCode != 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _responseMessage(response.body, 'Pesanan gagal dibuat'),
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      final responseData = jsonDecode(response.body) as Map<String, dynamic>;
      final data = responseData['data'] as Map<String, dynamic>? ?? {};
      final orderCode = data['order_code']?.toString() ?? 'Pesanan baru';
      final totalPrice = data['total_price'] is num
          ? (data['total_price'] as num).round()
          : int.tryParse(data['total_price']?.toString() ?? '') ??
                widget.cart.totalPrice;
      widget.cart.clear();

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(
            Icons.check_circle,
            color: Color(0xFF6F4E37),
            size: 44,
          ),
          title: const Text('Pesanan berhasil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                orderCode,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text('Total ${formatRupiah(totalPrice)}'),
              const SizedBox(height: 8),
              const Text('Pembayaran akan dikonfirmasi kemudian.'),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.pop(context);
              },
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6F4E37),
              ),
              child: const Text('Selesai'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tidak dapat membuat pesanan: $error'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F3EE),
      appBar: AppBar(
        title: Text(
          'Keranjang',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: const Color(0xFF3E2723),
          ),
        ),
        backgroundColor: const Color(0xFFF7F3EE),
        foregroundColor: const Color(0xFF6F4E37),
      ),
      body: AnimatedBuilder(
        animation: widget.cart,
        builder: (context, _) {
          if (widget.cart.items.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.shopping_bag_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Text('Keranjang masih kosong'),
                  Text('Tambahkan menu favoritmu terlebih dahulu.'),
                ],
              ),
            );
          }

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                ...widget.cart.items.map(_buildCartItem),
                const SizedBox(height: 16),
                _buildSectionTitle('Tipe pesanan'),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'takeaway',
                      label: Text('Takeaway'),
                      icon: Icon(Icons.takeout_dining),
                    ),
                    ButtonSegment(
                      value: 'dine_in',
                      label: Text('Dine-in'),
                      icon: Icon(Icons.restaurant),
                    ),
                  ],
                  selected: {_orderType},
                  onSelectionChanged: (selection) {
                    setState(() => _orderType = selection.first);
                  },
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: const Color(0xFFE7D8C8),
                    selectedForegroundColor: const Color(0xFF3E2723),
                  ),
                ),
                if (_orderType == 'dine_in') ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _tableController,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('Nomor meja'),
                    validator: (value) {
                      if (_orderType == 'dine_in' &&
                          (value == null || value.trim().isEmpty)) {
                        return 'Nomor meja wajib diisi untuk dine-in';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: _inputDecoration('Catatan pesanan (opsional)'),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Color(0xFF6F4E37)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Metode pembayaran akan dikonfirmasi setelah pesanan dibuat.',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: AnimatedBuilder(
        animation: widget.cart,
        builder: (context, _) {
          if (widget.cart.items.isEmpty) return const SizedBox.shrink();
          return SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.cart.itemCount} item',
                          style: TextStyle(color: Colors.brown.shade400),
                        ),
                        Text(
                          formatRupiah(widget.cart.totalPrice),
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF3E2723),
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _placeOrder,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF6F4E37),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 14,
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Pesan'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCartItem(CartEntry item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child:
                item.product.imagePath != null &&
                    item.product.imagePath!.isNotEmpty
                ? Image.network(
                    item.product.imagePath!,
                    width: 68,
                    height: 68,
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
                  item.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF3E2723),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatRupiah(item.product.price),
                  style: const TextStyle(color: Color(0xFF7B5B43)),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => widget.cart.decrement(item.product),
            icon: const Icon(Icons.remove_circle_outline),
            color: const Color(0xFF6F4E37),
          ),
          Text(
            '${item.quantity}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          IconButton(
            onPressed: () => widget.cart.add(item.product),
            icon: const Icon(Icons.add_circle_outline),
            color: const Color(0xFF6F4E37),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 68,
      height: 68,
      color: const Color(0xFFE9E1D8),
      child: const Icon(Icons.coffee, color: Color(0xFF8A6B52)),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontWeight: FontWeight.bold,
        fontSize: 16,
        color: const Color(0xFF3E2723),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }
}
