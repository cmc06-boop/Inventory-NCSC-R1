import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';

const pagePadding = EdgeInsets.fromLTRB(24, 20, 24, 28);

/// Shared navigation controls displayed alongside the page heading.
class PageHeaderActions extends InheritedWidget {
  const PageHeaderActions({super.key, required this.actions, required super.child});

  final List<Widget> actions;

  static List<Widget> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PageHeaderActions>()?.actions ?? const [];

  @override
  bool updateShouldNotify(PageHeaderActions oldWidget) => actions != oldWidget.actions;
}

/// Keeps the page heading and navigation controls aligned at the top,
/// with only the content below scrolling.
class PageLayout extends StatelessWidget {
  const PageLayout({super.key, required this.children}) : assert(children.length > 0);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final headerActions = PageHeaderActions.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: children.first),
              if (headerActions.isNotEmpty) ...[
                const SizedBox(width: 12),
                Row(mainAxisSize: MainAxisSize.min, children: headerActions),
              ],
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
            children: children.skip(1).toList(),
          ),
        ),
      ],
    );
  }
}

/// Shared, bounded management popup with a fixed heading and scrollable body.
class ManagementDialog extends StatefulWidget {
  const ManagementDialog({
    super.key,
    required this.controller,
    required this.width,
    required this.children,
    this.busy = false,
  }) : assert(children.length > 0);

  final InventoryController controller;
  final double width;
  final List<Widget> children;
  final bool busy;

  @override
  State<ManagementDialog> createState() => _ManagementDialogState();
}

class _ManagementDialogState extends State<ManagementDialog> {
  late final int _initialMessage = widget.controller.messageToken;

  @override
  Widget build(BuildContext context) {
    final maxHeight = (MediaQuery.sizeOf(context).height - 48).clamp(0.0, 740.0).toDouble();
    return PopScope(
      canPop: !widget.busy,
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: widget.width, maxHeight: maxHeight),
          child: SizedBox(
            width: widget.width,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: widget.children.first),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: widget.busy ? null : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: muted),
                      ),
                    ],
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...widget.children.skip(1),
                          ListenableBuilder(
                            listenable: widget.controller,
                            builder: (context, _) {
                              final controller = widget.controller;
                              final message = controller.message;
                              if (controller.messageToken == _initialMessage ||
                                  message == null || controller.session == null) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(message, style: TextStyle(
                                  color: controller.messageIsError ? signal : navy,
                                )),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PageHeading extends StatelessWidget {
  const PageHeading({super.key, required this.title, required this.subtitle, this.actions = const []});

  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: ink, height: 1.1)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: muted, fontSize: 14)),
              ],
            ),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Card(clipBehavior: Clip.antiAlias, child: Padding(padding: padding, child: child));
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(child: Text(text, style: const TextStyle(color: muted))),
    );
  }
}

Future<bool> confirmAction(BuildContext context, {required String title, required String message, String confirm = 'Continue'}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(confirm)),
      ],
    ),
  );
  return result ?? false;
}

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, this.controller, required this.onChanged, this.width});

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String> onChanged;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final field = SizedBox(
      height: 48,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        decoration: const InputDecoration(
          isDense: true,
          prefixIcon: Icon(Icons.search, size: 20),
          prefixIconConstraints: BoxConstraints(minWidth: 40, minHeight: 40),
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ).copyWith(hintText: hint),
      ),
    );
    if (width == null) return field;
    return SizedBox(width: width, child: field);
  }
}

class FilterMenu<T> extends StatelessWidget {
  const FilterMenu({super.key, required this.value, required this.items, required this.onChanged, this.width = 180});

  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 48,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: wash,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: line),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              isDense: true,
              borderRadius: BorderRadius.circular(10),
              icon: const Icon(Icons.keyboard_arrow_down, color: muted, size: 20),
              style: const TextStyle(color: ink, fontSize: 14, fontWeight: FontWeight.w600),
              items: items,
              onChanged: onChanged,
            ),
            ),
          ),
        ),
      ),
    );
  }
}

class DateFieldButton extends StatelessWidget {
  const DateFieldButton({super.key, required this.label, required this.value, required this.onChanged});

  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: wash,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: parseIsoDate(value ?? '') ?? DateTime.now(),
            firstDate: DateTime(2020),
            lastDate: DateTime.now(),
          );
          if (picked != null) onChanged(isoDate(picked));
        },
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.only(left: 12, right: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_today_outlined, size: 16, color: muted),
                const SizedBox(width: 8),
                Text(
                  value == null ? label : '$label ${formatDate(value!)}',
                  style: const TextStyle(color: ink, fontWeight: FontWeight.w600, fontSize: 14),
                ),
                if (value != null)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Clear date',
                    onPressed: () => onChanged(null),
                    icon: const Icon(Icons.close, size: 16),
                  )
                else
                  const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppFormDialog extends StatelessWidget {
  const AppFormDialog({super.key, required this.title, required this.subtitle, required this.child, this.width = 760});

  final String title;
  final String subtitle;
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final available = MediaQuery.sizeOf(context).height - 32;
    final maxHeight = available.clamp(320.0, 680.0);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width, maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: ink)),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: muted)),
              const SizedBox(height: 14),
              Flexible(child: SingleChildScrollView(child: child)),
            ],
          ),
        ),
      ),
    );
  }
}

const listPageSize = 10;

int pageCount(int length, [int size = listPageSize]) {
  if (length <= 0) return 1;
  return (length + size - 1) ~/ size;
}

List<T> slicePage<T>(List<T> rows, int page, [int size = listPageSize]) {
  if (rows.isEmpty) return <T>[];
  final start = page * size;
  if (start >= rows.length || start < 0) return <T>[];
  final end = start + size > rows.length ? rows.length : start + size;
  return rows.sublist(start, end);
}

class PageBar extends StatelessWidget {
  const PageBar({super.key, required this.page, required this.pages, required this.onPage});

  final int page;
  final int pages;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    if (pages <= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text('Page ${page + 1} of $pages', style: const TextStyle(color: muted)),
          IconButton(onPressed: page == 0 ? null : () => onPage(page - 1), icon: const Icon(Icons.chevron_left)),
          IconButton(onPressed: page >= pages - 1 ? null : () => onPage(page + 1), icon: const Icon(Icons.chevron_right)),
        ],
      ),
    );
  }
}

Widget dataTable(BuildContext context, {required List<DataColumn> columns, required List<DataRow> rows}) {
  return LayoutBuilder(
    builder: (context, constraints) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: DataTable(
            columns: columns,
            rows: rows,
            showCheckboxColumn: false,
            headingRowColor: const WidgetStatePropertyAll(wash),
            columnSpacing: 24,
            horizontalMargin: 16,
          ),
        ),
      );
    },
  );
}
