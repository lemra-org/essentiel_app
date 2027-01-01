import 'dart:async';

import 'package:essentiel/resources/layout.dart';
import 'package:essentiel/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

Future<Null> showAppAboutDialog(BuildContext context) async {
  final PackageInfo packageInfo = await PackageInfo.fromPlatform();
  final currentYear = DateTime.now().year;
  final copyrightYears = currentYear > 2020 ? '2020-$currentYear' : '2020';

  // On big web screens, use a custom dialog with larger text
  if (context.largeSizes) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Essentiel',
            style: TextStyle(fontSize: 48.0, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(logoAsset(context),
                    fit: BoxFit.scaleDown, width: 130.0, cacheWidth: 260),
                SizedBox(height: 16.0),
                Text(
                  packageInfo.version,
                  style: TextStyle(fontSize: 32.0, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                SizedBox(height: 24.0),
                Text(
                  '© $copyrightYears',
                  style: TextStyle(fontSize: 28.0, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                SizedBox(height: 32.0),
                Text(
                  'Application pour les groupes de partage Essentiel\n\nDisponible sur web (${_getPlatformDescription()}).',
                  style: TextStyle(fontSize: 36.0),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'FERMER',
                style: TextStyle(fontSize: 36.0, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  } else {
    // On phones, use the standard showAboutDialog
    showAboutDialog(
      context: context,
      applicationVersion: packageInfo.version,
      applicationIcon: Image.asset(logoAsset(context),
          fit: BoxFit.scaleDown, width: 65.0, cacheWidth: 130),
      applicationLegalese: '© $copyrightYears',
      children: <Widget>[
        Padding(
          padding: EdgeInsets.only(top: 24.0),
          child: Text(
            'Application pour les groupes de partage Essentiel'
                '\n\nDisponible sur ${kIsWeb ? 'web' : 'mobile'} (${_getPlatformDescription()}).',
            style: TextStyle(fontSize: 14.0),
          ),
        ),
      ],
    );
  }
}

String _getPlatformDescription() {
  if (kIsWeb) {
    return 'navigateurs modernes';
  }

  switch (defaultTargetPlatform) {
    case TargetPlatform.iOS:
      return 'iOS';
    case TargetPlatform.android:
      return 'Android';
    default:
      return 'iOS, Android, et web';
  }
}
