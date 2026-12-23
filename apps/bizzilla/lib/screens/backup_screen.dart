import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../backup/backup.dart';
import '../backup/drive.dart';
import '../backup/google_auth.dart' show BackupException;
import '../widgets/dialogs.dart';

/// Turns the backup to Google Drive on and off, and lists the backups. Returns
/// the one that the user wants to open.
class BackupScreen extends StatefulWidget {
  const BackupScreen(this.backup, {super.key});

  final Backup backup;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _connecting = false;
  bool _loading = false;
  bool _loadAgain = false;
  List<DriveBackup>? _backups;
  String? _listProblem;
  bool _wasRunning = false;

  Backup get _backup => widget.backup;

  @override
  void initState() {
    super.initState();
    _wasRunning = _backup.isRunning;
    _backup.addListener(_onChange);
    if (_backup.isConnected) unawaited(_load());
  }

  @override
  void dispose() {
    _backup
      ..removeListener(_onChange)
      ..cancelConnecting();
    super.dispose();
  }

  void _onChange() {
    // New backups may have arrived.
    if (_wasRunning && !_backup.isRunning && _backup.isConnected) {
      unawaited(_load());
    }
    setState(() => _wasRunning = _backup.isRunning);
  }

  Future<void> _load() async {
    if (_loading) {
      // What is loading now may miss the latest backup.
      _loadAgain = true;
      return;
    }
    setState(() {
      _loading = true;
      _loadAgain = false;
      _listProblem = null;
    });
    try {
      final backups = await _backup.list();
      if (mounted) setState(() => _backups = backups);
    } on BackupException catch (error) {
      if (mounted) setState(() => _listProblem = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
    if (mounted && _loadAgain && _backup.isConnected) await _load();
  }

  Future<void> _connect() async {
    setState(() => _connecting = true);
    try {
      if (await _backup.connect()) await _load();
    } on BackupException catch (error) {
      if (mounted) await showMessage(context, 'Not connected', error.message);
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _disconnect() async {
    final sure = await confirm(
      context,
      title: 'Disconnect Google Drive?',
      message:
          'New changes will no longer be backed up. The backups you have stay '
          'in your Google Drive.',
      action: 'Disconnect',
    );
    if (!sure) return;
    await _backup.disconnect();
    if (mounted) setState(() => _backups = null);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Backup')),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_backup.problem case final problem?) _notice(problem),
                ...(_backup.isConnected ? _connected() : _notConnected()),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _notice(String text) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(text, style: TextStyle(color: colors.onErrorContainer)),
      ),
    );
  }

  List<Widget> _notConnected() => [
    Text(
      'Keep a copy of your projects in your own Google Drive',
      style: Theme.of(context).textTheme.headlineSmall,
    ),
    const SizedBox(height: 16),
    const Text(
      'Each time you save a project, Bizzilla also saves it in a folder named '
      'Bizzilla in your Google Drive. You can open it again on this or '
      'another device.\n\n'
      'Bizzilla can only see files that it made itself, and nobody else gets '
      'your projects.\n\n'
      'A project holds your original photo, which may include where and when '
      'it was taken. Keep that in mind if you share the folder.',
    ),
    const SizedBox(height: 24),
    if (_connecting) ...[
      const LinearProgressIndicator(),
      const SizedBox(height: 16),
      const Text('Choose your Google account and allow access to continue.'),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          onPressed: _backup.cancelConnecting,
          child: const Text('Cancel'),
        ),
      ),
    ] else
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: FilledButton.icon(
          icon: const Icon(Icons.cloud_outlined),
          label: const Text('Connect Google Drive'),
          onPressed: _connect,
        ),
      ),
  ];

  String get _status {
    final waiting = _backup.waitingCount;
    if (_backup.isRunning) return 'Backing up…';
    if (waiting == 1) return '1 project is waiting for its backup';
    if (waiting > 1) return '$waiting projects are waiting for their backup';
    return 'New saves are backed up by themselves';
  }

  List<Widget> _connected() {
    final byProject = <String, List<DriveBackup>>{};
    for (final backup in _backups ?? const <DriveBackup>[]) {
      (byProject[backup.projectId] ??= []).add(backup);
    }
    return [
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.cloud_outlined),
        title: Text(_backup.account!),
        subtitle: Text(_status),
      ),
      if (_backup.isRunning) const LinearProgressIndicator(),
      const SizedBox(height: 8),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text('Back up now'),
            onPressed: _backup.isRunning
                ? null
                : () => unawaited(_backup.backUpAll()),
          ),
          TextButton(onPressed: _disconnect, child: const Text('Disconnect')),
        ],
      ),
      const SizedBox(height: 24),
      Row(
        children: [
          Expanded(
            child: Text(
              'Your backups',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      if (_loading) const LinearProgressIndicator(),
      if (_listProblem case final problem?)
        _notice(problem)
      else if (_backups != null && byProject.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('There are none yet.'),
        ),
      for (final versions in byProject.values)
        ExpansionTile(
          key: PageStorageKey(versions.first.projectId),
          tilePadding: EdgeInsets.zero,
          leading: const Icon(Icons.grid_on),
          title: Text(versions.first.title),
          subtitle: Text('Last backup ${_when(versions.first.time)}'),
          children: [
            for (final version in versions)
              ListTile(
                title: Text(_when(version.time)),
                subtitle: Text(
                  '${version.deviceName}, ${_sizeOf(version.size)}',
                ),
                trailing: TextButton(
                  onPressed: () => Navigator.pop(context, version),
                  child: const Text('Open a copy'),
                ),
              ),
          ],
        ),
    ];
  }

  static String _sizeOf(int bytes) => bytes < 1 << 20
      ? '${(bytes / 1024).ceil()} KB'
      : '${(bytes / (1 << 20)).toStringAsFixed(1)} MB';

  String _when(DateTime time) {
    final words = MaterialLocalizations.of(context);
    final local = time.toLocal();
    return '${words.formatMediumDate(local)}, '
        '${words.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }
}
