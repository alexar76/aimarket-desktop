// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'aicom_core_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AicomCoreLocalizationsZh extends AicomCoreLocalizations {
  AicomCoreLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get connectWallet => '连接钱包以使用 AI Market Protocol';

  @override
  String get connect => '连接';

  @override
  String channelBalance(String balance) {
    return '通道 $balance';
  }

  @override
  String sessionSpent(String amount) {
    return '已花费 $amount';
  }

  @override
  String economicsLine(String hub, String channel, String spent) {
    return '$hub · $channel · $spent';
  }

  @override
  String get settings => '设置';

  @override
  String get language => '语言';

  @override
  String get languagePacksTitle => '语言包';

  @override
  String languagePacksHint(Object appId) {
    return '将 JSON 语言包放入 language-packs/$appId/（例如 de.json）。重新启动，或点按“重新加载语言包”。';
  }

  @override
  String get reloadLanguagePacks => '重新加载语言包';

  @override
  String get backupTitle => '备份与恢复';

  @override
  String get exportBackup => '将用户数据导出到文件';

  @override
  String get importBackup => '从文件导入用户数据';

  @override
  String get backupExported => '备份已保存';

  @override
  String get backupImported => '备份已恢复';

  @override
  String get backupFailed => '备份或恢复失败';

  @override
  String get selectLanguage => '选择语言';

  @override
  String get english => '英语';

  @override
  String get russian => '俄语';

  @override
  String get spanish => '西班牙语';
}
