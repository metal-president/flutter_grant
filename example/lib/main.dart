import 'package:flutter/widgets.dart';

// The permission packages are imported once their APIs exist.

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: Text('grant example')),
    );
  }
}
