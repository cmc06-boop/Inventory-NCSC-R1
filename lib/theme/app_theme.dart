import 'package:material_ui/material_ui.dart';

const Color pageBackground = Color(0xFFF3F6FB);
const Color ink = Color(0xFF12263F);
const Color muted = Color(0xFF667085);
const Color line = Color(0xFFE4EAF3);
const Color cardColor = Colors.white;

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF1B4F8A));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: pageBackground,
    dividerColor: line,
    cardTheme: const CardThemeData(
      color: cardColor,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: line)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF1B4F8A),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    dataTableTheme: const DataTableThemeData(
      headingTextStyle: TextStyle(fontWeight: FontWeight.w700, color: ink, fontSize: 13),
      dataTextStyle: TextStyle(color: ink, fontSize: 13.5),
      headingRowHeight: 42,
      dataRowMinHeight: 46,
      dataRowMaxHeight: 56,
      columnSpacing: 24,
      horizontalMargin: 16,
      dividerThickness: 0.6,
    ),
  );
}

Color statusColor(String status) {
  switch (status) {
    case 'Out of stock':
    case 'Voided':
      return const Color(0xFFB42318);
    case 'Low stock':
    case 'Partially issued':
      return const Color(0xFFB54708);
    case 'In stock':
    case 'Completed':
    case 'Posted':
    case 'Active':
      return const Color(0xFF067647);
    case 'Pending':
      return const Color(0xFF175CD3);
    default:
      return const Color(0xFF475467);
  }
}
