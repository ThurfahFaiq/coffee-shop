import 'package:flutter/material.dart';

class PaymentMethodOption {
  const PaymentMethodOption({
    required this.code,
    required this.name,
    required this.description,
    required this.icon,
  });

  final String code;
  final String name;
  final String description;
  final IconData icon;

  static const options = <PaymentMethodOption>[
    PaymentMethodOption(
      code: 'qris_demo',
      name: 'QRIS',
      description: 'Pindai kode demo',
      icon: Icons.qr_code_2,
    ),
    PaymentMethodOption(
      code: 'bca_demo',
      name: 'Transfer BCA',
      description: 'Rekening simulasi',
      icon: Icons.account_balance,
    ),
    PaymentMethodOption(
      code: 'card_demo',
      name: 'Kartu kredit / debit',
      description: 'Tanpa memasukkan data kartu',
      icon: Icons.credit_card,
    ),
    PaymentMethodOption(
      code: 'cash_demo',
      name: 'Tunai di kasir',
      description: 'Konfirmasi pembayaran simulasi',
      icon: Icons.payments_outlined,
    ),
  ];

  static PaymentMethodOption? fromCode(String? code) {
    for (final option in options) {
      if (option.code == code) return option;
    }
    return null;
  }
}
