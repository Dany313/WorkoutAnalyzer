import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// "Versione 1.2.0 (build 105)": la versione dell'APK installato.
class AppVersionText extends StatelessWidget {
  const AppVersionText({super.key});

  static final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: _info,
      builder: (context, snapshot) {
        final info = snapshot.data;
        if (info == null) return const SizedBox(height: 20);
        return Text(
          'Versione ${info.version} (build ${info.buildNumber})',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        );
      },
    );
  }
}
