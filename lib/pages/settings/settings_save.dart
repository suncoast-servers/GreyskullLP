import 'package:flutter/material.dart';
import 'package:greyskull_lp/models/training_state.dart';
import 'package:greyskull_lp/themes/gs_tokens.dart';
import 'package:greyskull_lp/ui/gs_dialog.dart';

Duration _anim(BuildContext context, [int ms = 350]) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : Duration(milliseconds: ms);

/// Save button that morphs into a checkmark once saved.
class SettingsSaveBar extends StatelessWidget {
  const SettingsSaveBar({
    super.key,
    required this.dirty,
    required this.saved,
    required this.onSave,
  });

  final bool dirty;
  final bool saved;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final tokens = context.gs;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: tokens.accent,
              foregroundColor: Colors.black,
              disabledBackgroundColor: tokens.surface2,
              disabledForegroundColor: saved ? tokens.accent : tokens.muted,
            ),
            onPressed: dirty ? onSave : null,
            child: AnimatedSwitcher(
              duration: _anim(context, 200),
              child: saved
                  ? const Row(
                      key: ValueKey('saved'),
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.check, size: 20),
                        SizedBox(width: 6),
                        Text('Saved'),
                      ],
                    )
                  : const Text('Save', key: ValueKey('save')),
            ),
          ),
        ),
      ),
    );
  }
}

enum _LeaveChoice { save, discard }

/// Scaffold for settings sub-pages: Save bar plus an unsaved-changes guard.
///
/// Pages edit [trainingState] live; a snapshot taken on entry is the
/// "last saved" copy. Save accepts the current values; Discard restores the
/// snapshot.
class SettingsPageScaffold extends StatefulWidget {
  const SettingsPageScaffold({
    super.key,
    required this.title,
    required this.body,
  });

  final String title;
  final Widget body;

  @override
  State<SettingsPageScaffold> createState() => _SettingsPageScaffoldState();
}

class _SettingsPageScaffoldState extends State<SettingsPageScaffold> {
  late String _snapshot = trainingState.exportBackupJson();
  bool _saved = false;

  bool get _dirty => trainingState.exportBackupJson() != _snapshot;

  void _save() {
    setState(() {
      _snapshot = trainingState.exportBackupJson();
      _saved = true;
    });
  }

  Future<void> _onPop(bool didPop, Object? result) async {
    if (didPop) return;
    final choice = await showDialog<_LeaveChoice>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _LeaveDialog(),
    );
    if (choice == null || !mounted) return;
    if (choice == _LeaveChoice.save) {
      _save();
    } else {
      await trainingState.importBackupJson(_snapshot);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: trainingState,
      builder: (context, _) {
        final dirty = _dirty;
        return PopScope(
          canPop: !dirty,
          onPopInvokedWithResult: _onPop,
          child: Scaffold(
            appBar: AppBar(title: Text(widget.title)),
            body: widget.body,
            bottomNavigationBar: SettingsSaveBar(
              dirty: dirty,
              saved: _saved && !dirty,
              onSave: _save,
            ),
          ),
        );
      },
    );
  }
}

class _LeaveDialog extends StatefulWidget {
  const _LeaveDialog();

  @override
  State<_LeaveDialog> createState() => _LeaveDialogState();
}

class _LeaveDialogState extends State<_LeaveDialog> {
  _LeaveChoice? _picked;

  Future<void> _pick(_LeaveChoice c) async {
    setState(() => _picked = c);
    await Future<void>.delayed(_anim(context, 450));
    if (mounted) Navigator.of(context).pop(c);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.gs;
    if (_picked != null) {
      final save = _picked == _LeaveChoice.save;
      return GsAlertDialog(
        content: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.4, end: 1),
            duration: _anim(context, 350),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: Icon(
              save ? Icons.check_circle : Icons.cancel,
              key: ValueKey(save ? 'leave-check' : 'leave-x'),
              size: 56,
              color: save ? tokens.accent : tokens.muted,
            ),
          ),
        ),
      );
    }
    return GsAlertDialog(
      title: const Text('Unsaved changes'),
      content: const Text('Save your changes before leaving?'),
      actions: <Widget>[
        TextButton(
          onPressed: () => _pick(_LeaveChoice.discard),
          child: const Text('Discard'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: tokens.accent,
            foregroundColor: Colors.black,
          ),
          onPressed: () => _pick(_LeaveChoice.save),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
