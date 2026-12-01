import 'dart:io';

import 'package:grant_doctor/grant_doctor.dart';

const _usage = '''
Checks that a Flutter app is set up for the grant permission packages it
uses: Info.plist usage descriptions, AndroidManifest permissions and Xcode
capabilities.

Usage: dart run grant_doctor [options]

Options:
  -d, --directory <path>  Check the app in <path> (default: the current
                          directory). Also --directory=<path>.
  -h, --help              Show this help.

Exit codes: 0 set up, 1 something is missing (so it can run in CI),
2 the app could not be read, 64 a wrong argument.''';

void main(List<String> args) {
  var directory = Directory.current;
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '-h' || '--help':
        stdout.writeln(_usage);
        return;
      case '-d' || '--directory':
        if (i + 1 >= args.length || args[i + 1].isEmpty) {
          stderr.writeln('${args[i]} needs the path of the app.\n\n$_usage');
          exitCode = 64;
          return;
        }
        directory = Directory(args[++i]);
      case final arg when arg.startsWith('--directory='):
        final path = arg.substring('--directory='.length);
        if (path.isEmpty) {
          stderr.writeln('--directory needs the path of the app.\n\n$_usage');
          exitCode = 64;
          return;
        }
        directory = Directory(path);
      default:
        stderr.writeln('Unknown argument: ${args[i]}\n\n$_usage');
        exitCode = 64;
        return;
    }
  }
  exitCode = runDoctor(directory, out: stdout);
}
