import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/payment_method.dart';
import '../services/api_service.dart';
import '../services/cart_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'payment_screen.dart';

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
  String _paymentMethodCode = 'qris_demo';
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
        'payment_method_code': _paymentMethodCode,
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
      final orderIdValue = data['order_id'];
      final orderId = orderIdValue is num
          ? orderIdValue.toInt()
          : int.tryParse(orderIdValue?.toString() ?? '');
      if (orderId == null) {
        throw const FormatException('Server tidak mengembalikan ID pesanan');
      }
      final totalPrice = data['total_price'] is num
          ? (data['total_price'] as num).round()
          : int.tryParse(data['total_price']?.toString() ?? '') ??
                widget.cart.totalPrice;
      widget.cart.clear();

      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            orderId: orderId,
            orderCode: orderCode,
            totalPrice: totalPrice,
            paymentMethodCode: _paymentMethodCode,
          ),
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
      backgroundColor: CafeColors.canvas,
      appBar: AppBar(
        title: Text(
          'Keranjang',
          style: GoogleFonts.dmSans(
            fontWeight: FontWeight.w700,
            color: CafeColors.espresso,
          ),
        ),
        backgroundColor: CafeColors.canvas,
        foregroundColor: CafeColors.espresso,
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
                    selectedBackgroundColor: CafeColors.soft,
                    selectedForegroundColor: CafeColors.espresso,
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
                _buildPaymentMethods(),
                const SizedBox(height: 14),
                _buildDemoNotice(),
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
                color: CafeColors.surface,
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
                          style: const TextStyle(color: CafeColors.muted),
                        ),
                        Text(
                          formatRupiah(widget.cart.totalPrice),
                          style: GoogleFonts.dmSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: CafeColors.espresso,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _placeOrder,
                    style: FilledButton.styleFrom(
                      backgroundColor: CafeColors.espresso,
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
                        : const Text('Lanjut ke pembayaran'),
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
        color: CafeColors.surface,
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
                    color: CafeColors.espresso,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatRupiah(item.product.price),
                  style: const TextStyle(color: CafeColors.coffee),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => widget.cart.decrement(item.product),
            icon: const Icon(Icons.remove_circle_outline),
            color: CafeColors.coffee,
          ),
          Text(
            '${item.quantity}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          IconButton(
            onPressed: () => widget.cart.add(item.product),
            icon: const Icon(Icons.add_circle_outline),
            color: CafeColors.coffee,
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 68,
      height: 68,
      color: CafeColors.soft,
      child: const Icon(Icons.coffee, color: CafeColors.coffee),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.dmSans(
        fontWeight: FontWeight.w700,
        fontSize: 16,
        color: CafeColors.espresso,
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: CafeColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: CafeColors.line),
      ),
    );
  }

  Widget _buildPaymentMethods() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Metode pembayaran'),
        const SizedBox(height: 10),
        ...PaymentMethodOption.options.map((method) {
          final selected = _paymentMethodCode == method.code;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: selected ? CafeColors.soft : CafeColors.surface,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () => setState(() => _paymentMethodCode = method.code),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: selected ? CafeColors.coffee : CafeColors.line,
                      width: selected ? 1.4 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(method.icon, color: CafeColors.coffee),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              method.name,
                              style: const TextStyle(
                                color: CafeColors.espresso,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              method.description,
                              style: const TextStyle(
                                color: CafeColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: selected ? CafeColors.coffee : CafeColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDemoNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF4E7D7),
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.science_outlined, color: CafeColors.coffee, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Pembayaran ini simulasi untuk demo. Tidak ada uang yang ditagihkan.',
              style: TextStyle(
                color: CafeColors.espresso,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
