import '../../core/utils/wv_date.dart';
import 'enums.dart';

/// Upload lifecycle, mirrored in the sync engine.
enum UploadState { localOnly, uploading, synced, failed }

/// Document metadata row (docs/06 documents table). File bytes live in
/// private storage; the entity only references paths — never URLs (docs/09).
class ProductDocument {
  const ProductDocument({
    required this.id,
    required this.userId,
    required this.documentType,
    required this.originalFileName,
    required this.storagePath,
    required this.mimeType,
    required this.createdAt,
    this.productId,
    this.fileSizeBytes,
    this.capturedAt,
    this.updatedAt,
    this.uploadState = UploadState.localOnly,
    this.localPath,
  });

  final String id;
  final String userId;

  /// Null → standalone document not (yet) linked to a product.
  final String? productId;
  final DocumentType documentType;
  final String originalFileName;

  /// Remote storage path: `{user_id}/{product_id}/{document_id}/{file}`.
  final String storagePath;
  final String mimeType;
  final int? fileSizeBytes;
  final DateTime? capturedAt;
  final DateTime createdAt;
  final DateTime? updatedAt;

  /// Local cache file path (device only; never synced).
  final String? localPath;
  final UploadState uploadState;

  bool get isImage => mimeType.startsWith('image/');
  bool get isPdf => mimeType == 'application/pdf';
  bool get needsUpload =>
      uploadState == UploadState.localOnly || uploadState == UploadState.failed;

  ProductDocument copyWith({
    String? productId,
    DocumentType? documentType,
    String? originalFileName,
    String? storagePath,
    String? mimeType,
    int? fileSizeBytes,
    DateTime? capturedAt,
    DateTime? updatedAt,
    UploadState? uploadState,
    String? localPath,
  }) {
    return ProductDocument(
      id: id,
      userId: userId,
      productId: productId ?? this.productId,
      documentType: documentType ?? this.documentType,
      originalFileName: originalFileName ?? this.originalFileName,
      storagePath: storagePath ?? this.storagePath,
      mimeType: mimeType ?? this.mimeType,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      capturedAt: capturedAt ?? this.capturedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      uploadState: uploadState ?? this.uploadState,
      localPath: localPath ?? this.localPath,
    );
  }

  Map<String, dynamic> toSupabaseJson() => {
    'id': id,
    'user_id': userId,
    'product_id': productId,
    'document_type': documentType.value,
    'original_file_name': originalFileName,
    'storage_path': storagePath,
    'mime_type': mimeType,
    'file_size_bytes': fileSizeBytes,
    'captured_at': capturedAt?.toUtc().toIso8601String(),
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': (updatedAt ?? createdAt).toUtc().toIso8601String(),
  };

  static ProductDocument fromSupabaseJson(Map<String, dynamic> json) =>
      ProductDocument(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        productId: json['product_id'] as String?,
        documentType: DocumentType.tryParse(json['document_type'] as String?),
        originalFileName: json['original_file_name'] as String,
        storagePath: json['storage_path'] as String,
        mimeType: json['mime_type'] as String,
        fileSizeBytes: (json['file_size_bytes'] as num?)?.toInt(),
        capturedAt: json['captured_at'] == null
            ? null
            : DateTime.parse(json['captured_at'] as String),
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: json['updated_at'] == null
            ? null
            : DateTime.parse(json['updated_at'] as String),
      );
}

/// A service / repair / claim event (docs/02.F).
class ServiceEvent {
  const ServiceEvent({
    required this.id,
    required this.userId,
    required this.productId,
    required this.createdAt,
    required this.updatedAt,
    this.serviceDate,
    this.serviceCenter,
    this.issueDescription,
    this.referenceNumber,
    this.status,
    this.cost,
    this.currency,
    this.notes,
    this.documentId,
  });

  final String id;
  final String userId;
  final String productId;
  final DateTime? serviceDate;
  final String? serviceCenter;
  final String? issueDescription;
  final String? referenceNumber;
  final String? status;
  final double? cost;
  final String? currency;
  final String? notes;

  /// Optional supporting document (docs/02.F).
  final String? documentId;
  final DateTime createdAt;
  final DateTime updatedAt;

  ServiceEventStatus get statusEnum => ServiceEventStatus.tryParse(status);

  ServiceEvent copyWith({
    DateTime? serviceDate,
    String? serviceCenter,
    String? issueDescription,
    String? referenceNumber,
    String? status,
    double? cost,
    String? currency,
    String? notes,
    String? documentId,
    DateTime? updatedAt,
  }) {
    return ServiceEvent(
      id: id,
      userId: userId,
      productId: productId,
      serviceDate: serviceDate ?? this.serviceDate,
      serviceCenter: serviceCenter ?? this.serviceCenter,
      issueDescription: issueDescription ?? this.issueDescription,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      status: status ?? this.status,
      cost: cost ?? this.cost,
      currency: currency ?? this.currency,
      notes: notes ?? this.notes,
      documentId: documentId ?? this.documentId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toSupabaseJson() => {
    'id': id,
    'user_id': userId,
    'product_id': productId,
    'service_date': WvDate.toIso(serviceDate),
    'service_center': serviceCenter,
    'issue_description': issueDescription,
    'reference_number': referenceNumber,
    'status': status,
    'cost': cost,
    'currency': currency,
    'notes': notes,
    'document_id': documentId,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  static ServiceEvent fromSupabaseJson(Map<String, dynamic> json) =>
      ServiceEvent(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        productId: json['product_id'] as String,
        serviceDate: WvDate.tryParseIso(json['service_date'] as String?),
        serviceCenter: json['service_center'] as String?,
        issueDescription: json['issue_description'] as String?,
        referenceNumber: json['reference_number'] as String?,
        status: json['status'] as String?,
        cost: (json['cost'] as num?)?.toDouble(),
        currency: json['currency'] as String?,
        notes: json['notes'] as String?,
        documentId: json['document_id'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );
}
