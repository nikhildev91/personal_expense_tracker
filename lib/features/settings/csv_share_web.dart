import 'dart:convert';

import 'package:share_plus/share_plus.dart';

Future<void> shareCsv(String csv) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(
          utf8.encode(csv),
          mimeType: 'text/csv',
          name: 'expenses.csv',
        ),
      ],
      fileNameOverrides: const ['expenses.csv'],
      subject: 'Expense Tracker export',
    ),
  );
}
