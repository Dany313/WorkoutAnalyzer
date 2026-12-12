import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/number_picker_sheet.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/exercise_set.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/logic/log_prefill.dart';
import '../../domain/logic/log_queries.dart';
import 'log_text.dart';

/// Valori confermati dall'editor.
class LogEditorResult {
  final List<LoggedSet> sets;
  final int restSeconds;
  final DateTime date;
  final String? note;

  const LogEditorResult({
    required this.sets,
    required this.restSeconds,
    required this.date,
    required this.note,
  });
}

/// Editor compatto di una registrazione: data (facoltativa, in cima),
/// una riga per serie (rip, kg, RPE), recupero e nota facoltativa. Tutto è già compilato: si tocca solo
/// ciò che è cambiato.
class LogEditor extends StatefulWidget {
  final List<LoggedSet> initialSets;
  final int initialRest;
  final DateTime initialDate;
  final String? initialNote;
  final String saveLabel;
  final Future<void> Function(LogEditorResult result) onSave;
  final VoidCallback? onCancel;

  /// Avvisa quando i valori diventano diversi da quelli iniziali (o tornano uguali).
  final ValueChanged<bool>? onDirtyChanged;

  /// Mostra in cima la data, modificabile. Se falso la data resta [initialDate].
  final bool showDate;

  /// Chiamato quando l'utente sceglie un altro giorno.
  final ValueChanged<DateTime>? onDateChanged;

  /// Giorni selezionabili nel calendario (es. esclude i giorni già registrati).
  final bool Function(DateTime day)? selectableDay;

  /// Se presente, mostra il pulsante "Elimina".
  final VoidCallback? onDelete;

  /// Avvisa quando cambia il recupero (usato dal timer).
  final ValueChanged<int>? onRestChanged;

  /// Serie target della scheda: con un intervallo (es. 8–12) l'editor mostra
  /// l'obiettivo e segnala le ripetizioni sotto il minimo o al massimo.
  final List<ExerciseSet> targets;

  const LogEditor({
    super.key,
    required this.initialSets,
    required this.initialRest,
    required this.initialDate,
    this.initialNote,
    this.saveLabel = 'Salva',
    required this.onSave,
    this.onCancel,
    this.onDirtyChanged,
    this.showDate = false,
    this.onDateChanged,
    this.selectableDay,
    this.onDelete,
    this.onRestChanged,
    this.targets = const [],
  });

  @override
  State<LogEditor> createState() => _LogEditorState();
}

class _LogEditorState extends State<LogEditor> {
  late List<LoggedSet> _sets;
  late int _rest;
  late DateTime _date;
  late final TextEditingController _note;
  late bool _showNote;
  bool _saving = false;
  bool _dirty = false;
  final _noteFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _sets = List.of(widget.initialSets);
    _rest = widget.initialRest;
    _date = dayOf(widget.initialDate);
    _note = TextEditingController(text: widget.initialNote ?? '');
    _showNote = (widget.initialNote ?? '').isNotEmpty;
    _note.addListener(_checkDirty);
  }

  @override
  void dispose() {
    _note.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _checkDirty();
  }

  void _checkDirty() {
    final dirty = !_listEquals(_sets, widget.initialSets) ||
        _rest != widget.initialRest ||
        !isSameDay(_date, widget.initialDate) ||
        _note.text.trim() != (widget.initialNote ?? '').trim();
    if (dirty != _dirty) {
      _dirty = dirty;
      widget.onDirtyChanged?.call(dirty);
    }
  }

  static bool _listEquals(List<LoggedSet> a, List<LoggedSet> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _editReps(int i) {
    NumberPickerSheet.show(
      context,
      initialValue: _sets[i].reps.toDouble(),
      minValue: 0,
      maxValue: 100,
      availableSteps: const [1],
      initialStep: 1,
      title: 'Ripetizioni serie ${i + 1}',
      unit: 'rip',
      onSaved: (v) => setState(() => _sets = propagateReps(_sets, i, v.toInt())),
    );
  }

  void _editWeight(int i) {
    NumberPickerSheet.show(
      context,
      initialValue: _sets[i].weight,
      minValue: 0,
      maxValue: 500,
      availableSteps: const [0.5, 1.0, 2.5, 5.0],
      // Il passo più ampio che non arrotonda il peso attuale.
      initialStep: _sets[i].weight % 2.5 == 0 ? 2.5 : (_sets[i].weight % 1 == 0 ? 1.0 : 0.5),
      title: 'Peso serie ${i + 1}',
      unit: 'kg',
      onSaved: (v) => setState(() => _sets = propagateWeight(_sets, i, v)),
    );
  }

  Future<void> _editRpe(int i) async {
    final picked = await RpePickerSheet.show(context, current: _sets[i].rpe, setNumber: i + 1);
    if (picked == null) return;
    setState(() => _sets[i] = _sets[i].copyWith(rpe: picked.value));
  }

  void _editRest() {
    NumberPickerSheet.show(
      context,
      initialValue: _rest.toDouble(),
      minValue: 0,
      maxValue: 600,
      availableSteps: const [5, 15, 30],
      initialStep: _rest % 15 == 0 ? 15 : 5,
      title: 'Recupero',
      unit: 's',
      onSaved: (v) {
        setState(() => _rest = v.toInt());
        widget.onRestChanged?.call(_rest);
      },
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      helpText: 'Data allenamento',
      selectableDayPredicate: widget.selectableDay == null
          ? null
          : (d) => isSameDay(d, _date) || widget.selectableDay!(dayOf(d)),
    );
    if (picked == null || isSameDay(picked, _date)) return;
    setState(() => _date = dayOf(picked));
    widget.onDateChanged?.call(_date);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.onSave(LogEditorResult(
      sets: _sets,
      restSeconds: _rest,
      date: _date,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    ));
    if (mounted) setState(() => _saving = false);
  }

  /// Target della serie [i] (le serie in più usano l'ultimo), se è un intervallo.
  ExerciseSet? _rangeFor(int i) {
    if (widget.targets.isEmpty) return null;
    final t = i < widget.targets.length ? widget.targets[i] : widget.targets.last;
    return t.isRange ? t : null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.color;
    final now = DateTime.now();
    final hasRange = widget.targets.any((t) => t.isRange);
    final dateLabel = isSameDay(_date, now)
        ? 'Oggi · ${formatDateWithWeekday(_date)}'
        : isSameDay(_date, now.subtract(const Duration(days: 1)))
            ? 'Ieri · ${formatDateWithWeekday(_date)}'
            : formatDateWithWeekday(_date);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showDate)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                SizedBox(width: 32, child: Icon(Icons.event, size: 18, color: muted)),
                Expanded(
                  child: _ValueChip(label: dateLabel, strong: true, trailingIcon: Icons.edit_calendar, onTap: _pickDate),
                ),
              ],
            ),
          ),
        if (hasRange)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Obiettivo: ${describeTargetSets(widget.targets)}', style: theme.textTheme.bodySmall),
          ),
        for (var i = 0; i < _sets.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: Text('S${i + 1}', style: TextStyle(fontWeight: FontWeight.bold, color: muted)),
                ),
                Expanded(child: _repsChip(i, theme)),
                Expanded(
                    child: _ValueChip(
                        label: '${formatNumber(_sets[i].weight)} kg', strong: true, onTap: () => _editWeight(i))),
                Expanded(
                  child: _ValueChip(
                    label: _sets[i].rpe == null ? 'RPE –' : 'RPE ${formatNumber(_sets[i].rpe!)}',
                    faded: _sets[i].rpe == null,
                    onTap: () => _editRpe(i),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 4),
          child: Row(
            children: [
              SizedBox(width: 32, child: Icon(Icons.timer_outlined, size: 18, color: muted)),
              Expanded(child: _ValueChip(label: 'Recupero ${formatRest(_rest)}', onTap: _editRest)),
            ],
          ),
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
              onPressed: () => setState(() => _sets
                  .add(_sets.isEmpty ? const LoggedSet(reps: defaultReps, weight: 0) : _sets.last.copyWith(rpe: null))),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Serie'),
            ),
            if (_sets.length > 1)
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                onPressed: () => setState(() => _sets.removeLast()),
                icon: const Icon(Icons.remove, size: 18),
                label: const Text('Serie'),
              ),
            if (!_showNote)
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                onPressed: () {
                  setState(() => _showNote = true);
                  WidgetsBinding.instance.addPostFrameCallback((_) => _noteFocus.requestFocus());
                },
                icon: const Icon(Icons.edit_note, size: 18),
                label: const Text('Nota'),
              ),
          ],
        ),
        if (_showNote) ...[
          TextField(
            controller: _note,
            focusNode: _noteFocus,
            decoration: const InputDecoration(hintText: 'Nota (es. spalla fastidiosa)'),
            textCapitalization: TextCapitalization.sentences,
            maxLines: 2,
            minLines: 1,
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            if (widget.onCancel != null) ...[
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: _saving ? null : widget.onCancel,
                  child: const Text('Annulla'),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: _saving || _sets.isEmpty ? null : _save,
                icon: const Icon(Icons.check),
                label: Text(widget.saveLabel),
              ),
            ),
          ],
        ),
        if (widget.onDelete != null) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              foregroundColor: theme.colorScheme.error,
            ),
            onPressed: _saving ? null : widget.onDelete,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Elimina seduta'),
          ),
        ],
      ],
    );
  }
}

extension on _LogEditorState {
  /// Ripetizioni con il segnale dell'intervallo: ambra sotto il minimo,
  /// ▲ al massimo (pronto a salire di peso), nulla dentro l'intervallo.
  Widget _repsChip(int i, ThemeData theme) {
    final range = _rangeFor(i);
    final reps = _sets[i].reps;
    final below = range != null && reps < range.reps;
    final atTop = range != null && reps >= range.maxReps!;
    return _ValueChip(
      label: '$reps rip',
      color: below ? const Color(0xFFB26A00) : null,
      suffix: atTop ? Text(' ▲', style: TextStyle(color: theme.colorScheme.primary, fontSize: 13)) : null,
      onTap: () => _editReps(i),
    );
  }
}

class _ValueChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool strong;
  final bool faded;
  final IconData? trailingIcon;
  final Color? color;
  final Widget? suffix;

  const _ValueChip({
    required this.label,
    required this.onTap,
    this.strong = false,
    this.faded = false,
    this.trailingIcon,
    this.color,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        color: theme.colorScheme.onSurface.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: strong ? FontWeight.bold : FontWeight.w500,
                      color: color ?? (faded ? theme.textTheme.bodySmall?.color?.withOpacity(0.6) : null),
                    ),
                  ),
                ),
                if (suffix != null) suffix!,
                if (trailingIcon != null) ...[
                  const SizedBox(width: 8),
                  Icon(trailingIcon, size: 18, color: theme.colorScheme.primary),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Valore scelto nel selettore RPE (null = nessun RPE).
class RpeChoice {
  final double? value;
  const RpeChoice(this.value);
}

class RpePickerSheet extends StatelessWidget {
  final double? current;
  final int setNumber;

  const RpePickerSheet({super.key, required this.current, required this.setNumber});

  static const values = [6.0, 6.5, 7.0, 7.5, 8.0, 8.5, 9.0, 9.5, 10.0];

  static const _hints = [
    ('6', '4+ rip in riserva'),
    ('7', '3 rip in riserva'),
    ('8', '2 rip in riserva'),
    ('9', '1 rip in riserva'),
    ('10', 'cedimento'),
  ];

  static Future<RpeChoice?> show(BuildContext context, {required double? current, required int setNumber}) {
    return showModalBottomSheet<RpeChoice>(
      context: context,
      isScrollControlled: true,
      builder: (_) => RpePickerSheet(current: current, setNumber: setNumber),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('RPE serie $setNumber',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text('Quanto è stata dura? (facoltativo)',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.textTheme.bodySmall?.color),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in values)
                  ChoiceChip(
                    label: Text(formatNumber(v)),
                    selected: current == v,
                    onSelected: (_) => Navigator.pop(context, RpeChoice(v)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            for (final (value, hint) in _hints)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 1),
                child: Text('$value = $hint', style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
              ),
            const SizedBox(height: 12),
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              onPressed: () => Navigator.pop(context, const RpeChoice(null)),
              child: const Text('Nessun RPE'),
            ),
          ],
        ),
      ),
    );
  }
}
