import 'package:flutter/material.dart';

/// Shared enums for WarrantyVault. Values double as wire/DB strings, so they
/// must stay stable (docs/06).

enum DocumentType {
  invoice('invoice', 'Invoice / bill'),
  receipt('receipt', 'Receipt'),
  warrantyCard('warranty_card', 'Warranty card'),
  purchaseConfirmation('purchase_confirmation', 'Purchase confirmation'),
  serviceReport('service_report', 'Service report'),
  other('other', 'Other');

  const DocumentType(this.value, this.label);
  final String value;
  final String label;

  static DocumentType tryParse(String? value) => DocumentType.values.firstWhere(
    (e) => e.value == value,
    orElse: () => DocumentType.other,
  );

  IconData get icon => switch (this) {
    DocumentType.invoice || DocumentType.receipt => Icons.receipt_long_outlined,
    DocumentType.warrantyCard => Icons.card_membership_outlined,
    DocumentType.purchaseConfirmation => Icons.mark_email_read_outlined,
    DocumentType.serviceReport => Icons.build_outlined,
    DocumentType.other => Icons.description_outlined,
  };
}

enum WarrantyType {
  manufacturer('manufacturer', 'Manufacturer'),
  seller('seller', 'Seller / store'),
  extended('extended', 'Extended plan'),
  other('other', 'Other');

  const WarrantyType(this.value, this.label);
  final String value;
  final String label;

  static WarrantyType? tryParse(String? value) {
    if (value == null || value.isEmpty) return null;
    return WarrantyType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => WarrantyType.other,
    );
  }
}

enum ServiceEventStatus {
  scheduled('scheduled', 'Scheduled'),
  inProgress('in_progress', 'In progress'),
  completed('completed', 'Completed'),
  claimed('claimed', 'Warranty claimed'),
  rejected('rejected', 'Claim rejected');

  const ServiceEventStatus(this.value, this.label);
  final String value;
  final String label;

  static ServiceEventStatus tryParse(String? value) =>
      ServiceEventStatus.values.firstWhere(
        (e) => e.value == value,
        orElse: () => ServiceEventStatus.completed,
      );

  IconData get icon => switch (this) {
    ServiceEventStatus.scheduled => Icons.event_outlined,
    ServiceEventStatus.inProgress => Icons.timelapse,
    ServiceEventStatus.completed => Icons.check_circle_outline,
    ServiceEventStatus.claimed => Icons.gavel_outlined,
    ServiceEventStatus.rejected => Icons.cancel_outlined,
  };
}

/// Product categories with icons (docs/03 vault + doc 02.B category field).
enum ProductCategory {
  electronics('electronics', 'Electronics', Icons.devices_other_outlined),
  mobile('mobile', 'Mobile & tablets', Icons.smartphone_outlined),
  appliances('appliances', 'Home appliances', Icons.kitchen_outlined),
  computers('computers', 'Computers', Icons.laptop_mac_outlined),
  furniture('furniture', 'Furniture', Icons.chair_outlined),
  vehicle('vehicle', 'Vehicles', Icons.directions_car_outlined),
  fashion('fashion', 'Fashion', Icons.checkroom_outlined),
  other('other', 'Other', Icons.category_outlined);

  const ProductCategory(this.value, this.label, this.icon);
  final String value;
  final String label;
  final IconData icon;

  static ProductCategory tryParse(String? value) => ProductCategory.values
      .firstWhere((e) => e.value == value, orElse: () => ProductCategory.other);
}

/// Supported MIME types for uploads (docs/02.C, docs/08).
class AllowedFileTypes {
  const AllowedFileTypes._();

  static const Set<String> mimes = {
    'application/pdf',
    'image/jpeg',
    'image/png',
    'image/heic',
    'image/heif',
    'image/webp',
  };

  /// Max upload size: 25 MB per file.
  static const int maxBytes = 25 * 1024 * 1024;

  /// Free plan document storage (docs/10): 1 GB.
  static const int freeStorageBytes = 1024 * 1024 * 1024;

  /// Free plan product count (docs/10): 15.
  static const int freeProductLimit = 15;
}
