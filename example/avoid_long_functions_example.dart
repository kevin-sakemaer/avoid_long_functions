// This file demonstrates the avoid_long_functions lint rule.
//
// To use the plugin, add this to your analysis_options.yaml:
//
//   plugins:
//     avoid_long_functions:
//       path: <path_to_this_package>
//       diagnostics:
//         avoid_long_functions: warning
//
// Functions exceeding 40 non-blank, non-comment lines will trigger a warning.

/// A short function that will not trigger the lint.
void shortFunction() {
  final x = 1 + 1;
  assert(x == 2, 'math works');
}
