/// Checks that a Flutter app is set up for the grant permission packages it
/// uses. Run it from the app's directory:
///
/// ```sh
/// dart run grant_doctor
/// ```
library;

import 'dart:io';

import 'src/check.dart';
import 'src/project.dart';
import 'src/report.dart';

export 'src/check.dart'
    show DoctorReport, Finding, Section, Severity, checkProject;
export 'src/project.dart' show AppProject, DoctorException;
export 'src/report.dart' show writeReport;
export 'src/setup.dart';

/// Checks the app in [directory], writes the report to [out] and returns the
/// exit code: 0 when the app is set up, 1 when something is missing, 2 when
/// it could not be checked.
int runDoctor(Directory directory, {required StringSink out}) {
  try {
    return writeReport(checkProject(AppProject.open(directory)), out);
  } on DoctorException catch (e) {
    out.writeln(e.message);
    return 2;
  }
}
