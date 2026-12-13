import 'package:fieldsync/core/theme/app_theme.dart';
import 'package:fieldsync/features/inspections/presentation/inspections_screen.dart';
import 'package:material_ui/material_ui.dart';

class FieldsyncApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'fieldsync',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const InspectionsScreen(),
    );
  }
}
