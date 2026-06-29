class TableModel {
  final String id;
  final String tableNumber;
  final String tableName;
  final String section;
  final String status;

  const TableModel({
    required this.id,
    required this.tableNumber,
    required this.tableName,
    required this.section,
    required this.status,
  });

  factory TableModel.fromJson(Map<String, dynamic> json) {
    return TableModel(
      id: (json['id'] ?? '').toString(),
      tableNumber: (json['table_number'] ?? '').toString(),
      tableName: (json['table_name'] ?? '').toString(),
      section: (json['section'] ?? '').toString(),
      status: _normalizeStatus(
        (json['status'] ?? 'available').toString(),
      ),
    );
  }

  static String _normalizeStatus(String value) {
    final s = value.trim().toLowerCase();

    switch (s) {
      case 'occupied':
        return 'occupied';
      case 'reserved':
        return 'reserved';
      case 'cleaning':
        return 'cleaning';
      case 'available':
      default:
        return 'available';
    }
  }
}