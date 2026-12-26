class CachedReportTable {
  CachedReportTable._();

  static const String tableName = 'cached_reports';

  static const String columnId = 'id';
  static const String columnTitle = 'title';
  static const String columnStatus = 'status';
  static const String columnPayload = 'payload';
  static const String columnUpdatedAt = 'updatedAt';

  static const String createTableQuery = '''
    CREATE TABLE IF NOT EXISTS $tableName (
      $columnId TEXT PRIMARY KEY,
      $columnTitle TEXT NOT NULL,
      $columnStatus TEXT NOT NULL,
      $columnPayload TEXT NOT NULL,
      $columnUpdatedAt INTEGER
    )
  ''';
}
