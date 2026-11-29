import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/payment_method.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    required this.orderId,
    required this.orderCode,
    required this.totalPrice,
    required this.paymentMethodCode,
    super.key,
  });

  final int orderId;
  final String orderCode;
  final int totalPrice;
  final String paymentMethodCode;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _isPaying = false;
  String? _paymentReference;

  PaymentMethodOption? get _method =>
      PaymentMethodOption.fromCode(widget.paymentMethodCode);

  Future<void> _completeDemoPayment() async {
    if (_isPaying || _paymentReference != null) return;
    if (_method == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Metode pembayaran tidak dikenali')),
      );
      return;
    }
    setState(() => _isPaying = true);

    try {
      final response = await ApiService.post(
        '/orders/${widget.orderId}/simulate-payment',
        const {},
      );
      final body = jsonDecode(response.body);
      if (!mounted) return;

      if (response.statusCode != 200) {
        final message = body is Map<String, dynamic>
            ? body['message']?.toString() ?? 'Pembayaran simulasi gagal'
            : 'Pembayaran simulasi gagal';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: CafeColors.espresso,
          ),
        );
        return;
      }

      final data = body is Map<String, dynamic>
          ? body['data'] as Map<String, dynamic>? ?? {}
          : <String, dynamic>{};
      final paymentReference = data['payment_reference']?.toString();
      if (data['payment_status'] != 'paid' ||
          paymentReference == null ||
          paymentReference.isEmpty) {
        throw const FormatException(
          'Server tidak mengembalikan status pembayaran yang valid',
        );
      }
      setState(() {
        _paymentReference = paymentReference;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tidak dapat menyimpan pembayaran demo: $error'),
          backgroundColor: CafeColors.espresso,
        ),
      );
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPaid = _paymentReference != null;
    return Scaffold(
      backgroundColor: CafeColors.canvas,
      appBar: AppBar(
        title: const Text('Pembayaran'),
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _buildDemoBanner(),
          const SizedBox(height: 18),
          _buildOrderSummary(),
          const SizedBox(height: 20),
          Text(
            isPaid ? 'Pembayaran tercatat' : _method?.name ?? 'Pembayaran',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          if (isPaid) _buildSuccessDetails() else _buildMethodDetails(),
          const SizedBox(height: 18),
          if (!isPaid)
            const Text(
              'Ini hanya simulasi untuk pengujian aplikasi. Jangan gunakan detail ini untuk mengirim uang atau memasukkan data kartu.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: CafeColors.muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
          child: isPaid
              ? FilledButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('Selesai · kembali ke pesanan'),
                )
              : FilledButton.icon(
                  onPressed: _isPaying || _method == null
                      ? null
                      : _completeDemoPayment,
                  icon: _isPaying
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    _isPaying
                        ? 'Menyimpan simulasi...'
                        : 'Simulasikan pembayaran berhasil',
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildDemoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0E1D2),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE5CDB8)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.science_outlined, color: CafeColors.coffee),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MODE SIMULASI',
                  style: TextStyle(
                    color: CafeColors.espresso,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Tidak ada pembayaran nyata. Tidak ada uang yang ditagihkan.',
                  style: TextStyle(
                    color: CafeColors.coffee,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: CafeColors.espresso,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TOTAL PESANAN',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            formatRupiah(widget.totalPrice),
            style: GoogleFonts.playfairDisplay(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Divider(color: Colors.white24, height: 22),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Kode pesanan',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
              Text(
                widget.orderCode,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMethodDetails() {
    final method = _method;
    if (method == null) {
      return const Text('Metode pembayaran ini tidak tersedia.');
    }
    switch (method.code) {
      case 'qris_demo':
        return _buildQrisDemo();
      case 'bca_demo':
        return _buildBcaDemo();
      case 'card_demo':
        return _buildCardDemo();
      case 'cash_demo':
        return _buildCashDemo();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildQrisDemo() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _detailDecoration(),
      child: Column(
        children: [
          Container(
            width: 232,
            height: 232,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CafeColors.line),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(208, 208),
                  painter: _DemoPatternPainter(),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: CafeColors.caramel),
                  ),
                  child: Text(
                    'DEMO',
                    style: GoogleFonts.dmSans(
                      color: CafeColors.espresso,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'KODE DEMO · TIDAK DAPAT DIPINDAI',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 10,
              letterSpacing: 1,
              fontWeight: FontWeight.w800,
              color: CafeColors.caramel,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tampilan ini bukan QR pembayaran yang valid.',
            textAlign: TextAlign.center,
            style: TextStyle(color: CafeColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildBcaDemo() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _detailDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF0B4EA2),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Text(
                  'BCA',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Transfer bank · DEMO',
                style: TextStyle(
                  color: CafeColors.espresso,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'NOMOR REKENING DEMO',
            style: TextStyle(
              color: CafeColors.muted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '0000 0000 00',
            style: GoogleFonts.dmSans(
              fontSize: 23,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: CafeColors.espresso,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'KOPI KITA · DATA REKENING PALSU',
            style: TextStyle(
              color: CafeColors.caramel,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardDemo() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: CafeColors.espresso,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.credit_card, color: Colors.white70),
              const Spacer(),
              Text(
                'DEMO ONLY',
                style: GoogleFonts.dmSans(
                  color: const Color(0xFFEAC39D),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text(
            '••••  ••••  ••••  0000',
            style: GoogleFonts.dmSans(
              color: Colors.white,
              fontSize: 18,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'KARTU SIMULASI · TIDAK ADA DATA KARTU DIMINTA',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashDemo() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _detailDecoration(),
      child: const Row(
        children: [
          Icon(Icons.payments_outlined, color: CafeColors.coffee, size: 32),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Tunai di kasir\nMode demo akan menandai pembayaran berhasil tanpa transaksi uang nyata.',
              style: TextStyle(
                color: CafeColors.espresso,
                height: 1.45,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessDetails() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F0E7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD4E3D0)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.check_circle_outline,
            color: Color(0xFF3D6A4D),
            size: 56,
          ),
          const SizedBox(height: 12),
          Text(
            'Pembayaran demo berhasil',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          const Text(
            'Status berhasil disimpan untuk demonstrasi. Tidak ada uang yang berpindah.',
            textAlign: TextAlign.center,
            style: TextStyle(color: CafeColors.muted, height: 1.4),
          ),
          if (_paymentReference != null) ...[
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Text(
                    'REFERENSI DEMO',
                    style: TextStyle(
                      color: CafeColors.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _paymentReference!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: CafeColors.espresso,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  BoxDecoration _detailDecoration() {
    return BoxDecoration(
      color: CafeColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: CafeColors.line),
    );
  }
}

class _DemoPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cells = 25;
    final cellSize = size.width / cells;
    final paint = Paint()..color = CafeColors.espresso;

    for (var row = 0; row < cells; row++) {
      for (var column = 0; column < cells; column++) {
        final value = (row * 13 + column * 7 + row * column) % 11;
        if (value < 5) {
          canvas.drawRect(
            Rect.fromLTWH(
              column * cellSize,
              row * cellSize,
              cellSize * 0.86,
              cellSize * 0.86,
            ),
            paint,
          );
        }
      }
    }

    final accentPaint = Paint()..color = CafeColors.caramel;
    for (final offset in [
      Offset.zero,
      Offset(size.width - 7 * cellSize, 0),
      Offset(0, size.height - 7 * cellSize),
    ]) {
      canvas.drawRect(
        Rect.fromLTWH(offset.dx, offset.dy, 7 * cellSize, 7 * cellSize),
        accentPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          offset.dx + cellSize,
          offset.dy + cellSize,
          5 * cellSize,
          5 * cellSize,
        ),
        Paint()..color = Colors.white,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          offset.dx + 2 * cellSize,
          offset.dy + 2 * cellSize,
          3 * cellSize,
          3 * cellSize,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DemoPatternPainter oldDelegate) => false;
}
