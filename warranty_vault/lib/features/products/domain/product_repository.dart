import '../../../shared/models/product.dart';

/// Repository contract (docs/05 domain layer).
abstract class ProductRepositoryContract {
  Stream<List<Product>> watchProducts(String userId);
  Future<Product?> getById(String id);
  Future<void> save(Product product);
  Future<void> setArchived(String id, bool archived);
  Future<void> delete(String product);
  Future<int> countNonArchived(String userId);
}
