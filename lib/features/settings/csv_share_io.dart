import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> shareCsv(String csv) async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/expenses.csv');
  await file.writeAsString(csv);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'text/csv')],
      fileNameOverrides: const ['expenses.csv'],
      subject: 'Expense Tracker export',
    ),
  );
}
