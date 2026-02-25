import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/ast/ast.dart';
// ignore: implementation_imports, no public API for IgnoreInfo.
import 'package:analyzer/src/ignore_comments/ignore_info.dart';

/// Checks whether a diagnostic code is suppressed via `// ignore:` or
/// `// ignore_for_file:` comments.
class IgnoreChecker {
  final RuleContext _context;
  IgnoreInfo? _ignoreInfo;

  /// Creates an [IgnoreChecker] for the given [RuleContext].
  IgnoreChecker(this._context);

  /// Returns `true` if [codeName] is ignored at [node]'s location.
  bool isIgnored(AstNode node, String codeName) {
    final info = _getIgnoreInfo();
    if (info == null || !info.hasIgnores) return false;

    if (_isIgnoredForFile(info, codeName)) return true;
    return _isIgnoredOnLine(info, node, codeName);
  }

  bool _isIgnoredForFile(IgnoreInfo info, String codeName) {
    for (final element in info.ignoredForFile) {
      if (_matchesCode(element, codeName)) return true;
    }
    return false;
  }

  bool _isIgnoredOnLine(
    IgnoreInfo info,
    AstNode node,
    String codeName,
  ) {
    final unit = _context.currentUnit;
    if (unit == null) return false;

    final line = unit.unit.lineInfo.getLocation(node.offset).lineNumber;
    final lineIgnores = info.ignoredOnLine[line];
    if (lineIgnores == null) return false;

    for (final element in lineIgnores) {
      if (_matchesCode(element, codeName)) return true;
    }
    return false;
  }

  IgnoreInfo? _getIgnoreInfo() {
    if (_ignoreInfo != null) return _ignoreInfo;
    final unit = _context.currentUnit;
    if (unit == null) return null;
    return _ignoreInfo = IgnoreInfo.forDart(unit.unit, unit.content);
  }

  static bool _matchesCode(
    IgnoredElement element,
    String codeName,
  ) => switch (element) {
    IgnoredDiagnosticName(:final name) => name == codeName,
    IgnoredDiagnosticType(:final type) => type == 'lint',
    IgnoredDiagnosticComment() => false,
  };
}
