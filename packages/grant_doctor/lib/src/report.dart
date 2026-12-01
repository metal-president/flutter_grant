import 'check.dart';

/// Writes [report] for a terminal, and returns the exit code: 1 if
/// something the app needs is missing, else 0.
int writeReport(DoctorReport report, StringSink out) {
  if (report.packages.isEmpty) {
    out.writeln(
      'No grant permission packages found in the dependencies. '
      'Add them (such as `flutter pub add grant_camera`) and run '
      '`flutter pub get` first.',
    );
    return 0;
  }
  out.writeln('Checked ${report.packages.join(', ')}.');
  for (final section in report.sections) {
    if (section.findings.isEmpty) continue;
    out
      ..writeln()
      ..writeln(section.title);
    for (final f in section.findings) {
      final mark = switch (f.severity) {
        Severity.ok => '✓',
        Severity.error => '✗',
        Severity.info => 'i',
      };
      out.writeln('  $mark ${f.subject}: ${f.message}');
      for (final line in f.lines) {
        out.writeln('      $line');
      }
    }
  }
  out.writeln();
  final errors = report.errorCount;
  out.writeln(switch (errors) {
    0 => 'No problems found.',
    1 => '1 problem found.',
    _ => '$errors problems found.',
  });
  return errors == 0 ? 0 : 1;
}
