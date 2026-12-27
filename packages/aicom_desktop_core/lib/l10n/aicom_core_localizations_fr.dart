// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'aicom_core_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AicomCoreLocalizationsFr extends AicomCoreLocalizations {
  AicomCoreLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get connectWallet =>
      'Connectez un portefeuille (wallet) pour utiliser AI Market Protocol';

  @override
  String get connect => 'Connecter';

  @override
  String channelBalance(String balance) {
    return 'canal $balance';
  }

  @override
  String sessionSpent(String amount) {
    return 'dépensé $amount';
  }

  @override
  String economicsLine(String hub, String channel, String spent) {
    return '$hub · $channel · $spent';
  }

  @override
  String get settings => 'Paramètres';

  @override
  String get language => 'Langue';

  @override
  String get languagePacksTitle => 'Packs de langue';

  @override
  String languagePacksHint(Object appId) {
    return 'Déposez des packs JSON dans language-packs/$appId/ (p. ex. de.json). Redémarrez ou appuyez sur « Recharger les packs de langue ».';
  }

  @override
  String get reloadLanguagePacks => 'Recharger les packs de langue';

  @override
  String get backupTitle => 'Sauvegarde et restauration';

  @override
  String get exportBackup => 'Exporter les données vers un fichier';

  @override
  String get importBackup => 'Importer les données depuis un fichier';

  @override
  String get backupExported => 'Sauvegarde enregistrée';

  @override
  String get backupImported => 'Sauvegarde restaurée';

  @override
  String get backupFailed => 'Échec de la sauvegarde ou de la restauration';

  @override
  String get selectLanguage => 'Choisir la langue';

  @override
  String get english => 'Anglais';

  @override
  String get russian => 'Russe';

  @override
  String get spanish => 'Espagnol';
}
