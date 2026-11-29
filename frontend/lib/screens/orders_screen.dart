import 'dart:convert';

import 'package:flutter/material.dart';
import '../models/order.dart';
import '../models/payment_method.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'payment_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({required this.isAdmin, super.key});

  final bool isAdmin;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<Order> _orders = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await ApiService.get('/orders');
      final body = jsonDecode(response.body);
      if (!mounted) return;

      if (response.statusCode != 200) {
        setState(() {
          _errorMessage = _responseMessage(
            response.body,
            'Pesanan gagal dimuat',
          );
          _isLoading = false;
        });
        return;
      }

      final rawOrders = body is Map<String, dynamic> ? body['data'] : null;
      if (rawOrders is! List) {
        setState(() {
          _errorMessage = 'Format data pesanan dari server tidak valid';
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _orders = rawOrders
            .whereType<Map<String, dynamic>>()
            .map(Order.fromJson)
            .toList();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Tidak dapat memuat pesanan: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _updateStatus(Order order, String status) async {
    try {
      final response = await ApiService.patch('/orders/${order.id}/status', {
        'status': status,
      });
      if (!mounted) return;
      if (response.statusCode == 200) {
        await _loadOrders();
      } else {
        _showMessage(
          _responseMessage(response.body, 'Status gagal diperbarui'),
        );
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage('Tidak dapat memperbarui status: $error');
    }
  }

  Future<void> _cancelOrder(Order order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: Text('Pesanan ${order.code} akan dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final response = await ApiService.patch(
        '/orders/${order.id}/cancel',
        const {},
      );
      if (!mounted) return;
      if (response.statusCode == 200) {
        _showMessage('Pesanan berhasil dibatalkan');
        await _loadOrders();
      } else {
        _showMessage(
          _responseMessage(response.body, 'Pesanan gagal dibatalkan'),
        );
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage('Tidak dapat membatalkan pesanan: $error');
    }
  }

  Future<void> _resumePayment(Order order) async {
    final method = PaymentMethodOption.fromCode(order.paymentMethodCode);
    if (method == null) {
      _showMessage('Metode pembayaran pesanan ini tidak tersedia');
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
          orderId: order.id,
          orderCode: order.code,
          totalPrice: order.totalPrice,
          paymentMethodCode: method.code,
        ),
      ),
    );
    if (mounted) await _loadOrders();
  }

  List<String> _nextStatuses(String status) {
    switch (status) {
      case 'menunggu':
        return const ['diproses', 'dibatalkan'];
      case 'diproses':
        return const ['siap'];
      case 'siap':
        return const ['selesai'];
      default:
        return const [];
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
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
          widget.isAdmin ? 'Pesanan Masuk' : 'Pesanan Saya',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        backgroundColor: CafeColors.canvas,
        foregroundColor: CafeColors.espresso,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: CafeColors.coffee),
            )
          : _errorMessage != null
          ? _buildErrorState()
          : _orders.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: _loadOrders,
              color: CafeColors.coffee,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: _orders.length,
                itemBuilder: (context, index) =>
                    _buildOrderCard(_orders[index]),
              ),
            ),
    );
  }

  Widget _buildOrderCard(Order order) {
    final statuses = _nextStatuses(order.status);
    final statusColor = _statusColor(order.status);
    return Card(
      color: CafeColors.surface,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.code,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: CafeColors.espresso,
                            ),
                      ),
                      if (widget.isAdmin && order.customerName != null)
                        Text(
                          order.customerName!,
                          style: const TextStyle(color: CafeColors.muted),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(order.status),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  order.type == 'dine_in'
                      ? Icons.restaurant
                      : Icons.takeout_dining,
                  size: 18,
                  color: CafeColors.coffee,
                ),
                const SizedBox(width: 6),
                Text(
                  order.type == 'dine_in'
                      ? 'Dine-in${order.tableNumber == null ? '' : ' · Meja ${order.tableNumber}'}'
                      : 'Takeaway',
                  style: const TextStyle(color: CafeColors.espresso),
                ),
                const Spacer(),
                if (order.createdAt != null)
                  Text(
                    _formatDate(order.createdAt!),
                    style: TextStyle(fontSize: 12, color: CafeColors.muted),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            _buildPaymentStatus(order),
            const Divider(height: 24),
            ...order.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.quantity} × ${item.productName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(formatRupiah(item.subtotal)),
                  ],
                ),
              ),
            ),
            if (order.notes != null && order.notes!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Catatan: ${order.notes}',
                style: TextStyle(
                  color: CafeColors.muted,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const Divider(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total pesanan',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  formatRupiah(order.totalPrice),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: CafeColors.coffee,
                  ),
                ),
              ],
            ),
            if (widget.isAdmin && statuses.isNotEmpty) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: PopupMenuButton<String>(
                  onSelected: (status) => _updateStatus(order, status),
                  itemBuilder: (context) => statuses
                      .map(
                        (status) => PopupMenuItem(
                          value: status,
                          child: Text('Ubah ke ${_statusLabel(status)}'),
                        ),
                      )
                      .toList(),
                  child: const Chip(
                    avatar: Icon(Icons.sync, size: 18),
                    label: Text('Ubah status'),
                  ),
                ),
              ),
            ] else if (!widget.isAdmin &&
                order.paymentStatus != 'paid' &&
                order.paymentMethodCode != null &&
                order.status != 'dibatalkan') ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _resumePayment(order),
                  icon: const Icon(Icons.payments_outlined, size: 18),
                  label: const Text('Lanjutkan pembayaran demo'),
                ),
              ),
            ],
            if (!widget.isAdmin && order.status == 'menunggu') ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _cancelOrder(order),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Batalkan pesanan'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentStatus(Order order) {
    final method = PaymentMethodOption.fromCode(order.paymentMethodCode);
    final isPaid = order.paymentStatus == 'paid';
    return Row(
      children: [
        Icon(
          method?.icon ?? Icons.payments_outlined,
          size: 17,
          color: CafeColors.coffee,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            method == null ? 'Pembayaran belum dipilih' : method.name,
            style: const TextStyle(fontSize: 12, color: CafeColors.muted),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: isPaid ? const Color(0xFFE8F0E7) : const Color(0xFFF0E1D2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            isPaid ? 'Berhasil · DEMO' : 'Belum dibayar',
            style: TextStyle(
              color: isPaid ? const Color(0xFF3D6A4D) : CafeColors.coffee,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 58,
            color: Color(0xFFB7A798),
          ),
          const SizedBox(height: 12),
          Text(
            widget.isAdmin
                ? 'Belum ada pesanan masuk'
                : 'Belum ada riwayat pesanan',
          ),
          const SizedBox(height: 8),
          Text(
            'Tarik ke bawah untuk memuat ulang.',
            style: const TextStyle(color: CafeColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 54,
              color: CafeColors.coffee,
            ),
            const SizedBox(height: 12),
            Text(_errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton.tonal(
              onPressed: _loadOrders,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'diproses':
        return Colors.blue.shade700;
      case 'siap':
        return Colors.deepPurple.shade600;
      case 'selesai':
        return Colors.green.shade700;
      case 'dibatalkan':
        return Colors.redAccent;
      default:
        return CafeColors.coffee;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'menunggu':
        return 'Menunggu';
      case 'diproses':
        return 'Diproses';
      case 'siap':
        return 'Siap';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year} · ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}
