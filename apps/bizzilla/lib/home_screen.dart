import 'package:material_ui/material_ui.dart';

import 'app.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(appName),
      actions: [
        IconButton(
          icon: const Icon(Icons.info_outline),
          tooltip: 'About $appName',
          onPressed: () => _showAbout(context),
        ),
      ],
    ),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Turn your photos into cross stitch patterns.\n\n'
          'This early version has no features yet.',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );

  void _showAbout(BuildContext context) => showAboutDialog(
    context: context,
    applicationName: appName,
    applicationLegalese:
        '© 2026 Leitex and contributors\n'
        'Free software under the GNU GPL, version 3 or later. '
        'It comes with no warranty.',
    children: const [
      SizedBox(height: 16),
      Text(
        'A modern remake of Cstitch by Tom Klein, with contributions by '
        'Simon Norberg and Michele Marino. $appName is a separate project '
        'and is not endorsed by them.',
      ),
    ],
  );
}
