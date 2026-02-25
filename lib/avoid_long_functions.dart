import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:avoid_long_functions/src/avoid_long_functions_rule.dart';

/// A plugin that reports functions and methods exceeding a line count threshold.
class AvoidLongFunctionsPlugin extends Plugin {
  @override
  String get name => 'avoid_long_functions';

  @override
  void register(PluginRegistry registry) {
    registry.registerLintRule(AvoidLongFunctionsRule());
  }
}
