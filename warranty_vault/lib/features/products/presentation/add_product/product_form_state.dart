import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/wv_date.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/enums.dart';
import '../../../../shared/models/product.dart';
import '../../../vault/presentation/vault_controller.dart';

/// Free-plan gate (docs/10): 15 products. Messages appear before the user
/// hits the wall, never after losing input.
class FreeTierLimits {
  const FreeTierLimits({required this.productCount});

  final int productCount;

  bool get canAddProduct => productCount < AllowedFileTypes.freeProductLimit;

  int get remainingSlots => AllowedFileTypes.freeProductLimit - productCount;

  String get limitBanner =>
      'Free plan · $productCount of ${AllowedFileTypes.freeProductLimit} products';
}

/// Form state for the add/edit wizard. Keeps controllers out of widgets'
/// business paths and centralizes validation (docs/12).
class ProductFormState {
  ProductFormState({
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
    this.datesConfirmed = true,
  });

  final String name;
  final ProductCategory? category;
  final String? brand;
  final String? modelNumber;
  final String? serialNumber;
  final DateTime? purchaseDate;
  final double? purchasePrice;
  final String? currency;
  final String? sellerName;
  final DateTime? warrantyStartDate;
  final DateTime? warrantyEndDate;
  final WarrantyType? warrantyType;
  final String? warrantyProvider;
  final String? notes;
  final bool datesConfirmed;

  /// Step-level validation used by the wizard's Next button.
  String? validateDetails() {
    if (name.trim().isEmpty) return 'Product name is required';
    return null;
  }

  String? validateWarranty() {
    if (warrantyStartDate != null &&
        warrantyEndDate != null &&
        warrantyEndDate!.isBefore(warrantyStartDate!)) {
      return 'Warranty end date cannot be before the start date.';
    }
    final endError = Validators.futureDate(warrantyEndDate);
    if (endError != null) return endError;
    return null;
  }

  Product build({
    required String id,
    required String userId,
    required DateTime createdAt,
  }) => Product(
    id: id,
    userId: userId,
    name: name.trim(),
    category: category?.value,
    brand: _s(brand),
    modelNumber: _s(modelNumber),
    serialNumber: _s(serialNumber),
    purchaseDate: purchaseDate,
    purchasePrice: purchasePrice,
    currency: currency,
    sellerName: _s(sellerName),
    warrantyStartDate: warrantyStartDate,
    warrantyEndDate: warrantyEndDate,
    warrantyType: warrantyType?.value,
    warrantyProvider: _s(warrantyProvider),
    notes: notes?.trim().isEmpty ?? true ? null : notes!.trim(),
    datesConfirmed: datesConfirmed,
    createdAt: createdAt,
    updatedAt: DateTime.now().toUtc(),
  );

  static ProductFormState fromProduct(Product p) => ProductFormState(
    name: p.name,
    category: p.category == null ? null : ProductCategory.tryParse(p.category),
    brand: p.brand,
    modelNumber: p.modelNumber,
    serialNumber: p.serialNumber,
    purchaseDate: p.purchaseDate,
    purchasePrice: p.purchasePrice,
    currency: p.currency,
    sellerName: p.sellerName,
    warrantyStartDate: p.warrantyStartDate,
    warrantyEndDate: p.warrantyEndDate,
    warrantyType: p.warrantyTypeEnum,
    warrantyProvider: p.warrantyProvider,
    notes: p.notes,
    datesConfirmed: p.datesConfirmed,
  );

  String? _s(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return v.trim();
  }
}
