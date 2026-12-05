// 更新错误文案（App 自更新与固件检测共用）。
import '../../api/github.dart';
import '../../l10n/app_localizations.dart';
import '../../native/updater.dart';
import 'update_service.dart';

String updateErrorText(AppL10n l10n, Object error) {
  if (error is GithubException) {
    return switch (error.kind) {
      'rate_limited' => l10n.updateErrRateLimited,
      'network' || 'timeout' => l10n.updateErrNetwork,
      'not_found' => l10n.updateErrNotFound,
      _ => error.message,
    };
  }
  if (error is UpdateException) {
    return switch (error.code) {
      'no_asset' => l10n.updateErrNoAsset,
      'sha_mismatch' => l10n.updateErrSha,
      'signature_mismatch' || 'package_mismatch' => l10n.updateErrSignature,
      'download_failed' => l10n.updateErrDownload,
      'cancelled' => l10n.updateErrCancelled,
      'install_failed' => l10n.updateErrInstall,
      _ => error.message.isEmpty ? error.code : error.message,
    };
  }
  if (error is InstallerException) {
    return l10n.updateErrInstall;
  }
  return error.toString();
}
