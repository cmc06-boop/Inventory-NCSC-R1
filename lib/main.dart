import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import 'data/inventory_repository.dart';
import 'screens/login_page.dart';
import 'screens/shell.dart';
import 'state/inventory_controller.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const InventoryApp());
}

class InventoryApp extends StatefulWidget {
  const InventoryApp({super.key});

  @override
  State<InventoryApp> createState() => _InventoryAppState();
}

class _InventoryAppState extends State<InventoryApp> {
  late final InventoryController controller;

  @override
  void initState() {
    super.initState();
    controller = InventoryController(InventoryRepository());
    controller.init();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NCSC Region I Supply Inventory',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en')],
      // Temporary bridge for legacy Material widgets; remove after runtime migration is verified.
      // ignore: deprecated_member_use
      builder: (context, child) => MaterialUiCompatibilityBridge(
        child: child ?? const SizedBox.shrink(),
      ),
      home: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (!controller.ready) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          // Explicit debug-only design preview. Release builds always use
          // the normal first-run and authentication flow.
          if (kDebugMode &&
              const bool.fromEnvironment('PREVIEW_ADMIN_SETUP') &&
              controller.session == null &&
              controller.loadError == null) {
            return LoginPage(
              controller: controller,
              setup: true,
              previewOnly: true,
            );
          }
          if (controller.session == null && controller.loadError == null) {
            return LoginPage(controller: controller, setup: controller.needsAccount);
          }
          if (controller.state == null) {
            return Scaffold(
              body: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: PanelMessage(
                    title: 'Inventory file could not be opened',
                    message: controller.loadError.toString(),
                    path: controller.storagePath,
                    onReset: controller.resetSample,
                  ),
                ),
              ),
            );
          }
          return InventoryShell(controller: controller);
        },
      ),
    );
  }
}

class PanelMessage extends StatelessWidget {
  const PanelMessage({super.key, required this.title, required this.message, this.path, required this.onReset});

  final String title;
  final String message;
  final String? path;
  final Future<void> Function() onReset;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: ink)),
            const SizedBox(height: 8),
            Text(message),
            if (path != null) ...[
              const SizedBox(height: 8),
              Text(path!, style: const TextStyle(color: muted, fontSize: 12)),
            ],
            const SizedBox(height: 16),
            FilledButton(onPressed: onReset, child: const Text('Restore sample records')),
          ],
        ),
      ),
    );
  }
}
