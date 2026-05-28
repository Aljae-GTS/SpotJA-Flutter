class BusinessProduct {
  final String name;
  final int stock;
  BusinessProduct({required this.name, required this.stock});

  factory BusinessProduct.fromMap(Map<dynamic, dynamic> m) => BusinessProduct(
    name:  (m['name'] as String? ?? '').replaceFirst('#', ''),
    stock: (m['stock'] as int?) ?? 0,
  );
  Map<String, dynamic> toMap() => {'name': '#$name', 'stock': stock};
}

class Business {
  final String id, name, location, ownerId, expiresOn;
  final double locationLat, locationLng;
  final List<BusinessProduct> products;
  final bool subscribed, active;
  final String? logoUrl, description, subRef;
  final List<String> images;

  Business({
    required this.id, required this.name, required this.location,
    required this.locationLat, required this.locationLng,
    required this.ownerId, required this.products,
    required this.subscribed, required this.active, required this.expiresOn,
    this.logoUrl, this.description, required this.images, this.subRef,
  });

  factory Business.fromSnapshot(String id, Map<dynamic, dynamic> m) {
    final products = <BusinessProduct>[];
    final productsRaw = m['products'];
    if (productsRaw is List) {
      for (final p in productsRaw) { if (p is Map) products.add(BusinessProduct.fromMap(p)); }
    }
    final images = <String>[];
    final imgsRaw = m['images'];
    if (imgsRaw is Map) { for (final v in imgsRaw.values) { if (v is String) images.add(v); } }
    return Business(
      id: id,
      name:        m['name']        as String? ?? '',
      location:    m['location']    as String? ?? '',
      locationLat: (m['locationLat'] as num?)?.toDouble() ?? 0.0,
      locationLng: (m['locationLng'] as num?)?.toDouble() ?? 0.0,
      ownerId:     m['ownerId']     as String? ?? '',
      products:    products,
      subscribed:  m['subscribed']  as bool?   ?? false,
      active:      m['active']      as bool?   ?? false,
      expiresOn:   m['expiresOn']   as String? ?? '',
      logoUrl:     m['logoUrl']     as String?,
      description: m['description'] as String?,
      images:      images,
      subRef:      m['subRef']      as String?,
    );
  }
}
