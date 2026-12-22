import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/auth/auth_controller.dart';

/// Abre [path] do site (`web/site`) no browser do sistema.
Future<void> openWebPage(WidgetRef ref, String path) => launchUrl(
  Uri.parse('${ref.read(appEnvironmentProvider).webBaseUrl}$path'),
  mode: LaunchMode.externalApplication,
);
