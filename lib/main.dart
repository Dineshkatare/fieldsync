import 'package:fieldsync/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(
    ProviderScope(
      // Riverpod retries failed providers by default, which suits network
      // calls. Ours read a local database, so show the error straight away;
      // the screens offer "Try again".
      retry: (retryCount, error) => null,
      child: const FieldsyncApp(),
    ),
  );
}
