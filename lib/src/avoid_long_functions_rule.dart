import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:avoid_long_functions/src/ignore_checker.dart';
import 'package:yaml/yaml.dart';

/// Lint rule that detects functions and methods exceeding a line count
/// threshold.
class AvoidLongFunctionsRule extends AnalysisRule {
  /// The default maximum number of non-blank, non-comment lines allowed in a
  /// function body.
  static const defaultMaxLines = 20;

  /// The diagnostic code reported by this rule.
  static const code = LintCode(
    'avoid_long_functions',
    "The function '{0}' is {1} lines long (maximum is {2}).",
    correctionMessage: 'Try refactoring into smaller functions.',
  );

  /// Creates a new instance of [AvoidLongFunctionsRule].
  AvoidLongFunctionsRule()
    : super(
        name: 'avoid_long_functions',
        description:
            'Avoid functions and methods that exceed a maximum line count.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final maxLines = _readMaxLines(context);
    final visitor = _Visitor(this, context, maxLines);
    registry
      ..addFunctionDeclaration(this, visitor)
      ..addMethodDeclaration(this, visitor)
      ..addConstructorDeclaration(this, visitor)
      ..addFunctionExpression(this, visitor);
  }

  int _readMaxLines(RuleContext context) {
    try {
      final root = context.package?.root;
      if (root == null) return defaultMaxLines;

      final file = root.getChildAssumingFile('analysis_options.yaml');
      if (!file.exists) return defaultMaxLines;

      final content = file.readAsStringSync();
      final yaml = loadYaml(content);
      if (yaml is! YamlMap) return defaultMaxLines;

      final plugins = yaml['plugins'];
      if (plugins is! YamlMap) return defaultMaxLines;

      final pluginConfig = plugins['avoid_long_functions'];
      if (pluginConfig is! YamlMap) return defaultMaxLines;

      final maxLines = pluginConfig['max_lines'];
      if (maxLines is int && maxLines > 0) return maxLines;
    } on Object {
      // Fall back to default on any error.
    }
    return defaultMaxLines;
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  final AvoidLongFunctionsRule rule;
  final RuleContext context;
  final int maxLines;
  final IgnoreChecker _ignoreChecker;

  _Visitor(this.rule, this.context, this.maxLines)
    : _ignoreChecker = IgnoreChecker(context);

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    if (_isIgnored(node)) return;
    _checkBody(node.functionExpression.body, node.name.lexeme, node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (_isIgnored(node)) return;
    _checkBody(node.body, node.name.lexeme, node);
  }

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    if (_isIgnored(node)) return;
    final name = node.name?.lexeme ?? node.typeName?.name ?? '<constructor>';
    final typeName = node.typeName;
    if (typeName != null) {
      _checkBody(node.body, name, typeName);
    } else {
      _checkBody(node.body, name, node);
    }
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (node.parent is FunctionDeclaration) return;
    if (_isIgnored(node)) return;
    _checkBody(node.body, '<anonymous>', node);
  }

  bool _isIgnored(AstNode node) =>
      _ignoreChecker.isIgnored(node, 'avoid_long_functions');

  void _checkBody(FunctionBody body, String name, AstNode reportNode) {
    if (body is! BlockFunctionBody) return;

    final count = _countLines(body.block);
    if (count > maxLines) {
      rule.reportAtNode(
        reportNode,
        arguments: [name, count, maxLines],
      );
    }
  }

  int _countLines(Block block) {
    final unit = context.currentUnit!;
    final content = unit.content;
    final lineInfo = unit.unit.lineInfo;

    final startLine = lineInfo.getLocation(block.leftBracket.offset).lineNumber;
    final endLine = lineInfo.getLocation(block.rightBracket.offset).lineNumber;

    var count = 0;
    for (var line = startLine + 1; line < endLine; line++) {
      final lineStart = lineInfo.getOffsetOfLine(line - 1);
      final lineEnd =
          (line < lineInfo.lineCount)
              ? lineInfo.getOffsetOfLine(line)
              : content.length;
      final lineText = content.substring(lineStart, lineEnd).trim();

      if (lineText.isEmpty) continue;
      if (_isCommentOnlyLine(lineText)) continue;
      count++;
    }
    return count;
  }

  static bool _isCommentOnlyLine(String trimmedLine) =>
      trimmedLine.startsWith('//') ||
      trimmedLine.startsWith('/*') ||
      trimmedLine.startsWith('*') ||
      trimmedLine.startsWith('*/');
}
