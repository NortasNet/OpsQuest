import 'package:flutter/material.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/theme.dart';

class FileEditorSheet extends StatefulWidget {
  final String path;
  final VirtualFile file;
  final Strings strings;
  final ValueChanged<String> onSave;

  const FileEditorSheet({
    super.key,
    required this.path,
    required this.file,
    required this.strings,
    required this.onSave,
  });

  @override
  State<FileEditorSheet> createState() => _FileEditorSheetState();
}

class _FileEditorSheetState extends State<FileEditorSheet> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.file.content);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.78),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: OpsColors.borderBright,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.description_rounded, color: OpsColors.cyan, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.path,
                    style: monoStyle.copyWith(fontWeight: FontWeight.w700, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: widget.file.editable ? OpsColors.emeraldDim : OpsColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    widget.file.editable ? s.editFile : s.readOnly,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: widget.file.editable ? OpsColors.emerald : OpsColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: Container(
                decoration: BoxDecoration(
                  color: OpsColors.terminalBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: OpsColors.border),
                ),
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _ctrl,
                  readOnly: !widget.file.editable,
                  maxLines: null,
                  style: monoStyle.copyWith(fontSize: 13, height: 1.5),
                  cursorColor: OpsColors.emerald,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: OpsColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(s.cancel, style: const TextStyle(color: OpsColors.textSecondary)),
                  ),
                ),
                if (widget.file.editable) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: () {
                        widget.onSave(_ctrl.text);
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.save_rounded, size: 18),
                      label: Text(s.save),
                      style: FilledButton.styleFrom(
                        backgroundColor: OpsColors.emerald,
                        foregroundColor: const Color(0xFF032116),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
