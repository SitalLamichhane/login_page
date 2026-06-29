import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:login_page/core/api/api_call.dart';
import 'package:login_page/core/table/table_model.dart';

class TableState {
  final bool isLoading;
  final String? error;
  final List<TableModel> tables;

  final int available;
  final int occupied;
  final int reserved;
  final int cleaning;

  const TableState({
    required this.isLoading,
    required this.tables,
    this.error,
    required this.available,
    required this.occupied,
    required this.reserved,
    required this.cleaning,
  });

  factory TableState.initial() {
    return const TableState(
      isLoading: false,
      tables: [],
      error: null,
      available: 0,
      occupied: 0,
      reserved: 0,
      cleaning: 0,
    );
  }

  TableState copyWith({
    bool? isLoading,
    String? error,
    List<TableModel>? tables,
    int? available,
    int? occupied,
    int? reserved,
    int? cleaning,
    bool clearError = false,
  }) {
    return TableState(
      isLoading: isLoading ?? this.isLoading,
      tables: tables ?? this.tables,
      error: clearError ? null : (error ?? this.error),
      available: available ?? this.available,
      occupied: occupied ?? this.occupied,
      reserved: reserved ?? this.reserved,
      cleaning: cleaning ?? this.cleaning,
    );
  }
}

final tableProvider =
    StateNotifierProvider<TableNotifier, TableState>((ref) {
  return TableNotifier();
});

class TableNotifier extends StateNotifier<TableState> {
  TableNotifier() : super(TableState.initial());

  static const String _tableEndpoint = '/hotel/data/tables';

  // ================= LOAD TABLES =================
  Future<void> loadTables() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    try {
      final res = await ApiCall.getJson(_tableEndpoint, requireAuth: true);

      final rawList = _extractTableList(res);

      final tables = rawList
          .whereType<Map>()
          .map((e) => TableModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final stats = _calculateStatisticsFromTables(tables);

      state = state.copyWith(
        isLoading: false,
        tables: tables,
        available: stats['available']!,
        occupied: stats['occupied']!,
        reserved: stats['reserved']!,
        cleaning: stats['cleaning']!,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  List<dynamic> _extractTableList(Map<String, dynamic> json) {
    if (json['tables'] is List) return json['tables'];
    if (json['data'] is List) return json['data'];

    if (json['data'] is Map<String, dynamic>) {
      final data = json['data'];
      if (data['tables'] is List) return data['tables'];
    }

    return [];
  }

  // ================= SOCKET UPDATE =================
  void updateTableFromSocket(Map<String, dynamic> data) {
    final tableId = (data['table_id'] ?? data['id'] ?? '').toString().trim();
    if (tableId.isEmpty) return;

    final newStatus = _normalizeStatus(
      (data['status'] ?? '').toString(),
    );

    final newTableNumber =
        (data['table_number'] ?? '').toString().trim();

    final newTableName =
        (data['table_name'] ?? '').toString().trim();

    final newSection =
        (data['section'] ?? '').toString().trim();

    final updatedTables = state.tables.map((table) {
      if (table.id != tableId) return table;

      return TableModel(
        id: table.id,
        tableNumber:
            newTableNumber.isNotEmpty ? newTableNumber : table.tableNumber,
        tableName:
            newTableName.isNotEmpty ? newTableName : table.tableName,
        section: newSection.isNotEmpty ? newSection : table.section,
        status: newStatus,
      );
    }).toList();

    final stats = _calculateStatisticsFromTables(updatedTables);

    state = state.copyWith(
      tables: updatedTables,
      available: stats['available']!,
      occupied: stats['occupied']!,
      reserved: stats['reserved']!,
      cleaning: stats['cleaning']!,
      clearError: true,
    );
  }

  // ================= QUICK UPDATE =================
  void markTableOccupied(String tableId) {
    updateTableFromSocket({
      'table_id': tableId,
      'status': 'occupied',
    });
  }
  void markTableAvailable(String tableId) {
  updateTableFromSocket({
    'table_id': tableId,
    'status': 'available',
  });
}

  // ================= HELPERS =================
  String _normalizeStatus(String value) {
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

  Map<String, int> _calculateStatisticsFromTables(List<TableModel> tables) {
    int available = 0;
    int occupied = 0;
    int reserved = 0;
    int cleaning = 0;

    for (final table in tables) {
      switch (table.status) {
        case 'occupied':
          occupied++;
          break;
        case 'reserved':
          reserved++;
          break;
        case 'cleaning':
          cleaning++;
          break;
        case 'available':
        default:
          available++;
          break;
      }
    }

    return {
      'available': available,
      'occupied': occupied,
      'reserved': reserved,
      'cleaning': cleaning,
    };
  }

  void clear() {
    state = TableState.initial();
  }
}