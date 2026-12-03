class CsvRow {
  const CsvRow({
    required this.date,
    required this.type,
    required this.category,
    required this.amountMinor,
    required this.note,
  });

  final String date;
  final String type;
  final String category;
  final int amountMinor;
  final String note;
}

String csvField(String value) => '"${value.replaceAll('"', '""')}"';

String buildCsv(List<CsvRow> rows) {
  final buffer = StringBuffer('date,type,category,amount,note\n');
  for (final row in rows) {
    final amount = (row.amountMinor / 100).toStringAsFixed(2);
    buffer.writeln(
      '${row.date},${row.type},${csvField(row.category)},$amount,${csvField(row.note)}',
    );
  }
  return buffer.toString();
}
