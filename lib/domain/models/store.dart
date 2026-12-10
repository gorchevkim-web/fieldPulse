/// A shop the rep can visit.
class Store {
  const Store({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.address,
    required this.lat,
    required this.lng,
  });

  final String id;
  final String name;
  final String nameAr;
  final String address;
  final double lat;
  final double lng;

  /// Shows the Arabic name when the app is in Arabic (falls back to English).
  String displayName(String languageCode) =>
      languageCode == 'ar' && nameAr.isNotEmpty ? nameAr : name;

  factory Store.fromJson(Map<String, dynamic> json) => Store(
    id: json['id'] as String,
    name: json['name'] as String,
    nameAr: (json['nameAr'] ?? json['name_ar'] ?? '') as String,
    address: (json['address'] ?? '') as String,
    lat: (json['lat'] as num).toDouble(),
    lng: (json['lng'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'nameAr': nameAr,
    'address': address,
    'lat': lat,
    'lng': lng,
  };
}
