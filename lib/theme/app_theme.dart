import 'package:material_ui/material_ui.dart';

const Color navy = Color(0xFF003049);
const Color tide = Color(0xFF669BBC);
const Color cream = Color(0xFFFDF0D5);
const Color signal = Color(0xFFC1121F);
const Color deepRed = Color(0xFF780000);
const Color wash = Color(0xFFE7F1F6);

const Color pageBackground = Colors.white;
const Color ink = navy;
const Color muted = Color(0xFF5C7384);
const Color line = Color(0xFFE6D8C4);
const Color cardColor = Colors.white;

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: navy, primary: navy, secondary: tide, error: signal, surface: Colors.white);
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
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: line)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: navy,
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
      return deepRed;
    case 'Low stock':
    case 'Partially issued':
      return const Color(0xFFB54708);
    case 'In stock':
    case 'Completed':
    case 'Posted':
    case 'Active':
      return const Color(0xFF067647);
    case 'Pending':
      return tide;
    default:
      return const Color(0xFF475467);
  }
}
