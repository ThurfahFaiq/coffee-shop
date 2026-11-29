import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/order.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';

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
      backgroundColor: const Color(0xFFF7F3EE),
      appBar: AppBar(
        title: Text(
          widget.isAdmin ? 'Pesanan Masuk' : 'Pesanan Saya',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: const Color(0xFF3E2723),
          ),
        ),
        backgroundColor: const Color(0xFFF7F3EE),
        foregroundColor: const Color(0xFF6F4E37),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF6F4E37)),
            )
          : _errorMessage != null
          ? _buildErrorState()
          : _orders.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: _loadOrders,
              color: const Color(0xFF6F4E37),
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
      color: Colors.white,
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
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF3E2723),
                        ),
                      ),
                      if (widget.isAdmin && order.customerName != null)
                        Text(
                          order.customerName!,
                          style: TextStyle(color: Colors.brown.shade400),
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
                  color: const Color(0xFF8A6B52),
                ),
                const SizedBox(width: 6),
                Text(
                  order.type == 'dine_in'
                      ? 'Dine-in${order.tableNumber == null ? '' : ' · Meja ${order.tableNumber}'}'
                      : 'Takeaway',
                  style: const TextStyle(color: Color(0xFF6F4E37)),
                ),
                const Spacer(),
                if (order.createdAt != null)
                  Text(
                    _formatDate(order.createdAt!),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.brown.shade300,
                    ),
                  ),
              ],
            ),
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
                  color: Colors.brown.shade400,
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
                    color: Color(0xFF6F4E37),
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
            ] else if (!widget.isAdmin && order.status == 'menunggu') ...[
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
            style: TextStyle(color: Colors.brown.shade300),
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
            const Icon(Icons.cloud_off_outlined, size: 54, color: Colors.brown),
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
        return const Color(0xFF9A6B13);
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
