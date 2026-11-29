class Product {
  final int id;
  final int categoryId;
  final String name;
  final String? description;
  final int price;
  final String? imagePath;
  final bool isAvailable;
  final String categoryName;

  Product({
    required this.id,
    required this.categoryId,
    required this.name,
    this.description,
    required this.price,
    this.imagePath,
    required this.isAvailable,
    required this.categoryName,
  });

  // Fungsi untuk mengubah JSON dari API menjadi objek Product
  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: _toInt(json['id']),
      categoryId: _toInt(json['category_id']),
      name: json['name'],
      description: json['description']?.toString(),
      price: _toInt(json['price']),
      imagePath: json['image_path']?.toString(),
      isAvailable: _toBool(json['is_available']),
      categoryName: json['category_name']?.toString() ?? 'Umum',
    );
  }
}

int _toInt(dynamic value) {
  if (value is num) return value.round();
  return num.tryParse(value?.toString() ?? '')?.round() ?? 0;
}

bool _toBool(dynamic value) {
  return value == true ||
      value == 1 ||
      value?.toString() == '1' ||
      value?.toString().toLowerCase() == 'true';
}
