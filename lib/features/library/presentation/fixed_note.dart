import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/exercise_definition.dart';
import '../domain/notes.dart';
import 'library_cubit.dart';

/// Nota fissa di un esercizio (FR-06 §5.1): si legge e si modifica sul posto.
/// Senza nota mostra solo un discreto "+ Nota fissa".
class FixedNoteBox extends StatefulWidget {
  final String? definitionId;

  /// Nelle superserie: al massimo 2 righe prima di "Mostra tutto".
  final bool compact;

  /// Modifiche non salvate (per chiedere conferma uscendo dalla pagina).
  final ValueChanged<bool>? onDirtyChanged;

  const FixedNoteBox({super.key, required this.definitionId, this.compact = false, this.onDirtyChanged});

  @override
  State<FixedNoteBox> createState() => _FixedNoteBoxState();
}

class _FixedNoteBoxState extends State<FixedNoteBox> {
  final _controller = TextEditingController();
  bool _editing = false;
  bool _expanded = false;
  bool _dirty = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setDirty(bool value) {
    if (value == _dirty) return;
    _dirty = value;
    widget.onDirtyChanged?.call(value);
  }

  void _startEditing(String? note) {
    _controller.text = note ?? '';
    _controller.selection = TextSelection.collapsed(offset: _controller.text.length);
    setState(() => _editing = true);
  }

  void _cancel() {
    _setDirty(false);
    setState(() => _editing = false);
  }

  Future<void> _save(ExerciseDefinition def) async {
    final cubit = context.read<LibraryCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final note = normalizeNote(_controller.text);
    _setDirty(false);
    setState(() => _editing = false);
    if (note == def.note) return;
    await cubit.update(def.copyWith(note: note));
    messenger.hideCurrentSnackBar();
    if (note == null) {
      messenger.showSnackBar(SnackBar(
        content: const Text('Nota eliminata'),
        action: SnackBarAction(label: 'Annulla', onPressed: () => cubit.update(def)),
      ));
    } else {
      messenger.showSnackBar(const SnackBar(content: Text('Nota salvata'), duration: Duration(seconds: 2)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.definitionId;
    final def = context.select<LibraryCubit, ExerciseDefinition?>((c) => id == null ? null : c.state.byId[id]);
    if (def == null) return const SizedBox.shrink();
    if (_editing) return _buildEditor(def);

    final note = def.note;
    final theme = Theme.of(context);
    if (note == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: const Key('note-add'),
          style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
          onPressed: () => _startEditing(null),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Nota fissa'),
        ),
      );
    }

    final maxLines = widget.compact ? 2 : 4;
    final style = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface);
    return Material(
      color: theme.colorScheme.secondary.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: const Key('note-box'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => _startEditing(note),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Icon(Icons.push_pin_outlined, size: 18, color: theme.colorScheme.secondary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: LayoutBuilder(builder: (context, constraints) {
                  final painter = TextPainter(
                    text: TextSpan(text: note, style: style),
                    maxLines: maxLines,
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                  )..layout(maxWidth: constraints.maxWidth);
                  final overflows = painter.didExceedMaxLines;
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      note,
                      style: style,
                      maxLines: _expanded ? null : maxLines,
                      overflow: _expanded ? null : TextOverflow.ellipsis,
                    ),
                    if (overflows)
                      TextButton(
                        style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: EdgeInsets.zero),
                        onPressed: () => setState(() => _expanded = !_expanded),
                        child: Text(_expanded ? 'Mostra meno' : 'Mostra tutto'),
                      ),
                  ]);
                }),
              ),
            ),
            IconButton(
              tooltip: 'Modifica nota',
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () => _startEditing(note),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildEditor(ExerciseDefinition def) {
    final save = FilledButton(
      key: const Key('note-save'),
      style: FilledButton.styleFrom(minimumSize: const Size(44, 44)),
      onPressed: () => _save(def),
      child: const Text('Salva'),
    );
    final cancel = TextButton(
      style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
      onPressed: _cancel,
      child: const Text('Annulla'),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        key: const Key('note-field'),
        controller: _controller,
        autofocus: true,
        minLines: 2,
        maxLines: 6,
        maxLength: noteMaxLength,
        textCapitalization: TextCapitalization.sentences,
        scrollPadding: const EdgeInsets.only(bottom: 160),
        decoration: const InputDecoration(
          labelText: 'Nota fissa',
          hintText: 'Es. sedile tacca 4, presa larga',
          prefixIcon: Icon(Icons.push_pin_outlined),
        ),
        buildCounter: (context, {required currentLength, required isFocused, maxLength}) =>
            currentLength > noteCounterFrom ? Text('$currentLength/$maxLength') : null,
        onChanged: (text) => _setDirty(normalizeNote(text) != def.note),
      ),
      const SizedBox(height: 8),
      LayoutBuilder(
        builder: (context, c) => c.maxWidth < 600
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [save, cancel])
            : Row(mainAxisAlignment: MainAxisAlignment.end, children: [cancel, const SizedBox(width: 8), save]),
      ),
    ]);
  }
}

/// "L'ultima volta (10/12): «spalla fastidiosa»  [Rendi fissa]" (FR-06 §5.2).
/// Compare solo se la nota non è già nella nota fissa.
class LastNoteRow extends StatelessWidget {
  final String? definitionId;
  final String? note;
  final DateTime date;

  const LastNoteRow({super.key, required this.definitionId, required this.note, required this.date});

  @override
  Widget build(BuildContext context) {
    final text = normalizeNote(note);
    final id = definitionId;
    final def = context.select<LibraryCubit, ExerciseDefinition?>((c) => id == null ? null : c.state.byId[id]);
    if (text == null || noteContains(def?.note, text)) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Icon(Icons.chat_bubble_outline, size: 18, color: theme.colorScheme.secondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text('L’ultima volta (${date.day}/${date.month}): «$text»', style: theme.textTheme.bodyMedium),
        ),
        if (def != null)
          TextButton.icon(
            key: const Key('note-make-fixed'),
            style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
            onPressed: () async {
              final cubit = context.read<LibraryCubit>();
              final messenger = ScaffoldMessenger.of(context);
              await cubit.update(def.copyWith(note: appendToNote(def.note, text)));
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(
                  content: const Text('Aggiunta alla nota fissa'),
                  action: SnackBarAction(label: 'Annulla', onPressed: () => cubit.update(def)),
                ));
            },
            icon: const Icon(Icons.push_pin_outlined, size: 18),
            label: const Text('Rendi fissa'),
          ),
      ]),
    );
  }
}

/// Nota fissa + "Indicazioni scheda" di un esercizio, in cima alla tab Allenamento.
class ExerciseNotes extends StatelessWidget {
  final String? definitionId;
  final String description;
  final bool compact;
  final ValueChanged<bool>? onDirtyChanged;

  const ExerciseNotes({
    super.key,
    required this.definitionId,
    required this.description,
    this.compact = false,
    this.onDirtyChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FixedNoteBox(definitionId: definitionId, compact: compact, onDirtyChanged: onDirtyChanged),
      if (description.trim().isNotEmpty) ...[
        const SizedBox(height: 8),
        Text('Indicazioni scheda', style: theme.textTheme.labelSmall),
        Text(
          description.trim(),
          maxLines: compact ? 2 : null,
          overflow: compact ? TextOverflow.ellipsis : null,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.textTheme.bodySmall?.color),
        ),
      ],
    ]);
  }
}
