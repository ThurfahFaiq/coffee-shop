import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../models/product.dart';
import '../services/api_service.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({this.product, super.key});

  final Product? product;

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _descController = TextEditingController();
  final _picker = ImagePicker();

  String _selectedCategoryId = '1';
  XFile? _imageFile;
  bool _isLoading = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    if (product != null) {
      _nameController.text = product.name;
      _priceController.text = product.price.toString();
      _descController.text = product.description ?? '';
      _selectedCategoryId = product.categoryId.toString();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (pickedFile != null && mounted) {
      setState(() => _imageFile = pickedFile);
    }
  }

  Future<void> _submitProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final fields = <String, String>{
        'category_id': _selectedCategoryId,
        'name': _nameController.text.trim(),
        'price': _priceController.text.trim(),
        'description': _descController.text.trim(),
        'is_available': (widget.product?.isAvailable ?? true).toString(),
      };
      final product = widget.product;
      final response = product == null
          ? await ApiService.postMultipart(
              '/products',
              fields,
              _imageFile,
              'image',
            )
          : await ApiService.putMultipart(
              '/products/${product.id}',
              fields,
              _imageFile,
              'image',
            );

      if (!mounted) return;
      if (response.statusCode == (product == null ? 201 : 200)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              product == null
                  ? 'Produk berhasil ditambahkan'
                  : 'Produk berhasil diperbarui',
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _responseMessage(
                response.body,
                'Produk gagal disimpan (HTTP ${response.statusCode})',
              ),
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tidak dapat menyimpan produk: $error'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
    final product = widget.product;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F3EE),
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Produk' : 'Tambah Produk',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: const Color(0xFF3E2723),
          ),
        ),
        backgroundColor: const Color(0xFFF7F3EE),
        foregroundColor: const Color(0xFF6F4E37),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 190,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.brown.shade100),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: _buildImagePreview(product),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Foto produk opsional. Jika tidak memilih foto baru, foto lama tetap digunakan saat edit.',
              style: TextStyle(color: Colors.brown, fontSize: 12),
            ),
            const SizedBox(height: 22),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: _inputDecoration('Nama produk'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama produk wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: _inputDecoration('Harga (Rp)'),
              validator: (value) {
                final price = int.tryParse(value?.trim() ?? '');
                if (price == null || price <= 0) {
                  return 'Masukkan harga berupa angka lebih dari 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategoryId,
              decoration: _inputDecoration('Kategori'),
              items: const [
                DropdownMenuItem(value: '1', child: Text('Coffee')),
                DropdownMenuItem(value: '2', child: Text('Non-Coffee')),
                DropdownMenuItem(value: '3', child: Text('Snack')),
              ],
              validator: (value) =>
                  value == null ? 'Pilih kategori produk' : null,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCategoryId = value);
                }
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              decoration: _inputDecoration('Deskripsi (opsional)'),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _isLoading ? null : _submitProduct,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF6F4E37),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(_isEditing ? 'SIMPAN PERUBAHAN' : 'SIMPAN PRODUK'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview(Product? product) {
    if (_imageFile != null) {
      return kIsWeb
          ? Image.network(_imageFile!.path, fit: BoxFit.cover)
          : Image.file(File(_imageFile!.path), fit: BoxFit.cover);
    }

    final imagePath = product?.imagePath;
    if (imagePath != null && imagePath.isNotEmpty) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            imagePath,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _imagePlaceholder(),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.edit, color: Colors.white, size: 18),
            ),
          ),
        ],
      );
    }

    return _imagePlaceholder();
  }

  Widget _imagePlaceholder() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_outlined, size: 48, color: Colors.grey),
        SizedBox(height: 8),
        Text('Pilih foto produk', style: TextStyle(color: Colors.grey)),
      ],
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
      errorMaxLines: 2,
    );
  }
}
