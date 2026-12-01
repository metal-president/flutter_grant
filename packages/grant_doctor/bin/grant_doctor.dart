import 'dart:io';

import 'package:grant_doctor/grant_doctor.dart';

const _usage = '''
Checks that a Flutter app is set up for the grant permission packages it
uses: Info.plist usage descriptions, AndroidManifest permissions and Xcode
capabilities.

Usage: dart run grant_doctor [--directory <app directory>]

Exits with 1 when something is missing, so it can run in CI.''';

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
