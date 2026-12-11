import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../features/update/presentation/update_cubit.dart';

/// "Versione 1.2.0 (build 105) · Aggiornamenti": tocca per aprire la sezione aggiornamenti.
class AppVersionText extends StatelessWidget {
  const AppVersionText({super.key});

  static final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    final hasUpdate = context.select<UpdateCubit, bool>((c) => c.state.hasUpdate);
    return FutureBuilder<PackageInfo>(
      future: _info,
      builder: (context, snapshot) {
        final info = snapshot.data;
        final theme = Theme.of(context);
        return Center(
          child: TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              foregroundColor: hasUpdate ? theme.colorScheme.primary : theme.textTheme.bodySmall?.color,
            ),
            onPressed: () => context.push('/updates'),
            icon: Icon(hasUpdate ? Icons.system_update : Icons.info_outline, size: 16),
            label: Text(
              info == null ? 'Aggiornamenti' : 'Versione ${info.version} (build ${info.buildNumber}) · Aggiornamenti',
              style: theme.textTheme.bodySmall?.copyWith(color: hasUpdate ? theme.colorScheme.primary : null),
            ),
          ),
        );
      },
    );
  }
}
