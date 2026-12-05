/// Hasil query berhalaman dari server (`{items, page, limit, total, totalPages}`).
class Paginated<T> {
  const Paginated({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final List<T> items;
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  bool get hasPrevious => page > 1;

  bool get hasNext => page < totalPages;
}
