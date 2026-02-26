// test_reflective_loader requires method names starting with test_
// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:avoid_long_functions/src/avoid_long_functions_rule.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidLongFunctionsTest);
  });
}

@reflectiveTest
class AvoidLongFunctionsTest extends AnalysisRuleTest {
  static const _max = AvoidLongFunctionsRule.defaultMaxLines;

  @override
  void setUp() {
    rule = AvoidLongFunctionsRule();
    super.setUp();
  }

  Future<void> test_longFunction_triggers() async {
    final lines =
        List.generate(_max + 1, (i) => '  var x$i = $i;').join('\n');
    final source = 'void longFunction() {\n$lines\n}\n';
    final declLength = source.trimRight().length;
    await assertDiagnostics(source, [lint(0, declLength)]);
  }

  Future<void> test_longMethod_triggers() async {
    final lines =
        List.generate(_max + 1, (i) => '    var x$i = $i;').join('\n');
    final methodDecl = 'void longMethod() {\n$lines\n  }';
    final offset = 'class MyClass {\n  '.length;
    await assertDiagnostics(
      'class MyClass {\n  $methodDecl\n}\n',
      [lint(offset, methodDecl.length)],
    );
  }

  Future<void> test_longConstructor_triggers() async {
    final lines =
        List.generate(_max + 1, (i) => '    var x$i = $i;').join('\n');
    final source = 'class MyClass {\n  MyClass() {\n$lines\n  }\n}\n';
    // Reports on the typeName identifier 'MyClass' of the constructor.
    await assertDiagnostics(source, [lint(18, 7)]);
  }

  Future<void> test_longLambda_triggers() async {
    final lines =
        List.generate(_max + 1, (i) => '    var x$i = $i;').join('\n');
    final lambda = '() {\n$lines\n  }';
    final source = 'void f() {\n  final fn = $lambda;\n}\n';
    final outerLength = source.trimRight().length;
    final lambdaOffset = 'void f() {\n  final fn = '.length;
    await assertDiagnostics(
      source,
      [lint(0, outerLength), lint(lambdaOffset, lambda.length)],
    );
  }

  Future<void> test_longNestedClosure_triggers() async {
    final lines =
        List.generate(_max + 1, (i) => '      var x$i = $i;').join('\n');
    final closure = '(dynamic request) {\n$lines\n    }';
    final source =
        'void Function(dynamic) wrapper() =>\n    $closure;\n';
    final closureOffset = source.indexOf('(dynamic request)');
    await assertDiagnostics(
      source,
      [lint(closureOffset, closure.length)],
    );
  }

  Future<void> test_shortFunction_noDiagnostic() async {
    await assertNoDiagnostics('''
void shortFunction() {
  var x = 1;
  var y = 2;
}
''');
  }

  Future<void> test_expressionBody_noDiagnostic() async {
    await assertNoDiagnostics('''
int getValue() => 42;
''');
  }

  Future<void> test_exactlyAtThreshold_noDiagnostic() async {
    final lines = List.generate(_max, (i) => '  var x$i = $i;').join('\n');
    await assertNoDiagnostics('''
void atThreshold() {
$lines
}
''');
  }

  Future<void> test_blankLinesNotCounted() async {
    final codeLines =
        List.generate(_max - 5, (i) => '  var x$i = $i;').join('\n');
    final blanks = List.generate(10, (_) => '').join('\n');
    await assertNoDiagnostics('''
void withBlanks() {
$codeLines
$blanks
}
''');
  }

  Future<void> test_commentLinesNotCounted() async {
    final codeLines =
        List.generate(_max - 5, (i) => '  var x$i = $i;').join('\n');
    final comments = List.generate(10, (i) => '  // comment $i').join('\n');
    await assertNoDiagnostics('''
void withComments() {
$codeLines
$comments
}
''');
  }

  Future<void> test_shortConstructor_noDiagnostic() async {
    await assertNoDiagnostics('''
class MyClass {
  MyClass() {
    var x = 1;
  }
}
''');
  }

  Future<void> test_shortLambda_noDiagnostic() async {
    await assertNoDiagnostics('''
void f() {
  final fn = () {
    var x = 1;
  };
}
''');
  }

  Future<void> test_getter_noDiagnostic() async {
    await assertNoDiagnostics('''
class MyClass {
  int get value {
    return 42;
  }
}
''');
  }

  Future<void> test_setter_noDiagnostic() async {
    await assertNoDiagnostics('''
class MyClass {
  int _value = 0;

  set value(int v) {
    _value = v;
  }
}
''');
  }
}
