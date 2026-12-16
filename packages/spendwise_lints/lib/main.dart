import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

final plugin = SpendwiseLintsPlugin();

class SpendwiseLintsPlugin extends Plugin {
  @override
  String get name => 'spendwise_lints';

  @override
  void register(PluginRegistry registry) {}
}
