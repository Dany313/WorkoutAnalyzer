import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/presentation/widgets/app_card.dart';
import 'update_cubit.dart';

/// Sezione "Aggiornamenti": versione installata, ultima release e installazione.
class UpdatePage extends StatefulWidget {
  const UpdatePage({super.key});

  @override
  State<UpdatePage> createState() => _UpdatePageState();
}

class _UpdatePageState extends State<UpdatePage> {
  @override
  void initState() {
    super.initState();
    final cubit = context.read<UpdateCubit>();
    // Aprendo la pagina si ricontrolla, salvo download in corso o già pronti.
    if (const [UpdateStatus.idle, UpdateStatus.upToDate, UpdateStatus.error].contains(cubit.state.status)) {
      cubit.check();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<UpdateCubit>().state;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.color;

    return Scaffold(
      appBar: AppBar(title: const Text('Aggiornamenti')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
        children: [
          AppCard(
            child: Row(
              children: [
                Icon(Icons.phone_android, color: muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Versione installata', style: theme.textTheme.bodySmall),
                      Text(
                        state.current?.toString() ?? '…',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AppCard(child: _StatusSection(state: state)),
        ],
      ),
    );
  }
}

class _StatusSection extends StatelessWidget {
  final UpdateState state;

  const _StatusSection({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<UpdateCubit>();
    final bold = theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold);
    final full = ButtonStyle(minimumSize: WidgetStatePropertyAll(const Size.fromHeight(48)));

    Widget checkButton(String label) => OutlinedButton.icon(
          style: full,
          onPressed: cubit.check,
          icon: const Icon(Icons.refresh),
          label: Text(label),
        );

    switch (state.status) {
      case UpdateStatus.idle:
      case UpdateStatus.checking:
        return const Row(
          children: [
            SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 16),
            Text('Controllo degli aggiornamenti…'),
          ],
        );

      case UpdateStatus.upToDate:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.check_circle, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(child: Text('Hai già l’ultima versione.', style: bold)),
              ],
            ),
            const SizedBox(height: 16),
            checkButton('Controlla ora'),
          ],
        );

      case UpdateStatus.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_off, color: theme.colorScheme.error),
                const SizedBox(width: 12),
                Expanded(child: Text(state.error ?? 'Qualcosa è andato storto.')),
              ],
            ),
            const SizedBox(height: 16),
            checkButton('Riprova'),
          ],
        );

      case UpdateStatus.available:
      case UpdateStatus.downloading:
      case UpdateStatus.readyToInstall:
        final latest = state.latest!;
        final downloading = state.status == UpdateStatus.downloading;
        final sizeMb = latest.apkSize / (1024 * 1024);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.system_update, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(child: Text('Nuova versione $latest', style: bold)),
              ],
            ),
            if (latest.changes.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Novità', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              for (final change in latest.changes)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('•  '),
                      Expanded(child: Text(change)),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 20),
            if (downloading) ...[
              LinearProgressIndicator(value: state.progress > 0 ? state.progress : null),
              const SizedBox(height: 8),
              Text(
                'Download in corso… ${(state.progress * 100).round()}%'
                '${sizeMb > 0 ? ' di ${sizeMb.toStringAsFixed(1)} MB' : ''}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ] else
              FilledButton.icon(
                style: full,
                onPressed: cubit.downloadAndInstall,
                icon: Icon(state.status == UpdateStatus.readyToInstall ? Icons.install_mobile : Icons.download),
                label: Text(state.status == UpdateStatus.readyToInstall
                    ? 'Installa'
                    : 'Scarica e installa${sizeMb > 0 ? ' (${sizeMb.toStringAsFixed(1)} MB)' : ''}'),
              ),
            if (state.error != null) ...[
              const SizedBox(height: 8),
              Text(state.error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 12),
            Text(
              'I tuoi dati restano dove sono. La prima volta Android ti chiederà di '
              'consentire a Workout Analyzer di installare app: attiva l’opzione, '
              'torna indietro e tocca di nuovo «Installa».',
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
    }
  }
}
