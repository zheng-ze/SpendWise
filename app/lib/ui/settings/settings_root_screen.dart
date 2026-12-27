import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/scan_strip_enabled_provider.dart';
import 'package:spendwise/ui/common/feedback/inline_spinner.dart';
import 'package:spendwise/ui/common/lists/section_label.dart';
import 'package:spendwise/ui/common/navigation/page_header.dart';
import 'package:spendwise/ui/settings/settings_root_view_model.dart';
import 'package:spendwise/ui/theme/edge_border.dart';

const _settingsScanStripTitle = 'Show scan/upload on new entry';
const _settingsCurrencyTitle = 'Currency';
const _settingsCurrencySubtitle = 'Amounts display in Singapore dollars';
const _settingsCurrencyCode = 'SGD';

class SettingsScreen extends ConsumerWidget {
  const new({super.key});

  static const _screenTitle = 'Settings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.watch(settingsRootViewModelProvider.notifier);
    final scanStripEnabled = ref.watch(scanStripEnabledProvider);
    final importStatus = ref.watch(
      settingsRootViewModelProvider.select((state) => state.importStatus),
    );
    final importRow = _ImportRow(
      status: importStatus,
      onTap: viewModel.requestImport,
    );

    final list = ListView(
      children: [
        const SectionLabel('Manage', padding: _headerPadding),
        _SettingsLink(
          icon: Icons.sell_outlined,
          label: 'Categories',
          onTap: viewModel.requestCategories,
        ),
        const Divider(height: edgeThickness),
        const SectionLabel('Receipt Scanning', padding: _headerPadding),
        SwitchListTile(
          secondary: const Icon(Icons.document_scanner_outlined),
          title: const Text(_settingsScanStripTitle),
          value: scanStripEnabled.value ?? true,
          onChanged: (value) => viewModel.setScanStripEnabled(value: value),
        ),
        const Divider(height: edgeThickness),
        const SectionLabel('Currency', padding: _headerPadding),
        const ListTile(
          leading: Icon(Icons.attach_money),
          title: Text(_settingsCurrencyTitle),
          subtitle: Text(_settingsCurrencySubtitle),
          trailing: Text(_settingsCurrencyCode),
        ),
        const Divider(height: edgeThickness),
        const SectionLabel('Data', padding: _headerPadding),
        importRow,
        _SettingsLink(
          icon: Icons.delete_outline,
          label: 'Recycle Bin',
          onTap: viewModel.requestRecycleBin,
        ),
      ],
    );
    final page = Column(
      children: [
        const PageHeader(title: _screenTitle),
        Expanded(child: list),
      ],
    );
    return Scaffold(body: SafeArea(child: page));
  }
}

const _headerPadding = EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4);

class _SettingsLink extends StatelessWidget {
  const new({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _ImportRow extends StatelessWidget {
  const new({required this.status, required this.onTap});

  static const IconData _icon = Icons.upload_outlined;
  static const _title = 'Import from Money Manager';
  static const _subtitle = 'Replaces all ledger data';

  final ImportStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isIdle = status == ImportStatus.idle;
    final isRunning = status == ImportStatus.running;
    return ListTile(
      leading: const Icon(_icon),
      title: const Text(_title),
      subtitle: const Text(_subtitle),
      trailing: isRunning ? const InlineSpinner() : null,
      enabled: isIdle,
      onTap: isIdle ? onTap : null,
    );
  }
}
