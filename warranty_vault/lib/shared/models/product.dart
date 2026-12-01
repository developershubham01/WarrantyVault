import '../../core/utils/wv_date.dart';
import 'enums.dart';

/// Product entity — the heart of the vault (docs/02.B fields).
class Product {
  const Product({
    required this.id,
    required this.userId,
    required this.name,
    this.category,
    this.brand,
    this.modelNumber,
    this.serialNumber,
    this.purchaseDate,
    this.purchasePrice,
    this.currency,
    this.sellerName,
    this.warrantyStartDate,
    this.warrantyEndDate,
    this.warrantyType,
    this.warrantyProvider,
    this.notes,
    this.imagePath,
    this.isArchived = false,
    this.datesConfirmed = true,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String name;
  final String? category;
  final String? brand;
  final String? modelNumber;
  final String? serialNumber;
  final DateTime? purchaseDate;
  final double? purchasePrice;
  final String? currency;
  final String? sellerName;

  /// Calendar dates (docs/01 §8: date-only values).
  final DateTime? warrantyStartDate;
  final DateTime? warrantyEndDate;

  final String? warrantyType;
  final String? warrantyProvider;
  final String? notes;

  /// Storage path of the product photo (bucket: product-images).
  final String? imagePath;

  final bool isArchived;

  /// False when warranty dates came from OCR and the user has not confirmed
  /// them yet → status shows needs_review (docs/01 §8).
  final bool datesConfirmed;

  final DateTime createdAt;
  final DateTime updatedAt;

  ProductCategory get categoryEnum => ProductCategory.tryParse(category);
  WarrantyType? get warrantyTypeEnum => WarrantyType.tryParse(warrantyType);

  ProductStatus get status => computeStatus(
    todayDate: null,
    warrantyStart: warrantyStartDate,
    warrantyEnd: warrantyEndDate,
    datesConfirmed: datesConfirmed,
  );

  bool get hasWarrantyDates =>
      warrantyStartDate != null || warrantyEndDate != null;

  /// The user's own words for "where the dates came from".
  String get statusHint {
    if (!datesConfirmed && hasWarrantyDates) {
      return 'Dates detected on a document — confirm to activate reminders';
    }
    return '';
  }

  Product copyWith({
    String? name,
    String? category,
    String? brand,
    String? modelNumber,
    String? serialNumber,
    DateTime? purchaseDate,
    bool clearPurchaseDate = false,
    double? purchasePrice,
    bool clearPurchasePrice = false,
    String? currency,
    String? sellerName,
    DateTime? warrantyStartDate,
    bool clearWarrantyStart = false,
    DateTime? warrantyEndDate,
    bool clearWarrantyEnd = false,
    String? warrantyType,
    String? warrantyProvider,
    String? notes,
    String? imagePath,
    bool? isArchived,
    bool? datesConfirmed,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id,
      userId: userId,
      name: name ?? this.name,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      modelNumber: modelNumber ?? this.modelNumber,
      serialNumber: serialNumber ?? this.serialNumber,
      purchaseDate: clearPurchaseDate
          ? null
          : (purchaseDate ?? this.purchaseDate),
      purchasePrice: clearPurchasePrice
          ? null
          : (purchasePrice ?? this.purchasePrice),
      currency: currency ?? this.currency,
      sellerName: sellerName ?? this.sellerName,
      warrantyStartDate: clearWarrantyStart
          ? null
          : (warrantyStartDate ?? this.warrantyStartDate),
      warrantyEndDate: clearWarrantyEnd
          ? null
          : (warrantyEndDate ?? this.warrantyEndDate),
      warrantyType: warrantyType ?? this.warrantyType,
      warrantyProvider: warrantyProvider ?? this.warrantyProvider,
      notes: notes ?? this.notes,
      imagePath: imagePath ?? this.imagePath,
      isArchived: isArchived ?? this.isArchived,
      datesConfirmed: datesConfirmed ?? this.datesConfirmed,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toSupabaseJson() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'category': category,
    'brand': brand,
    'model_number': modelNumber,
    'serial_number': serialNumber,
    'purchase_date': WvDate.toIso(purchaseDate),
    'purchase_price': purchasePrice,
    'currency': currency,
    'seller_name': sellerName,
    'warranty_start_date': WvDate.toIso(warrantyStartDate),
    'warranty_end_date': WvDate.toIso(warrantyEndDate),
    'warranty_type': warrantyType,
    'warranty_provider': warrantyProvider,
    'notes': notes,
    'image_path': imagePath,
    'is_archived': isArchived,
    'dates_confirmed': datesConfirmed,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  static Product fromSupabaseJson(Map<String, dynamic> json) => Product(
    id: json['id'] as String,
    userId: json['user_id'] as String,
    name: json['name'] as String,
    category: json['category'] as String?,
    brand: json['brand'] as String?,
    modelNumber: json['model_number'] as String?,
    serialNumber: json['serial_number'] as String?,
    purchaseDate: WvDate.tryParseIso(json['purchase_date'] as String?),
    purchasePrice: (json['purchase_price'] as num?)?.toDouble(),
    currency: json['currency'] as String?,
    sellerName: json['seller_name'] as String?,
    warrantyStartDate: WvDate.tryParseIso(
      json['warranty_start_date'] as String?,
    ),
    warrantyEndDate: WvDate.tryParseIso(json['warranty_end_date'] as String?),
    warrantyType: json['warranty_type'] as String?,
    warrantyProvider: json['warranty_provider'] as String?,
    notes: json['notes'] as String?,
    imagePath: json['image_path'] as String?,
    isArchived: (json['is_archived'] as bool?) ?? false,
    datesConfirmed: (json['dates_confirmed'] as bool?) ?? true,
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
  );
}
