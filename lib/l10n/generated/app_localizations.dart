import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @coverSaveImage.
  ///
  /// In en, this message translates to:
  /// **'Save image'**
  String get coverSaveImage;

  /// No description provided for @coverSaved.
  ///
  /// In en, this message translates to:
  /// **'Cover saved to your gallery'**
  String get coverSaved;

  /// No description provided for @coverSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the cover'**
  String get coverSaveFailed;

  /// No description provided for @coverSavePermission.
  ///
  /// In en, this message translates to:
  /// **'Allow storage access to save covers'**
  String get coverSavePermission;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get yesterday;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @suggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get suggestions;

  /// No description provided for @explore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get explore;

  /// No description provided for @updates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get updates;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @downloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloads;

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @mangaSources.
  ///
  /// In en, this message translates to:
  /// **'Manga sources'**
  String get mangaSources;

  /// No description provided for @searchManga.
  ///
  /// In en, this message translates to:
  /// **'Search manga'**
  String get searchManga;

  /// No description provided for @lastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used'**
  String get lastUsed;

  /// No description provided for @jan.
  ///
  /// In en, this message translates to:
  /// **'Jan'**
  String get jan;

  /// No description provided for @feb.
  ///
  /// In en, this message translates to:
  /// **'Feb'**
  String get feb;

  /// No description provided for @mar.
  ///
  /// In en, this message translates to:
  /// **'Mar'**
  String get mar;

  /// No description provided for @apr.
  ///
  /// In en, this message translates to:
  /// **'Apr'**
  String get apr;

  /// No description provided for @may.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get may;

  /// No description provided for @jun.
  ///
  /// In en, this message translates to:
  /// **'Jun'**
  String get jun;

  /// No description provided for @jul.
  ///
  /// In en, this message translates to:
  /// **'Jul'**
  String get jul;

  /// No description provided for @aug.
  ///
  /// In en, this message translates to:
  /// **'Aug'**
  String get aug;

  /// No description provided for @sep.
  ///
  /// In en, this message translates to:
  /// **'Sep'**
  String get sep;

  /// No description provided for @oct.
  ///
  /// In en, this message translates to:
  /// **'Oct'**
  String get oct;

  /// No description provided for @nov.
  ///
  /// In en, this message translates to:
  /// **'Nov'**
  String get nov;

  /// No description provided for @dec.
  ///
  /// In en, this message translates to:
  /// **'Dec'**
  String get dec;

  /// No description provided for @dateLong.
  ///
  /// In en, this message translates to:
  /// **'{month} {day}, {year}'**
  String dateLong(Object month, Object day, Object year);

  /// No description provided for @pressBackToExit.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get pressBackToExit;

  /// No description provided for @noReadingHistoryYet.
  ///
  /// In en, this message translates to:
  /// **'No reading history yet'**
  String get noReadingHistoryYet;

  /// No description provided for @noSourceAvailable.
  ///
  /// In en, this message translates to:
  /// **'No source available'**
  String get noSourceAvailable;

  /// No description provided for @noChaptersAvailable.
  ///
  /// In en, this message translates to:
  /// **'No chapters available'**
  String get noChaptersAvailable;

  /// No description provided for @failedToContinueReading.
  ///
  /// In en, this message translates to:
  /// **'Failed to continue reading: {error}'**
  String failedToContinueReading(Object error);

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsAppearanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Theme, List mode, Language'**
  String get settingsAppearanceSubtitle;

  /// No description provided for @settingsMangaSources.
  ///
  /// In en, this message translates to:
  /// **'Manga sources'**
  String get settingsMangaSources;

  /// No description provided for @settingsMangaSourcesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{enabled} of {total}'**
  String settingsMangaSourcesSubtitle(Object enabled, Object total);

  /// No description provided for @sourcesSortingOrder.
  ///
  /// In en, this message translates to:
  /// **'Sorting order'**
  String get sourcesSortingOrder;

  /// No description provided for @sourcesSortOrderManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get sourcesSortOrderManual;

  /// No description provided for @sourcesSortOrderName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sourcesSortOrderName;

  /// No description provided for @sourcesSortOrderPopular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get sourcesSortOrderPopular;

  /// No description provided for @sourcesSortOrderLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used'**
  String get sourcesSortOrderLastUsed;

  /// No description provided for @sourcesSortOrderPopularReliable.
  ///
  /// In en, this message translates to:
  /// **'Popular & reliable'**
  String get sourcesSortOrderPopularReliable;

  /// No description provided for @sourcesReorderManualOnly.
  ///
  /// In en, this message translates to:
  /// **'Use Manual sorting to reorder sources'**
  String get sourcesReorderManualOnly;

  /// No description provided for @sourcesReorderClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear the search to reorder sources'**
  String get sourcesReorderClearSearch;

  /// No description provided for @sourcesManage.
  ///
  /// In en, this message translates to:
  /// **'Manage sources'**
  String get sourcesManage;

  /// No description provided for @sourcesShowInGrid.
  ///
  /// In en, this message translates to:
  /// **'Show in grid view'**
  String get sourcesShowInGrid;

  /// No description provided for @sourcesEnableAll.
  ///
  /// In en, this message translates to:
  /// **'Enable all manga sources'**
  String get sourcesEnableAll;

  /// No description provided for @sourcesEnableAllSubtitle.
  ///
  /// In en, this message translates to:
  /// **'All available manga sources will be enabled permanently'**
  String get sourcesEnableAllSubtitle;

  /// No description provided for @sourcesChooseMirror.
  ///
  /// In en, this message translates to:
  /// **'Choose mirror automatically'**
  String get sourcesChooseMirror;

  /// No description provided for @sourcesChooseMirrorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Automatically switch domains for manga sources on errors if mirrors are available'**
  String get sourcesChooseMirrorSubtitle;

  /// No description provided for @sourcesHandleLinks.
  ///
  /// In en, this message translates to:
  /// **'Handle links'**
  String get sourcesHandleLinks;

  /// No description provided for @sourcesHandleLinksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Handle manga links from external applications (e.g. web browser). You may also need to enable it manually in the application\'s system settings'**
  String get sourcesHandleLinksSubtitle;

  /// No description provided for @sourcesIncognitoNsfw.
  ///
  /// In en, this message translates to:
  /// **'Incognito mode for NSFW manga'**
  String get sourcesIncognitoNsfw;

  /// No description provided for @sourcesIncognitoEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get sourcesIncognitoEnable;

  /// No description provided for @sourcesIncognitoAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask every time'**
  String get sourcesIncognitoAsk;

  /// No description provided for @sourcesIncognitoDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get sourcesIncognitoDisable;

  /// No description provided for @sourcesCatalog.
  ///
  /// In en, this message translates to:
  /// **'Sources catalog'**
  String get sourcesCatalog;

  /// No description provided for @sourcesCatalogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Catalog of all available sources'**
  String get sourcesCatalogSubtitle;

  /// No description provided for @settingsReader.
  ///
  /// In en, this message translates to:
  /// **'Reader settings'**
  String get settingsReader;

  /// No description provided for @settingsReaderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reading mode, scale, page flash'**
  String get settingsReaderSubtitle;

  /// No description provided for @settingsStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage and network'**
  String get settingsStorage;

  /// No description provided for @settingsStorageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Storage usage, Data removal, Content preloading'**
  String get settingsStorageSubtitle;

  /// No description provided for @settingsDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get settingsDownloads;

  /// No description provided for @settingsDownloadsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Downloads folder, Download only via Wi-Fi'**
  String get settingsDownloadsSubtitle;

  /// No description provided for @dlsDirsTitle.
  ///
  /// In en, this message translates to:
  /// **'Local manga directories'**
  String get dlsDirsTitle;

  /// No description provided for @dlsDirsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String dlsDirsCount(int count);

  /// No description provided for @dlsFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloads folder'**
  String get dlsFolderTitle;

  /// No description provided for @dlsFolderChapters.
  ///
  /// In en, this message translates to:
  /// **'Chapter downloads'**
  String get dlsFolderChapters;

  /// No description provided for @dlsFolderPublic.
  ///
  /// In en, this message translates to:
  /// **'Public downloads'**
  String get dlsFolderPublic;

  /// No description provided for @dlsFolderDocuments.
  ///
  /// In en, this message translates to:
  /// **'App documents'**
  String get dlsFolderDocuments;

  /// No description provided for @dlsFolderCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom: {name}'**
  String dlsFolderCustom(String name);

  /// No description provided for @dlsNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get dlsNotSet;

  /// No description provided for @dlsFormatTitle.
  ///
  /// In en, this message translates to:
  /// **'Preferred download format'**
  String get dlsFormatTitle;

  /// No description provided for @dlsFormatAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get dlsFormatAuto;

  /// No description provided for @dlsFormatCbz.
  ///
  /// In en, this message translates to:
  /// **'Single CBZ file'**
  String get dlsFormatCbz;

  /// No description provided for @dlsFormatCbzs.
  ///
  /// In en, this message translates to:
  /// **'Multiple CBZ files'**
  String get dlsFormatCbzs;

  /// No description provided for @dlsNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading over cellular network'**
  String get dlsNetworkTitle;

  /// No description provided for @dlsNetworkAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow always'**
  String get dlsNetworkAllow;

  /// No description provided for @dlsNetworkAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask every time'**
  String get dlsNetworkAsk;

  /// No description provided for @dlsNetworkDeny.
  ///
  /// In en, this message translates to:
  /// **'Don\'t allow'**
  String get dlsNetworkDeny;

  /// No description provided for @dlsInfoBody.
  ///
  /// In en, this message translates to:
  /// **'Downloaded chapters and saved pages stay on this device so you can read them offline. Everything stored here is removed when you uninstall Yomou.'**
  String get dlsInfoBody;

  /// No description provided for @dlsSectionSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving pages'**
  String get dlsSectionSaving;

  /// No description provided for @dlsSaveDirTitle.
  ///
  /// In en, this message translates to:
  /// **'Default page save directory'**
  String get dlsSaveDirTitle;

  /// No description provided for @dlsAskDirTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask for the destination dir every time'**
  String get dlsAskDirTitle;

  /// No description provided for @dlsAskDirSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose where each download is saved before it starts'**
  String get dlsAskDirSubtitle;

  /// No description provided for @dlsChaptersName.
  ///
  /// In en, this message translates to:
  /// **'Chapter downloads'**
  String get dlsChaptersName;

  /// No description provided for @dlsPublicName.
  ///
  /// In en, this message translates to:
  /// **'Public downloads'**
  String get dlsPublicName;

  /// No description provided for @dlsDocumentsName.
  ///
  /// In en, this message translates to:
  /// **'App documents'**
  String get dlsDocumentsName;

  /// No description provided for @dlsCustomName.
  ///
  /// In en, this message translates to:
  /// **'Custom folder {n}'**
  String dlsCustomName(int n);

  /// No description provided for @dlsAddSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Add download directory'**
  String get dlsAddSheetTitle;

  /// No description provided for @dlsAddCustom.
  ///
  /// In en, this message translates to:
  /// **'Pick custom folder'**
  String get dlsAddCustom;

  /// No description provided for @dlsAddCustomSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose an existing folder on this device'**
  String get dlsAddCustomSubtitle;

  /// No description provided for @dlsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get dlsAdd;

  /// No description provided for @dlsDefaultMarker.
  ///
  /// In en, this message translates to:
  /// **'Default directory'**
  String get dlsDefaultMarker;

  /// No description provided for @dlsDefaultSet.
  ///
  /// In en, this message translates to:
  /// **'Default directory updated'**
  String get dlsDefaultSet;

  /// No description provided for @dlsDirAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added'**
  String dlsDirAdded(String name);

  /// No description provided for @dlsWarning.
  ///
  /// In en, this message translates to:
  /// **'Uninstalling Yomou deletes all downloaded chapters and saved pages. Back up anything you want to keep.'**
  String get dlsWarning;

  /// No description provided for @dlsAvailable.
  ///
  /// In en, this message translates to:
  /// **'{size} available'**
  String dlsAvailable(String size);

  /// No description provided for @dlsNoStats.
  ///
  /// In en, this message translates to:
  /// **'Not available for this location'**
  String get dlsNoStats;

  /// No description provided for @dlsNoWritePermission.
  ///
  /// In en, this message translates to:
  /// **'Yomou can\'t write to this folder'**
  String get dlsNoWritePermission;

  /// No description provided for @dlsCellularConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow downloads over cellular network?'**
  String get dlsCellularConfirmTitle;

  /// No description provided for @dlsCellularConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You\'re on mobile data. Downloading chapters can use a lot of data.'**
  String get dlsCellularConfirmBody;

  /// No description provided for @dlsCellularAllowOnce.
  ///
  /// In en, this message translates to:
  /// **'Allow once'**
  String get dlsCellularAllowOnce;

  /// No description provided for @dlsCellularAllowAlways.
  ///
  /// In en, this message translates to:
  /// **'Allow always'**
  String get dlsCellularAllowAlways;

  /// No description provided for @dlsCellularDontAllow.
  ///
  /// In en, this message translates to:
  /// **'Don\'t allow'**
  String get dlsCellularDontAllow;

  /// No description provided for @dlsCellularBlocked.
  ///
  /// In en, this message translates to:
  /// **'Download skipped — mobile data downloads are off'**
  String get dlsCellularBlocked;

  /// No description provided for @dlgChapterCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter} other{{count} chapters}}'**
  String dlgChapterCount(int count);

  /// No description provided for @dlgSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String dlgSelectedCount(int count);

  /// No description provided for @dlgRemoveAll.
  ///
  /// In en, this message translates to:
  /// **'Remove all downloads'**
  String get dlgRemoveAll;

  /// No description provided for @dlgRemoveAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove all downloads?'**
  String get dlgRemoveAllTitle;

  /// No description provided for @dlgRemoveAllBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes every downloaded chapter from this device. It can\'t be undone.'**
  String get dlgRemoveAllBody;

  /// No description provided for @dlgRemoveSelectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove selected downloads?'**
  String get dlgRemoveSelectedTitle;

  /// No description provided for @dlgRemoveSelectedBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This deletes 1 downloaded chapter from this device.} other{This deletes {count} downloaded chapters from this device.}} It can\'t be undone.'**
  String dlgRemoveSelectedBody(int count);

  /// No description provided for @dlgSettingsItem.
  ///
  /// In en, this message translates to:
  /// **'Downloads settings'**
  String get dlgSettingsItem;

  /// No description provided for @dlgSettingsItemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Where chapters and saved pages are stored'**
  String get dlgSettingsItemSubtitle;

  /// No description provided for @dlgRead.
  ///
  /// In en, this message translates to:
  /// **'read'**
  String get dlgRead;

  /// No description provided for @dlgDownloadChannelName.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get dlgDownloadChannelName;

  /// No description provided for @dlgDownloadChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Progress and results for chapters being saved to this device'**
  String get dlgDownloadChannelDescription;

  /// No description provided for @dlgDownloadPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing download…'**
  String get dlgDownloadPreparing;

  /// No description provided for @dlgDownloadPreparingChapters.
  ///
  /// In en, this message translates to:
  /// **'Preparing {count} chapters…'**
  String dlgDownloadPreparingChapters(int count);

  /// No description provided for @dlgDownloadQueued.
  ///
  /// In en, this message translates to:
  /// **'Waiting to start'**
  String get dlgDownloadQueued;

  /// No description provided for @dlgDownloadPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get dlgDownloadPaused;

  /// No description provided for @dlgDownloadPages.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} pages'**
  String dlgDownloadPages(Object done, Object total);

  /// No description provided for @dlgDownloadChapterOf.
  ///
  /// In en, this message translates to:
  /// **'Chapter {done} of {total}'**
  String dlgDownloadChapterOf(Object done, Object total);

  /// No description provided for @dlgDownloadEta.
  ///
  /// In en, this message translates to:
  /// **'~{minutes} min left'**
  String dlgDownloadEta(int minutes);

  /// No description provided for @dlgDownloadComplete.
  ///
  /// In en, this message translates to:
  /// **'Download complete'**
  String get dlgDownloadComplete;

  /// No description provided for @dlgDownloadCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'{done} chapters saved to this device'**
  String dlgDownloadCompleteBody(int done);

  /// No description provided for @dlgDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get dlgDownloadFailed;

  /// No description provided for @dlgDownloadCancelled.
  ///
  /// In en, this message translates to:
  /// **'Download cancelled'**
  String get dlgDownloadCancelled;

  /// No description provided for @dlgDownloadPartialBody.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} chapters saved'**
  String dlgDownloadPartialBody(int done, int total);

  /// No description provided for @dlgDownloadResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get dlgDownloadResume;

  /// No description provided for @dlgDownloadPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get dlgDownloadPause;

  /// No description provided for @dlgDownloadCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get dlgDownloadCancel;

  /// No description provided for @dlgDownloadCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this download?'**
  String get dlgDownloadCancelTitle;

  /// No description provided for @dlgDownloadCancelBody.
  ///
  /// In en, this message translates to:
  /// **'{saved} of {total} chapters are already saved and will stay on this device. The rest will not be downloaded.'**
  String dlgDownloadCancelBody(int saved, int total);

  /// No description provided for @dlgDownloadRemoveJob.
  ///
  /// In en, this message translates to:
  /// **'Remove from list'**
  String get dlgDownloadRemoveJob;

  /// No description provided for @dlgInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get dlgInProgress;

  /// No description provided for @dlgQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get dlgQueued;

  /// No description provided for @dlgFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get dlgFailed;

  /// No description provided for @dlgQueuedDownload.
  ///
  /// In en, this message translates to:
  /// **'Queued {count} chapters for download'**
  String dlgQueuedDownload(int count);

  /// No description provided for @dlgAlreadyDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Already downloaded'**
  String get dlgAlreadyDownloaded;

  /// No description provided for @dlgDownloadNothingQueued.
  ///
  /// In en, this message translates to:
  /// **'Nothing to download'**
  String get dlgDownloadNothingQueued;

  /// No description provided for @settingsNewChapters.
  ///
  /// In en, this message translates to:
  /// **'Check for new chapters'**
  String get settingsNewChapters;

  /// No description provided for @settingsNewChaptersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Look for updates, Notifications settings'**
  String get settingsNewChaptersSubtitle;

  /// No description provided for @settingsServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get settingsServices;

  /// No description provided for @settingsServicesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Suggestions, Synchronization, Tracking'**
  String get settingsServicesSubtitle;

  /// No description provided for @settingsServicesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Nothing to configure yet'**
  String get settingsServicesUnavailable;

  /// No description provided for @settingsBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get settingsBackup;

  /// No description provided for @settingsBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create or restore a backup, Periodic backups'**
  String get settingsBackupSubtitle;

  /// No description provided for @settingsAccountsSync.
  ///
  /// In en, this message translates to:
  /// **'Accounts and sync'**
  String get settingsAccountsSync;

  /// No description provided for @settingsAccountsSyncSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud backup, Sign in'**
  String get settingsAccountsSyncSubtitle;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsAboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsAboutVersion;

  /// No description provided for @settingsAboutBuild.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get settingsAboutBuild;

  /// No description provided for @settingsAboutPackage.
  ///
  /// In en, this message translates to:
  /// **'Package'**
  String get settingsAboutPackage;

  /// No description provided for @settingsAboutPlatform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get settingsAboutPlatform;

  /// No description provided for @aboutCheckForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get aboutCheckForUpdates;

  /// No description provided for @aboutCheckingForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get aboutCheckingForUpdates;

  /// No description provided for @aboutNoUpdate.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the latest version'**
  String get aboutNoUpdate;

  /// No description provided for @aboutChangelog.
  ///
  /// In en, this message translates to:
  /// **'Changelog'**
  String get aboutChangelog;

  /// No description provided for @aboutChangelogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Changes history for recently released versions'**
  String get aboutChangelogSubtitle;

  /// No description provided for @aboutNoChangelog.
  ///
  /// In en, this message translates to:
  /// **'No release notes for this version'**
  String get aboutNoChangelog;

  /// No description provided for @aboutSourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get aboutSourceCode;

  /// No description provided for @aboutReportBug.
  ///
  /// In en, this message translates to:
  /// **'Report a bug'**
  String get aboutReportBug;

  /// No description provided for @settingsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get settingsSearchHint;

  /// No description provided for @settingsSearchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No settings match'**
  String get settingsSearchNoResults;

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @appearanceColorScheme.
  ///
  /// In en, this message translates to:
  /// **'Color Scheme'**
  String get appearanceColorScheme;

  /// No description provided for @appearanceSectionThemeOptions.
  ///
  /// In en, this message translates to:
  /// **'Theme Options'**
  String get appearanceSectionThemeOptions;

  /// No description provided for @appearanceSectionEffects.
  ///
  /// In en, this message translates to:
  /// **'Effects'**
  String get appearanceSectionEffects;

  /// No description provided for @appearanceSectionMangaList.
  ///
  /// In en, this message translates to:
  /// **'Manga List'**
  String get appearanceSectionMangaList;

  /// No description provided for @appearanceSectionMainScreen.
  ///
  /// In en, this message translates to:
  /// **'Main Screen'**
  String get appearanceSectionMainScreen;

  /// No description provided for @appearanceNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get appearanceNone;

  /// No description provided for @appearanceThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Color mode'**
  String get appearanceThemeTitle;

  /// No description provided for @appearanceThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get appearanceThemeSystem;

  /// No description provided for @appearanceThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceThemeLight;

  /// No description provided for @appearanceThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceThemeDark;

  /// No description provided for @appearanceAmoledBlack.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get appearanceAmoledBlack;

  /// No description provided for @appearanceAmoledBlackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Uses less power on AMOLED screens'**
  String get appearanceAmoledBlackSubtitle;

  /// No description provided for @appearanceLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get appearanceLanguageTitle;

  /// No description provided for @appearanceFrostedGlass.
  ///
  /// In en, this message translates to:
  /// **'Frosted glass'**
  String get appearanceFrostedGlass;

  /// No description provided for @appearanceFrostedGlassSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Frosted blur on the nav bar, reader controls and floating buttons'**
  String get appearanceFrostedGlassSubtitle;

  /// No description provided for @appearanceReduceMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get appearanceReduceMotion;

  /// No description provided for @appearanceReduceMotionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Skip decorative animation, like the hero sheen and the loading shimmer'**
  String get appearanceReduceMotionSubtitle;

  /// No description provided for @appearanceHaptics.
  ///
  /// In en, this message translates to:
  /// **'Haptics'**
  String get appearanceHaptics;

  /// No description provided for @appearanceHapticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A tap back when you switch tabs, favourite a title or finish a chapter'**
  String get appearanceHapticsSubtitle;

  /// No description provided for @languageFollowSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get languageFollowSystem;

  /// No description provided for @languageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @languageEs.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageEs;

  /// No description provided for @languageFr.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get languageFr;

  /// No description provided for @languageDe.
  ///
  /// In en, this message translates to:
  /// **'Deutsch'**
  String get languageDe;

  /// No description provided for @languagePt.
  ///
  /// In en, this message translates to:
  /// **'Português'**
  String get languagePt;

  /// No description provided for @languageIt.
  ///
  /// In en, this message translates to:
  /// **'Italiano'**
  String get languageIt;

  /// No description provided for @languageRu.
  ///
  /// In en, this message translates to:
  /// **'Русский'**
  String get languageRu;

  /// No description provided for @languageJa.
  ///
  /// In en, this message translates to:
  /// **'日本語'**
  String get languageJa;

  /// No description provided for @languageKo.
  ///
  /// In en, this message translates to:
  /// **'한국어'**
  String get languageKo;

  /// No description provided for @languageZh.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get languageZh;

  /// No description provided for @languageAr.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageAr;

  /// No description provided for @languageHi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get languageHi;

  /// No description provided for @appearanceListModeTitle.
  ///
  /// In en, this message translates to:
  /// **'List mode'**
  String get appearanceListModeTitle;

  /// No description provided for @listModeGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get listModeGrid;

  /// No description provided for @listModeList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get listModeList;

  /// No description provided for @appearanceGridSize.
  ///
  /// In en, this message translates to:
  /// **'Grid size: {percent}%'**
  String appearanceGridSize(int percent);

  /// No description provided for @appearanceGridSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Grid size'**
  String get appearanceGridSizeTitle;

  /// No description provided for @appearanceDisplaySizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Display size'**
  String get appearanceDisplaySizeTitle;

  /// No description provided for @appearanceQuickFilters.
  ///
  /// In en, this message translates to:
  /// **'Show quick filters'**
  String get appearanceQuickFilters;

  /// No description provided for @appearanceQuickFiltersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Provides the ability to filter manga lists by certain parameters'**
  String get appearanceQuickFiltersSubtitle;

  /// No description provided for @appearanceReadingProgress.
  ///
  /// In en, this message translates to:
  /// **'Show reading progress indicators'**
  String get appearanceReadingProgress;

  /// No description provided for @appearanceReadingProgressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Percent read'**
  String get appearanceReadingProgressSubtitle;

  /// No description provided for @appearanceBadges.
  ///
  /// In en, this message translates to:
  /// **'Badges in lists'**
  String get appearanceBadges;

  /// No description provided for @appearanceBadgesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Saved manga, Favorites'**
  String get appearanceBadgesSubtitle;

  /// No description provided for @appearanceDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get appearanceDetails;

  /// No description provided for @appearanceCollapseDescription.
  ///
  /// In en, this message translates to:
  /// **'Collapse long description'**
  String get appearanceCollapseDescription;

  /// No description provided for @appearancePagesThumbnails.
  ///
  /// In en, this message translates to:
  /// **'Show pages thumbnails'**
  String get appearancePagesThumbnails;

  /// No description provided for @appearancePagesThumbnailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enable the \'Pages\' tab on the details screen'**
  String get appearancePagesThumbnailsSubtitle;

  /// No description provided for @appearanceDefaultTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Default tab'**
  String get appearanceDefaultTabTitle;

  /// No description provided for @appearanceSearchSuggestionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Search suggestions'**
  String get appearanceSearchSuggestionsTitle;

  /// No description provided for @appearanceMainSectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Main screen sections'**
  String get appearanceMainSectionsTitle;

  /// No description provided for @appearanceMainSectionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Categories to show in the main screen'**
  String get appearanceMainSectionsSubtitle;

  /// No description provided for @appearanceFloatingContinue.
  ///
  /// In en, this message translates to:
  /// **'Show floating Continue button'**
  String get appearanceFloatingContinue;

  /// No description provided for @appearanceNavLabels.
  ///
  /// In en, this message translates to:
  /// **'Show labels in navigation bar'**
  String get appearanceNavLabels;

  /// No description provided for @appearanceFloatingNav.
  ///
  /// In en, this message translates to:
  /// **'Floating navigation bar'**
  String get appearanceFloatingNav;

  /// No description provided for @appearancePinNav.
  ///
  /// In en, this message translates to:
  /// **'Pin navigation UI'**
  String get appearancePinNav;

  /// No description provided for @appearancePinNavSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Do not hide navigation bar and search view on scroll'**
  String get appearancePinNavSubtitle;

  /// No description provided for @appearanceExitConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Exit confirmation'**
  String get appearanceExitConfirmation;

  /// No description provided for @appearanceExitConfirmationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Press Back twice to exit the app'**
  String get appearanceExitConfirmationSubtitle;

  /// No description provided for @appearanceRecentShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Show recent manga shortcuts'**
  String get appearanceRecentShortcuts;

  /// No description provided for @appearanceHideNsfwShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Hide NSFW from shortcuts'**
  String get appearanceHideNsfwShortcuts;

  /// No description provided for @appearancePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get appearancePrivacy;

  /// No description provided for @appearanceProtectApp.
  ///
  /// In en, this message translates to:
  /// **'Protect the app'**
  String get appearanceProtectApp;

  /// No description provided for @appearanceProtectAppSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Require authentication to open Yomou'**
  String get appearanceProtectAppSubtitle;

  /// No description provided for @appearanceScreenshotPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Screenshot policy'**
  String get appearanceScreenshotPolicyTitle;

  /// No description provided for @screenshotPolicyAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get screenshotPolicyAllow;

  /// No description provided for @screenshotPolicyBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get screenshotPolicyBlock;

  /// No description provided for @appLockEnterTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter PIN'**
  String get appLockEnterTitle;

  /// No description provided for @appLockEnterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your 4-digit PIN to open Yomou'**
  String get appLockEnterSubtitle;

  /// No description provided for @appLockSetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set PIN'**
  String get appLockSetTitle;

  /// No description provided for @appLockSetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a 4-digit PIN to protect the app'**
  String get appLockSetSubtitle;

  /// No description provided for @appLockVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter current PIN'**
  String get appLockVerifyTitle;

  /// No description provided for @appLockVerifySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm your current PIN'**
  String get appLockVerifySubtitle;

  /// No description provided for @appLockWrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN, try again'**
  String get appLockWrongPin;

  /// No description provided for @appLockCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get appLockCancel;

  /// No description provided for @appLockUseBiometric.
  ///
  /// In en, this message translates to:
  /// **'Use biometrics'**
  String get appLockUseBiometric;

  /// No description provided for @appLockBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock Yomou'**
  String get appLockBiometricReason;

  /// No description provided for @appLockBiometricUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock is not available on this device'**
  String get appLockBiometricUnavailable;

  /// No description provided for @appearanceBiometricUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock with biometrics'**
  String get appearanceBiometricUnlock;

  /// No description provided for @appearanceBiometricUnlockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint or face to unlock the app'**
  String get appearanceBiometricUnlockSubtitle;

  /// No description provided for @appearanceAppLockTimeout.
  ///
  /// In en, this message translates to:
  /// **'Lock timeout'**
  String get appearanceAppLockTimeout;

  /// No description provided for @appLockTimeoutImmediately.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get appLockTimeoutImmediately;

  /// No description provided for @appLockTimeoutMinute.
  ///
  /// In en, this message translates to:
  /// **'After 1 minute'**
  String get appLockTimeoutMinute;

  /// No description provided for @appLockTimeoutMinutes5.
  ///
  /// In en, this message translates to:
  /// **'After 5 minutes'**
  String get appLockTimeoutMinutes5;

  /// No description provided for @appLockTimeoutMinutes15.
  ///
  /// In en, this message translates to:
  /// **'After 15 minutes'**
  String get appLockTimeoutMinutes15;

  /// No description provided for @appLockTimeoutMinutesN.
  ///
  /// In en, this message translates to:
  /// **'After {minutes} minutes'**
  String appLockTimeoutMinutesN(int minutes);

  /// No description provided for @appLockLockNow.
  ///
  /// In en, this message translates to:
  /// **'Lock app'**
  String get appLockLockNow;

  /// No description provided for @homeRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get homeRecent;

  /// No description provided for @suggestionHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get suggestionHistory;

  /// No description provided for @suggestionTrending.
  ///
  /// In en, this message translates to:
  /// **'Trending'**
  String get suggestionTrending;

  /// No description provided for @suggestionNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get suggestionNew;

  /// No description provided for @suggestionPopular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get suggestionPopular;

  /// No description provided for @defaultTabLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used'**
  String get defaultTabLastUsed;

  /// No description provided for @defaultTabHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get defaultTabHistory;

  /// No description provided for @defaultTabFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get defaultTabFavorites;

  /// No description provided for @defaultTabSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get defaultTabSuggestions;

  /// No description provided for @defaultTabExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get defaultTabExplore;

  /// No description provided for @defaultTabUpdates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get defaultTabUpdates;

  /// No description provided for @favoritesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search favorites'**
  String get favoritesSearchHint;

  /// No description provided for @favoritesCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load favorites'**
  String get favoritesCouldNotLoad;

  /// No description provided for @favoritesNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No favorites match your search'**
  String get favoritesNoMatch;

  /// No description provided for @favoritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get favoritesEmpty;

  /// No description provided for @favoritesEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on any manga to add it here.'**
  String get favoritesEmptySubtitle;

  /// No description provided for @bookmarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarksTitle;

  /// No description provided for @deleteBookmarkTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete bookmark?'**
  String get deleteBookmarkTitle;

  /// No description provided for @bookmarkPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String bookmarkPage(int page);

  /// No description provided for @bookmarkItem.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" • page {page}'**
  String bookmarkItem(Object title, int page);

  /// No description provided for @bookmarksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet'**
  String get bookmarksEmpty;

  /// No description provided for @bookmarksEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bookmark pages while reading to save them here'**
  String get bookmarksEmptySubtitle;

  /// No description provided for @deleteBookmarkTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete bookmark'**
  String get deleteBookmarkTooltip;

  /// No description provided for @removeDownloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove download?'**
  String get removeDownloadTitle;

  /// No description provided for @removeDownloadContent.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be deleted from your device.'**
  String removeDownloadContent(Object title);

  /// No description provided for @downloadsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No downloaded chapters yet'**
  String get downloadsEmpty;

  /// No description provided for @downloadsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Download chapters in the reader to read offline'**
  String get downloadsEmptySubtitle;

  /// No description provided for @chapterNum.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number}'**
  String chapterNum(Object number);

  /// No description provided for @downloadsPagesDate.
  ///
  /// In en, this message translates to:
  /// **'{pages} pages • {date}'**
  String downloadsPagesDate(int pages, Object date);

  /// No description provided for @removeDownloadTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove download'**
  String get removeDownloadTooltip;

  /// No description provided for @exploreLocalStorage.
  ///
  /// In en, this message translates to:
  /// **'Local storage'**
  String get exploreLocalStorage;

  /// No description provided for @exploreRandom.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get exploreRandom;

  /// No description provided for @exploreManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get exploreManage;

  /// No description provided for @exploreMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get exploreMore;

  /// No description provided for @featuredManga.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get featuredManga;

  /// No description provided for @readNow.
  ///
  /// In en, this message translates to:
  /// **'Read now'**
  String get readNow;

  /// No description provided for @manageSources.
  ///
  /// In en, this message translates to:
  /// **'Manage sources'**
  String get manageSources;

  /// No description provided for @incognitoMode.
  ///
  /// In en, this message translates to:
  /// **'Incognito mode'**
  String get incognitoMode;

  /// No description provided for @offlineMode.
  ///
  /// In en, this message translates to:
  /// **'Offline mode'**
  String get offlineMode;

  /// No description provided for @offlineModeHint.
  ///
  /// In en, this message translates to:
  /// **'Only downloads and local sources'**
  String get offlineModeHint;

  /// No description provided for @incognitoNoSaveHint.
  ///
  /// In en, this message translates to:
  /// **'Your reading progress will not be saved'**
  String get incognitoNoSaveHint;

  /// No description provided for @noRandomRightNow.
  ///
  /// In en, this message translates to:
  /// **'No manga available for Random right now'**
  String get noRandomRightNow;

  /// No description provided for @couldNotFindRandom.
  ///
  /// In en, this message translates to:
  /// **'Could not find a random manga'**
  String get couldNotFindRandom;

  /// No description provided for @historyClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get historyClearTitle;

  /// No description provided for @historyClearLastHours.
  ///
  /// In en, this message translates to:
  /// **'Last 2 hours'**
  String get historyClearLastHours;

  /// No description provided for @historyClearToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get historyClearToday;

  /// No description provided for @historyClearNotFavorites.
  ///
  /// In en, this message translates to:
  /// **'Not in favorites'**
  String get historyClearNotFavorites;

  /// No description provided for @historyClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all history'**
  String get historyClearAll;

  /// No description provided for @historyClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get historyClear;

  /// No description provided for @historyUpdated.
  ///
  /// In en, this message translates to:
  /// **'History updated'**
  String get historyUpdated;

  /// No description provided for @historyListMode.
  ///
  /// In en, this message translates to:
  /// **'List mode'**
  String get historyListMode;

  /// No description provided for @historyCompactMode.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get historyCompactMode;

  /// No description provided for @historyDetailsMode.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get historyDetailsMode;

  /// No description provided for @historyGridSize.
  ///
  /// In en, this message translates to:
  /// **'Grid size'**
  String get historyGridSize;

  /// No description provided for @historyGridSizeColumns.
  ///
  /// In en, this message translates to:
  /// **'{columns} Columns'**
  String historyGridSizeColumns(int columns);

  /// No description provided for @favoritesGridSize.
  ///
  /// In en, this message translates to:
  /// **'Grid size'**
  String get favoritesGridSize;

  /// No description provided for @favoritesGridSizeColumns.
  ///
  /// In en, this message translates to:
  /// **'{columns} Columns'**
  String favoritesGridSizeColumns(int columns);

  /// No description provided for @historySortingOrder.
  ///
  /// In en, this message translates to:
  /// **'Sorting order'**
  String get historySortingOrder;

  /// No description provided for @historySortAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get historySortAdded;

  /// No description provided for @historySortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest'**
  String get historySortOldest;

  /// No description provided for @historySortProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get historySortProgress;

  /// No description provided for @historySortUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get historySortUnread;

  /// No description provided for @historySortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get historySortName;

  /// No description provided for @historySortNameReversed.
  ///
  /// In en, this message translates to:
  /// **'Name reversed'**
  String get historySortNameReversed;

  /// No description provided for @historySortNewChapters.
  ///
  /// In en, this message translates to:
  /// **'New chapters'**
  String get historySortNewChapters;

  /// No description provided for @historySortLastRead.
  ///
  /// In en, this message translates to:
  /// **'Last read'**
  String get historySortLastRead;

  /// No description provided for @historySortLongAgo.
  ///
  /// In en, this message translates to:
  /// **'Long time ago read'**
  String get historySortLongAgo;

  /// No description provided for @historySortUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get historySortUpdated;

  /// No description provided for @historyGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get historyGroup;

  /// No description provided for @historyListOptions.
  ///
  /// In en, this message translates to:
  /// **'List options'**
  String get historyListOptions;

  /// No description provided for @historyStatistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get historyStatistics;

  /// No description provided for @readingStatistics.
  ///
  /// In en, this message translates to:
  /// **'Reading statistics'**
  String get readingStatistics;

  /// No description provided for @statsTimeDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get statsTimeDay;

  /// No description provided for @statsTimeWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get statsTimeWeek;

  /// No description provided for @statsTimeMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get statsTimeMonth;

  /// No description provided for @statsTimeThreeMonths.
  ///
  /// In en, this message translates to:
  /// **'Three months'**
  String get statsTimeThreeMonths;

  /// No description provided for @statsTimeYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get statsTimeYear;

  /// No description provided for @statsTimeAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get statsTimeAllTime;

  /// No description provided for @statsFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get statsFavorites;

  /// No description provided for @statsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get statsAll;

  /// No description provided for @statsReadingTime.
  ///
  /// In en, this message translates to:
  /// **'Reading time'**
  String get statsReadingTime;

  /// No description provided for @statsTrendVs.
  ///
  /// In en, this message translates to:
  /// **'{change} vs {period}'**
  String statsTrendVs(String change, String period);

  /// No description provided for @statsDailyAverage.
  ///
  /// In en, this message translates to:
  /// **'≈ {minutes}m a day'**
  String statsDailyAverage(num minutes);

  /// No description provided for @statsDayStreak.
  ///
  /// In en, this message translates to:
  /// **'Day streak'**
  String get statsDayStreak;

  /// No description provided for @statsDayWord.
  ///
  /// In en, this message translates to:
  /// **'day'**
  String get statsDayWord;

  /// No description provided for @statsDaysWord.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get statsDaysWord;

  /// No description provided for @statsOneDayTracked.
  ///
  /// In en, this message translates to:
  /// **'1 day tracked'**
  String get statsOneDayTracked;

  /// No description provided for @statsDaysTracked.
  ///
  /// In en, this message translates to:
  /// **'{count} days tracked'**
  String statsDaysTracked(num count);

  /// No description provided for @statsDaysCount.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String statsDaysCount(num count);

  /// No description provided for @statsBestDays.
  ///
  /// In en, this message translates to:
  /// **'Best {count} days'**
  String statsBestDays(num count);

  /// No description provided for @statsPages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get statsPages;

  /// No description provided for @statsChaptersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} chapters'**
  String statsChaptersCount(String count);

  /// No description provided for @statsSeries.
  ///
  /// In en, this message translates to:
  /// **'series'**
  String get statsSeries;

  /// No description provided for @statsSessions.
  ///
  /// In en, this message translates to:
  /// **'sessions'**
  String get statsSessions;

  /// No description provided for @statsPerSession.
  ///
  /// In en, this message translates to:
  /// **'per session'**
  String get statsPerSession;

  /// No description provided for @statsLastSevenDays.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get statsLastSevenDays;

  /// No description provided for @statsDaysSummary.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m · {active} of 7 days'**
  String statsDaysSummary(num minutes, num active);

  /// No description provided for @statsPeak.
  ///
  /// In en, this message translates to:
  /// **'Peak · {day}'**
  String statsPeak(String day);

  /// No description provided for @statsMinutesPerDay.
  ///
  /// In en, this message translates to:
  /// **'minutes read per day'**
  String get statsMinutesPerDay;

  /// No description provided for @statsTopSeries.
  ///
  /// In en, this message translates to:
  /// **'Top series'**
  String get statsTopSeries;

  /// No description provided for @statsSeriesRead.
  ///
  /// In en, this message translates to:
  /// **'{count} series read'**
  String statsSeriesRead(num count);

  /// No description provided for @statsMoreSeriesWithDuration.
  ///
  /// In en, this message translates to:
  /// **'+ {count} more series · {duration}'**
  String statsMoreSeriesWithDuration(num count, String duration);

  /// No description provided for @statsFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get statsFinished;

  /// No description provided for @statsChapterShort.
  ///
  /// In en, this message translates to:
  /// **'{count} ch'**
  String statsChapterShort(String count);

  /// No description provided for @statsOneChapter.
  ///
  /// In en, this message translates to:
  /// **'1 chapter'**
  String get statsOneChapter;

  /// No description provided for @statsCompareYesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get statsCompareYesterday;

  /// No description provided for @statsCompareWeek.
  ///
  /// In en, this message translates to:
  /// **'last week'**
  String get statsCompareWeek;

  /// No description provided for @statsCompareMonth.
  ///
  /// In en, this message translates to:
  /// **'last month'**
  String get statsCompareMonth;

  /// No description provided for @statsCompareYear.
  ///
  /// In en, this message translates to:
  /// **'last year'**
  String get statsCompareYear;

  /// No description provided for @statsCompareAllTime.
  ///
  /// In en, this message translates to:
  /// **'all time'**
  String get statsCompareAllTime;

  /// No description provided for @statsOtherManga.
  ///
  /// In en, this message translates to:
  /// **'Other manga'**
  String get statsOtherManga;

  /// No description provided for @statsMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes'**
  String statsMinutes(num minutes);

  /// No description provided for @statsMinute.
  ///
  /// In en, this message translates to:
  /// **'1 minute'**
  String get statsMinute;

  /// No description provided for @statsTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get statsTotal;

  /// No description provided for @statsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No reading yet'**
  String get statsEmptyTitle;

  /// No description provided for @statsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Time you spend reading will show up here once you start a chapter.'**
  String get statsEmptySubtitle;

  /// No description provided for @statsClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear statistics?'**
  String get statsClearTitle;

  /// No description provided for @statsClearMessage.
  ///
  /// In en, this message translates to:
  /// **'This removes all recorded reading time and the chapter log used for the charts. Your library is untouched.'**
  String get statsClearMessage;

  /// No description provided for @statsClear.
  ///
  /// In en, this message translates to:
  /// **'Clear statistics'**
  String get statsClear;

  /// No description provided for @statsCleared.
  ///
  /// In en, this message translates to:
  /// **'Statistics cleared'**
  String get statsCleared;

  /// No description provided for @historyOnDevice.
  ///
  /// In en, this message translates to:
  /// **'On device'**
  String get historyOnDevice;

  /// No description provided for @historyNewChapters.
  ///
  /// In en, this message translates to:
  /// **'New chapters'**
  String get historyNewChapters;

  /// No description provided for @historyCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get historyCompleted;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No reading history found'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manga you read will appear here.'**
  String get historyEmptySubtitle;

  /// No description provided for @historyGroupToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get historyGroupToday;

  /// No description provided for @historyGroupYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get historyGroupYesterday;

  /// No description provided for @historyGroupDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} days ago'**
  String historyGroupDaysAgo(Object count);

  /// No description provided for @historyGroupRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get historyGroupRest;

  /// No description provided for @historyLastReadChapter.
  ///
  /// In en, this message translates to:
  /// **'Last read: Chapter {chapter}'**
  String historyLastReadChapter(Object chapter);

  /// No description provided for @historyChapterShort.
  ///
  /// In en, this message translates to:
  /// **'Ch. {chapter}'**
  String historyChapterShort(Object chapter);

  /// No description provided for @searchEverywhereBusy.
  ///
  /// In en, this message translates to:
  /// **'Searching \"{tag}\" everywhere...'**
  String searchEverywhereBusy(Object tag);

  /// No description provided for @searchOnSource.
  ///
  /// In en, this message translates to:
  /// **'Search on {source}'**
  String searchOnSource(Object source);

  /// No description provided for @searchEverywhere.
  ///
  /// In en, this message translates to:
  /// **'Search everywhere'**
  String get searchEverywhere;

  /// No description provided for @sourceNotSupported.
  ///
  /// In en, this message translates to:
  /// **'This source is not supported from here.'**
  String get sourceNotSupported;

  /// No description provided for @contentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Content unavailable'**
  String get contentUnavailable;

  /// No description provided for @contentUnavailableBody1.
  ///
  /// In en, this message translates to:
  /// **'This manga\'s source is not installed on this device.'**
  String get contentUnavailableBody1;

  /// No description provided for @contentUnavailableBody2.
  ///
  /// In en, this message translates to:
  /// **'Alternatives searches the other enabled sources for the same title, so you can carry on reading where you left off.'**
  String get contentUnavailableBody2;

  /// No description provided for @findOnOtherSources.
  ///
  /// In en, this message translates to:
  /// **'Find on other sources'**
  String get findOnOtherSources;

  /// No description provided for @chapterStatusReadDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Read • Downloaded'**
  String get chapterStatusReadDownloaded;

  /// No description provided for @chapterStatusRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get chapterStatusRead;

  /// No description provided for @chapterStatusDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get chapterStatusDownloaded;

  /// No description provided for @downloadedChaptersCount.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {count} chapter(s)'**
  String downloadedChaptersCount(int count);

  /// No description provided for @deletedSelectedDownloads.
  ///
  /// In en, this message translates to:
  /// **'Deleted selected downloads'**
  String get deletedSelectedDownloads;

  /// No description provided for @pagesHintStartReading.
  ///
  /// In en, this message translates to:
  /// **'Start reading to see pages'**
  String get pagesHintStartReading;

  /// No description provided for @pagesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No pages available'**
  String get pagesUnavailable;

  /// No description provided for @mangaDetailBookmarkItem.
  ///
  /// In en, this message translates to:
  /// **'{title} • Page {page}'**
  String mangaDetailBookmarkItem(Object title, int page);

  /// No description provided for @clearUpdates.
  ///
  /// In en, this message translates to:
  /// **'Clear updates'**
  String get clearUpdates;

  /// No description provided for @clearUpdatesPrompt.
  ///
  /// In en, this message translates to:
  /// **'Clear all update history permanently?'**
  String get clearUpdatesPrompt;

  /// No description provided for @clearNewChaptersCounters.
  ///
  /// In en, this message translates to:
  /// **'Also clear information about new chapters'**
  String get clearNewChaptersCounters;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @noNote.
  ///
  /// In en, this message translates to:
  /// **'No note'**
  String get noNote;

  /// No description provided for @selectRange.
  ///
  /// In en, this message translates to:
  /// **'Select range'**
  String get selectRange;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @deselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get deselectAll;

  /// No description provided for @toggleRead.
  ///
  /// In en, this message translates to:
  /// **'Toggle read'**
  String get toggleRead;

  /// No description provided for @detailDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get detailDownload;

  /// No description provided for @removeFromHistory.
  ///
  /// In en, this message translates to:
  /// **'Remove from history'**
  String get removeFromHistory;

  /// No description provided for @favorited.
  ///
  /// In en, this message translates to:
  /// **'Favorited'**
  String get favorited;

  /// No description provided for @favorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get favorite;

  /// No description provided for @chapterOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Chapter {current} of {total}'**
  String chapterOfTotal(int current, int total);

  /// No description provided for @chaptersCount.
  ///
  /// In en, this message translates to:
  /// **'{total} chapters'**
  String chaptersCount(int total);

  /// No description provided for @detailSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get detailSource;

  /// No description provided for @detailAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get detailAuthor;

  /// No description provided for @detailTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get detailTranslation;

  /// No description provided for @detailYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get detailYear;

  /// No description provided for @detailState.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get detailState;

  /// No description provided for @searchChapters.
  ///
  /// In en, this message translates to:
  /// **'Find chapter'**
  String get searchChapters;

  /// No description provided for @chaptersGridView.
  ///
  /// In en, this message translates to:
  /// **'Chapters grid view'**
  String get chaptersGridView;

  /// No description provided for @gridSize.
  ///
  /// In en, this message translates to:
  /// **'Grid size'**
  String get gridSize;

  /// No description provided for @detailChapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get detailChapters;

  /// No description provided for @detailProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get detailProgress;

  /// No description provided for @detailOnDevice.
  ///
  /// In en, this message translates to:
  /// **'On Device'**
  String get detailOnDevice;

  /// No description provided for @detailReverseOrder.
  ///
  /// In en, this message translates to:
  /// **'Reverse order'**
  String get detailReverseOrder;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @noDescription.
  ///
  /// In en, this message translates to:
  /// **'No description available.'**
  String get noDescription;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @relatedManga.
  ///
  /// In en, this message translates to:
  /// **'Related manga'**
  String get relatedManga;

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get showAll;

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @readAction.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get readAction;

  /// Compact chapter label for a list row. The full word is too heavy at list weight, so the row abbreviates it and lets the metadata carry the detail.
  ///
  /// In en, this message translates to:
  /// **'Ch.{number}'**
  String chapterNumShort(Object number);

  /// No description provided for @detailTabChapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get detailTabChapters;

  /// No description provided for @detailTabPages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get detailTabPages;

  /// No description provided for @chapterDateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get chapterDateToday;

  /// No description provided for @chapterDateYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get chapterDateYesterday;

  /// No description provided for @chapterDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days} days ago'**
  String chapterDaysAgo(int days);

  /// No description provided for @mangaDetailBookmarksEmpty.
  ///
  /// In en, this message translates to:
  /// **'You can create bookmarks while reading manga.'**
  String get mangaDetailBookmarksEmpty;

  /// No description provided for @colorCorrection.
  ///
  /// In en, this message translates to:
  /// **'Color correction'**
  String get colorCorrection;

  /// No description provided for @filterBrightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get filterBrightness;

  /// No description provided for @filterContrast.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get filterContrast;

  /// No description provided for @filterSepia.
  ///
  /// In en, this message translates to:
  /// **'Sepia'**
  String get filterSepia;

  /// No description provided for @filterWarmth.
  ///
  /// In en, this message translates to:
  /// **'Warmth'**
  String get filterWarmth;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @readerPageSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Page saved to {path}'**
  String readerPageSavedTo(Object path);

  /// No description provided for @readerFailedToSavePage.
  ///
  /// In en, this message translates to:
  /// **'Failed to save page'**
  String get readerFailedToSavePage;

  /// No description provided for @readerCurrentChapter.
  ///
  /// In en, this message translates to:
  /// **'Current chapter'**
  String get readerCurrentChapter;

  /// No description provided for @readerCancelDownload.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get readerCancelDownload;

  /// No description provided for @readerDownloadChapter.
  ///
  /// In en, this message translates to:
  /// **'Download chapter'**
  String get readerDownloadChapter;

  /// No description provided for @readerPagesLoading.
  ///
  /// In en, this message translates to:
  /// **'Pages loading...'**
  String get readerPagesLoading;

  /// No description provided for @readerFailedToLoadBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Failed to load bookmarks'**
  String get readerFailedToLoadBookmarks;

  /// No description provided for @readerBookmarksHint.
  ///
  /// In en, this message translates to:
  /// **'Bookmark pages while reading to save them here'**
  String get readerBookmarksHint;

  /// No description provided for @readerNoDownloads.
  ///
  /// In en, this message translates to:
  /// **'No downloaded chapters yet'**
  String get readerNoDownloads;

  /// No description provided for @readerRemoveBookmarkTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark?'**
  String get readerRemoveBookmarkTitle;

  /// No description provided for @readerBookmarkLine.
  ///
  /// In en, this message translates to:
  /// **'{title} • Page {page}'**
  String readerBookmarkLine(Object title, int page);

  /// No description provided for @readerChapterNotFound.
  ///
  /// In en, this message translates to:
  /// **'Chapter not found'**
  String get readerChapterNotFound;

  /// No description provided for @readerChaptersTitle.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get readerChaptersTitle;

  /// No description provided for @readerSavePage.
  ///
  /// In en, this message translates to:
  /// **'Save page'**
  String get readerSavePage;

  /// No description provided for @readerRemoveBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get readerRemoveBookmark;

  /// No description provided for @readerAddBookmark.
  ///
  /// In en, this message translates to:
  /// **'Add bookmark'**
  String get readerAddBookmark;

  /// No description provided for @readerSectionReadingMode.
  ///
  /// In en, this message translates to:
  /// **'Reading mode'**
  String get readerSectionReadingMode;

  /// No description provided for @readerSectionOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get readerSectionOptions;

  /// No description provided for @readerTwoPagesLandscape.
  ///
  /// In en, this message translates to:
  /// **'Use two pages layout on landscape orientation (beta)'**
  String get readerTwoPagesLandscape;

  /// No description provided for @readerExperimental.
  ///
  /// In en, this message translates to:
  /// **'Experimental'**
  String get readerExperimental;

  /// No description provided for @readerRotateScreen.
  ///
  /// In en, this message translates to:
  /// **'Lock screen rotation'**
  String get readerRotateScreen;

  /// No description provided for @readerLandscapeOrientation.
  ///
  /// In en, this message translates to:
  /// **'Landscape orientation'**
  String get readerLandscapeOrientation;

  /// No description provided for @readerRotateToLandscape.
  ///
  /// In en, this message translates to:
  /// **'Rotate to landscape'**
  String get readerRotateToLandscape;

  /// No description provided for @readerAutoScroll.
  ///
  /// In en, this message translates to:
  /// **'Automatic scroll'**
  String get readerAutoScroll;

  /// No description provided for @readerContinuousScroll.
  ///
  /// In en, this message translates to:
  /// **'Continuous vertical scroll'**
  String get readerContinuousScroll;

  /// No description provided for @readerShowStatus.
  ///
  /// In en, this message translates to:
  /// **'Show reader status'**
  String get readerShowStatus;

  /// No description provided for @readerHideControlsStatus.
  ///
  /// In en, this message translates to:
  /// **'Show progress, battery and time when controls are hidden'**
  String get readerHideControlsStatus;

  /// No description provided for @readerPreferences.
  ///
  /// In en, this message translates to:
  /// **'Reader preferences'**
  String get readerPreferences;

  /// No description provided for @readerPreferencesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Two-page layout, auto-scroll, status bar and more'**
  String get readerPreferencesSubtitle;

  /// No description provided for @readerSectionTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get readerSectionTools;

  /// No description provided for @readerBrightnessContrastSepia.
  ///
  /// In en, this message translates to:
  /// **'Brightness, contrast, sepia'**
  String get readerBrightnessContrastSepia;

  /// No description provided for @readerAppPreferences.
  ///
  /// In en, this message translates to:
  /// **'App preferences'**
  String get readerAppPreferences;

  /// No description provided for @readerModeStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get readerModeStandard;

  /// No description provided for @readerModeRTL.
  ///
  /// In en, this message translates to:
  /// **'R-to-L'**
  String get readerModeRTL;

  /// No description provided for @readerModeVertical.
  ///
  /// In en, this message translates to:
  /// **'Vertical'**
  String get readerModeVertical;

  /// No description provided for @readerModeWebtoon.
  ///
  /// In en, this message translates to:
  /// **'Webtoon'**
  String get readerModeWebtoon;

  /// No description provided for @readerRememberedNote.
  ///
  /// In en, this message translates to:
  /// **'The chosen configuration will be remembered for this manga.'**
  String get readerRememberedNote;

  /// No description provided for @readerFailedLoadChapterPages.
  ///
  /// In en, this message translates to:
  /// **'Failed to load chapter pages'**
  String get readerFailedLoadChapterPages;

  /// No description provided for @readerFailedDownloadChapter.
  ///
  /// In en, this message translates to:
  /// **'Failed to download chapter'**
  String get readerFailedDownloadChapter;

  /// No description provided for @readerDownloadedChapter.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {title}'**
  String readerDownloadedChapter(Object title);

  /// No description provided for @readerDownloadingChapter.
  ///
  /// In en, this message translates to:
  /// **'Downloading {title}'**
  String readerDownloadingChapter(Object title);

  /// No description provided for @readerRemoveDownloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove download?'**
  String get readerRemoveDownloadTitle;

  /// No description provided for @readerThisChapter.
  ///
  /// In en, this message translates to:
  /// **'This chapter'**
  String get readerThisChapter;

  /// No description provided for @readerSavedFromChapter.
  ///
  /// In en, this message translates to:
  /// **'Saved from {title}'**
  String readerSavedFromChapter(Object title);

  /// No description provided for @readerBookmarkRemovedNice.
  ///
  /// In en, this message translates to:
  /// **'Bookmark removed — {title} • Page {page}'**
  String readerBookmarkRemovedNice(Object title, int page);

  /// No description provided for @readerBookmarked.
  ///
  /// In en, this message translates to:
  /// **'Bookmarked {title} • Page {page}'**
  String readerBookmarked(Object title, int page);

  /// No description provided for @readerChapterShort.
  ///
  /// In en, this message translates to:
  /// **'Ch. {chapter}'**
  String readerChapterShort(Object chapter);

  /// No description provided for @readerFailedLoadPage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load page'**
  String get readerFailedLoadPage;

  /// No description provided for @readerRedownloadPage.
  ///
  /// In en, this message translates to:
  /// **'Re-download page'**
  String get readerRedownloadPage;

  /// No description provided for @readerRedownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not re-download page'**
  String get readerRedownloadFailed;

  /// No description provided for @readerRetryAllFailed.
  ///
  /// In en, this message translates to:
  /// **'Retry all failed ({count})'**
  String readerRetryAllFailed(int count);

  /// No description provided for @readerLoadingNextChapter.
  ///
  /// In en, this message translates to:
  /// **'Loading next chapter...'**
  String get readerLoadingNextChapter;

  /// No description provided for @readerReachedLatestChapter.
  ///
  /// In en, this message translates to:
  /// **'You have reached the latest chapter!'**
  String get readerReachedLatestChapter;

  /// No description provided for @readerPreviousChapter.
  ///
  /// In en, this message translates to:
  /// **'Previous chapter'**
  String get readerPreviousChapter;

  /// No description provided for @readerNextChapter.
  ///
  /// In en, this message translates to:
  /// **'Next chapter'**
  String get readerNextChapter;

  /// No description provided for @readerDownloadedChapterDate.
  ///
  /// In en, this message translates to:
  /// **'{count} pages • downloaded {date}'**
  String readerDownloadedChapterDate(int count, Object date);

  /// No description provided for @readerMoreSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get readerMoreSheetTitle;

  /// No description provided for @searchSources.
  ///
  /// In en, this message translates to:
  /// **'Search sources...'**
  String get searchSources;

  /// No description provided for @switchedToSource.
  ///
  /// In en, this message translates to:
  /// **'Switched to {source}'**
  String switchedToSource(Object source);

  /// No description provided for @toTop.
  ///
  /// In en, this message translates to:
  /// **'To top'**
  String get toTop;

  /// No description provided for @pin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get pin;

  /// No description provided for @enableSource.
  ///
  /// In en, this message translates to:
  /// **'Enable source'**
  String get enableSource;

  /// No description provided for @disableSource.
  ///
  /// In en, this message translates to:
  /// **'Disable source'**
  String get disableSource;

  /// No description provided for @disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// No description provided for @cannotDisableActiveSource.
  ///
  /// In en, this message translates to:
  /// **'Switch to another source before disabling this one'**
  String get cannotDisableActiveSource;

  /// No description provided for @cannotSelectDisabledSource.
  ///
  /// In en, this message translates to:
  /// **'Enable this source before browsing it'**
  String get cannotSelectDisabledSource;

  /// No description provided for @createShortcut.
  ///
  /// In en, this message translates to:
  /// **'Create shortcut'**
  String get createShortcut;

  /// No description provided for @disableNsfw.
  ///
  /// In en, this message translates to:
  /// **'Disable NSFW'**
  String get disableNsfw;

  /// No description provided for @disableNsfwSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Disable NSFW sources and hide adult manga from list if possible'**
  String get disableNsfwSubtitle;

  /// No description provided for @notificationSettingsDescription.
  ///
  /// In en, this message translates to:
  /// **'Checks your library in the background and alerts you when a series you follow gets a new chapter.'**
  String get notificationSettingsDescription;

  /// No description provided for @notificationSettingsEnable.
  ///
  /// In en, this message translates to:
  /// **'New chapter notifications'**
  String get notificationSettingsEnable;

  /// No description provided for @notificationSettingsOn.
  ///
  /// In en, this message translates to:
  /// **'Checking in the background'**
  String get notificationSettingsOn;

  /// No description provided for @notificationSettingsOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get notificationSettingsOff;

  /// No description provided for @notificationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notification permission was denied. Enable it in system settings.'**
  String get notificationPermissionDenied;

  /// No description provided for @notificationPreviewSection.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get notificationPreviewSection;

  /// No description provided for @notificationPreviewNewChapters.
  ///
  /// In en, this message translates to:
  /// **'New chapters notification'**
  String get notificationPreviewNewChapters;

  /// No description provided for @notificationPreviewSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested manga notification'**
  String get notificationPreviewSuggested;

  /// No description provided for @notificationOptionsSection.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get notificationOptionsSection;

  /// No description provided for @notificationWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Only on Wi-Fi'**
  String get notificationWifiOnly;

  /// No description provided for @notificationWifiOnlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Do not check using metered network connections'**
  String get notificationWifiOnlySubtitle;

  /// No description provided for @notificationFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency of check'**
  String get notificationFrequency;

  /// No description provided for @frequencyManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get frequencyManual;

  /// No description provided for @frequencyLess.
  ///
  /// In en, this message translates to:
  /// **'Less frequently'**
  String get frequencyLess;

  /// No description provided for @frequencyDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get frequencyDefault;

  /// No description provided for @frequencyMore.
  ///
  /// In en, this message translates to:
  /// **'More frequently'**
  String get frequencyMore;

  /// No description provided for @notificationScope.
  ///
  /// In en, this message translates to:
  /// **'Look for updates'**
  String get notificationScope;

  /// No description provided for @notificationScopeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{enabled} of {total} on'**
  String notificationScopeSubtitle(int enabled, int total);

  /// No description provided for @notificationScopeFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get notificationScopeFavorites;

  /// No description provided for @notificationScopeHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get notificationScopeHistory;

  /// No description provided for @notificationCategories.
  ///
  /// In en, this message translates to:
  /// **'Favorite categories'**
  String get notificationCategories;

  /// No description provided for @notificationCategoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{enabled} of {total} on'**
  String notificationCategoriesSubtitle(int enabled, int total);

  /// No description provided for @notificationCategoriesNone.
  ///
  /// In en, this message translates to:
  /// **'No favorite categories yet'**
  String get notificationCategoriesNone;

  /// No description provided for @notificationNsfw.
  ///
  /// In en, this message translates to:
  /// **'Disable NSFW notifications'**
  String get notificationNsfw;

  /// No description provided for @notificationNsfwSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Skip mature content when checking and suggesting'**
  String get notificationNsfwSubtitle;

  /// No description provided for @notificationDownload.
  ///
  /// In en, this message translates to:
  /// **'Download new chapters'**
  String get notificationDownload;

  /// No description provided for @autoDownloadNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get autoDownloadNever;

  /// No description provided for @autoDownloadDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Manga with downloaded chapters'**
  String get autoDownloadDownloaded;

  /// No description provided for @autoDownloadRecentlyRead.
  ///
  /// In en, this message translates to:
  /// **'Recently read manga'**
  String get autoDownloadRecentlyRead;

  /// No description provided for @notificationCheckLogSection.
  ///
  /// In en, this message translates to:
  /// **'Debug & System'**
  String get notificationCheckLogSection;

  /// No description provided for @notificationCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check for new chapters now'**
  String get notificationCheckNow;

  /// No description provided for @notificationCheckRunning.
  ///
  /// In en, this message translates to:
  /// **'Checking...'**
  String get notificationCheckRunning;

  /// No description provided for @notificationCheckDone.
  ///
  /// In en, this message translates to:
  /// **'Check completed'**
  String get notificationCheckDone;

  /// No description provided for @notificationCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Check failed'**
  String get notificationCheckFailed;

  /// No description provided for @notificationLog.
  ///
  /// In en, this message translates to:
  /// **'Checking for new chapters log'**
  String get notificationLog;

  /// No description provided for @notificationLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No checks have run yet'**
  String get notificationLogEmpty;

  /// No description provided for @notificationBattery.
  ///
  /// In en, this message translates to:
  /// **'Disable battery optimization'**
  String get notificationBattery;

  /// No description provided for @notificationBatterySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Android may kill background workers unless you whitelist this app'**
  String get notificationBatterySubtitle;

  /// No description provided for @notificationLogChecked.
  ///
  /// In en, this message translates to:
  /// **'Checked {scanned} series'**
  String notificationLogChecked(int scanned);

  /// No description provided for @notificationLogFound.
  ///
  /// In en, this message translates to:
  /// **'{series} series, {chapters} new chapters'**
  String notificationLogFound(int series, int chapters);

  /// No description provided for @notificationLogSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested {title}'**
  String notificationLogSuggested(String title);

  /// No description provided for @searchCatalog.
  ///
  /// In en, this message translates to:
  /// **'Search catalog...'**
  String get searchCatalog;

  /// No description provided for @noMangaFound.
  ///
  /// In en, this message translates to:
  /// **'No manga found'**
  String get noMangaFound;

  /// No description provided for @noResultsFound.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get noResultsFound;

  /// No description provided for @tryDifferentSearch.
  ///
  /// In en, this message translates to:
  /// **'Try a different search query.'**
  String get tryDifferentSearch;

  /// No description provided for @searchHintAny.
  ///
  /// In en, this message translates to:
  /// **'Enter manga title or genre'**
  String get searchHintAny;

  /// No description provided for @searchEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Search...'**
  String get searchEllipsis;

  /// No description provided for @searchThisSource.
  ///
  /// In en, this message translates to:
  /// **'Search this source...'**
  String get searchThisSource;

  /// No description provided for @randomMangaTooltip.
  ///
  /// In en, this message translates to:
  /// **'Random manga'**
  String get randomMangaTooltip;

  /// No description provided for @feedNoNewUpdates.
  ///
  /// In en, this message translates to:
  /// **'No new updates yet'**
  String get feedNoNewUpdates;

  /// No description provided for @suggestionsNoResults.
  ///
  /// In en, this message translates to:
  /// **'No suggestions found'**
  String get suggestionsNoResults;

  /// No description provided for @suggestionsNoGenreResults.
  ///
  /// In en, this message translates to:
  /// **'No manga found for this genre on this source'**
  String get suggestionsNoGenreResults;

  /// No description provided for @clearSearchHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear search history'**
  String get clearSearchHistory;

  /// No description provided for @failedToSearch.
  ///
  /// In en, this message translates to:
  /// **'Failed to search'**
  String get failedToSearch;

  /// No description provided for @refreshResults.
  ///
  /// In en, this message translates to:
  /// **'Refresh results'**
  String get refreshResults;

  /// No description provided for @clearSearchQuery.
  ///
  /// In en, this message translates to:
  /// **'Clear search query'**
  String get clearSearchQuery;

  /// No description provided for @filterUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get filterUpdated;

  /// No description provided for @filterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filterTitle;

  /// No description provided for @filterClose.
  ///
  /// In en, this message translates to:
  /// **'Close filters'**
  String get filterClose;

  /// No description provided for @filterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get filterReset;

  /// No description provided for @filterSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get filterSort;

  /// No description provided for @filterLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get filterLanguage;

  /// No description provided for @filterGenres.
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get filterGenres;

  /// No description provided for @filterExcludeGenres.
  ///
  /// In en, this message translates to:
  /// **'Exclude genres'**
  String get filterExcludeGenres;

  /// No description provided for @filterMangaState.
  ///
  /// In en, this message translates to:
  /// **'Manga state'**
  String get filterMangaState;

  /// No description provided for @filterYear.
  ///
  /// In en, this message translates to:
  /// **'Release year'**
  String get filterYear;

  /// No description provided for @filterSaved.
  ///
  /// In en, this message translates to:
  /// **'Filter saved'**
  String get filterSaved;

  /// No description provided for @filterSavePresetTitle.
  ///
  /// In en, this message translates to:
  /// **'Save filter'**
  String get filterSavePresetTitle;

  /// No description provided for @filterSavePresetHint.
  ///
  /// In en, this message translates to:
  /// **'Filter name'**
  String get filterSavePresetHint;

  /// No description provided for @filterSavedPreset.
  ///
  /// In en, this message translates to:
  /// **'Saved \"{name}\"'**
  String filterSavedPreset(String name);

  /// No description provided for @filterCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get filterCancel;

  /// No description provided for @filterSavedFilters.
  ///
  /// In en, this message translates to:
  /// **'Saved Filters'**
  String get filterSavedFilters;

  /// No description provided for @filterPresetApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied \"{name}\"'**
  String filterPresetApplied(String name);

  /// No description provided for @filterRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get filterRename;

  /// No description provided for @filterDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get filterDelete;

  /// No description provided for @filterDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete filter?'**
  String get filterDeleteConfirmTitle;

  /// No description provided for @filterDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will remove \"{name}\".'**
  String filterDeleteConfirmBody(String name);

  /// No description provided for @filterPresetDeleted.
  ///
  /// In en, this message translates to:
  /// **'Filter deleted'**
  String get filterPresetDeleted;

  /// No description provided for @filterSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get filterSave;

  /// No description provided for @filterDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get filterDone;

  /// No description provided for @filterApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get filterApply;

  /// No description provided for @openFullDetails.
  ///
  /// In en, this message translates to:
  /// **'Open full details'**
  String get openFullDetails;

  /// No description provided for @previewSourceMissing.
  ///
  /// In en, this message translates to:
  /// **'Source not available'**
  String get previewSourceMissing;

  /// No description provided for @previewSourceMissingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This title came from a source that is no longer installed, so its details cannot be loaded.'**
  String get previewSourceMissingSubtitle;

  /// No description provided for @filterAllLanguages.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAllLanguages;

  /// No description provided for @filterStateFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get filterStateFinished;

  /// No description provided for @filterStateDropped.
  ///
  /// In en, this message translates to:
  /// **'Dropped'**
  String get filterStateDropped;

  /// No description provided for @filterStateUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get filterStateUpcoming;

  /// No description provided for @filterNoTags.
  ///
  /// In en, this message translates to:
  /// **'This source has no genre list.'**
  String get filterNoTags;

  /// No description provided for @failedToLoadManga.
  ///
  /// In en, this message translates to:
  /// **'Failed to load manga'**
  String get failedToLoadManga;

  /// No description provided for @hideFailedSources.
  ///
  /// In en, this message translates to:
  /// **'Hide failed sources'**
  String get hideFailedSources;

  /// No description provided for @showFailedSources.
  ///
  /// In en, this message translates to:
  /// **'Show failed sources'**
  String get showFailedSources;

  /// No description provided for @showAllCount.
  ///
  /// In en, this message translates to:
  /// **'Show all ({count})'**
  String showAllCount(int count);

  /// No description provided for @sourceFailed.
  ///
  /// In en, this message translates to:
  /// **'Source failed'**
  String get sourceFailed;

  /// No description provided for @contentNotFoundRemoved.
  ///
  /// In en, this message translates to:
  /// **'Content not found or removed'**
  String get contentNotFoundRemoved;

  /// No description provided for @feedUpdatesHint.
  ///
  /// In en, this message translates to:
  /// **'Manga you read will show here when new chapters are released.'**
  String get feedUpdatesHint;

  /// No description provided for @failedToLoadUpdates.
  ///
  /// In en, this message translates to:
  /// **'Failed to load updates'**
  String get failedToLoadUpdates;

  /// No description provided for @failedToLoadSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Failed to load suggestions'**
  String get failedToLoadSuggestions;

  /// No description provided for @checking.
  ///
  /// In en, this message translates to:
  /// **'Checking'**
  String get checking;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @refreshed.
  ///
  /// In en, this message translates to:
  /// **'Refreshed'**
  String get refreshed;

  /// No description provided for @updatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get updatesTitle;

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get showMore;

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get showLess;

  /// No description provided for @mangaEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get mangaEdit;

  /// No description provided for @findSimilar.
  ///
  /// In en, this message translates to:
  /// **'Find similar'**
  String get findSimilar;

  /// No description provided for @alternatives.
  ///
  /// In en, this message translates to:
  /// **'Alternatives'**
  String get alternatives;

  /// No description provided for @altEnabledSources.
  ///
  /// In en, this message translates to:
  /// **'Enabled sources'**
  String get altEnabledSources;

  /// No description provided for @altSourcesCount.
  ///
  /// In en, this message translates to:
  /// **'{x}/{y} sources'**
  String altSourcesCount(num x, num y);

  /// No description provided for @altMigrateTitle.
  ///
  /// In en, this message translates to:
  /// **'Manga migration'**
  String get altMigrateTitle;

  /// No description provided for @altMigrateBody.
  ///
  /// In en, this message translates to:
  /// **'{fromTitle} from {fromSource} will be replaced with {toTitle} from {toSource} in your history and favorites (if present).'**
  String altMigrateBody(
    String fromTitle,
    String fromSource,
    String toTitle,
    String toSource,
  );

  /// No description provided for @altMigrate.
  ///
  /// In en, this message translates to:
  /// **'Migrate'**
  String get altMigrate;

  /// No description provided for @altMigrateFailed.
  ///
  /// In en, this message translates to:
  /// **'Migration failed. Please try again.'**
  String get altMigrateFailed;

  /// No description provided for @altSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Sorting order'**
  String get altSortTitle;

  /// No description provided for @altSortBest.
  ///
  /// In en, this message translates to:
  /// **'Best match'**
  String get altSortBest;

  /// No description provided for @altSortMostChapters.
  ///
  /// In en, this message translates to:
  /// **'Most chapters'**
  String get altSortMostChapters;

  /// No description provided for @altSortClosest.
  ///
  /// In en, this message translates to:
  /// **'Closest chapter count'**
  String get altSortClosest;

  /// No description provided for @altSortPriority.
  ///
  /// In en, this message translates to:
  /// **'Source priority'**
  String get altSortPriority;

  /// No description provided for @altSources.
  ///
  /// In en, this message translates to:
  /// **'Manga sources'**
  String get altSources;

  /// No description provided for @altAllSources.
  ///
  /// In en, this message translates to:
  /// **'All sources'**
  String get altAllSources;

  /// No description provided for @altSameLanguage.
  ///
  /// In en, this message translates to:
  /// **'Same language as current'**
  String get altSameLanguage;

  /// No description provided for @altSameType.
  ///
  /// In en, this message translates to:
  /// **'Same content type as current'**
  String get altSameType;

  /// No description provided for @altReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get altReplace;

  /// No description provided for @openInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in web browser'**
  String get openInBrowser;

  /// No description provided for @shareLinkInYomou.
  ///
  /// In en, this message translates to:
  /// **'Link to manga in Yomou'**
  String get shareLinkInYomou;

  /// No description provided for @shareLinkOnSource.
  ///
  /// In en, this message translates to:
  /// **'Link to manga on {source}'**
  String shareLinkOnSource(Object source);

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedToClipboard;

  /// No description provided for @urlUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The web address for this manga is unavailable.'**
  String get urlUnavailable;

  /// No description provided for @replaceSource.
  ///
  /// In en, this message translates to:
  /// **'Replace source'**
  String get replaceSource;

  /// No description provided for @shortcutCreated.
  ///
  /// In en, this message translates to:
  /// **'Home-screen shortcut created'**
  String get shortcutCreated;

  /// No description provided for @editMangaTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get editMangaTitle;

  /// No description provided for @editMangaCover.
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get editMangaCover;

  /// No description provided for @editMangaTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get editMangaTags;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @metadataSaved.
  ///
  /// In en, this message translates to:
  /// **'Manga metadata updated'**
  String get metadataSaved;

  /// No description provided for @replaceSourceDone.
  ///
  /// In en, this message translates to:
  /// **'Re-bound to {source}'**
  String replaceSourceDone(Object source);

  /// No description provided for @noSourceToReplace.
  ///
  /// In en, this message translates to:
  /// **'No source available to switch to'**
  String get noSourceToReplace;

  /// No description provided for @saveManga.
  ///
  /// In en, this message translates to:
  /// **'Save manga'**
  String get saveManga;

  /// No description provided for @chapters.
  ///
  /// In en, this message translates to:
  /// **'chapters'**
  String get chapters;

  /// No description provided for @downloadWholeManga.
  ///
  /// In en, this message translates to:
  /// **'Whole manga ({count} chapters)'**
  String downloadWholeManga(Object count);

  /// No description provided for @downloadFirstChapters.
  ///
  /// In en, this message translates to:
  /// **'First {count} chapters'**
  String downloadFirstChapters(Object count);

  /// No description provided for @downloadNextUnread.
  ///
  /// In en, this message translates to:
  /// **'Next {count} unread chapters'**
  String downloadNextUnread(Object count);

  /// No description provided for @downloadHint.
  ///
  /// In en, this message translates to:
  /// **'You can select chapters to download by long click on item in the chapter list.'**
  String get downloadHint;

  /// No description provided for @startDownload.
  ///
  /// In en, this message translates to:
  /// **'Start download'**
  String get startDownload;

  /// No description provided for @startDownloadQueueHint.
  ///
  /// In en, this message translates to:
  /// **'Turn off to queue downloads instead of starting immediately.'**
  String get startDownloadQueueHint;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @destinationDirectory.
  ///
  /// In en, this message translates to:
  /// **'Destination directory'**
  String get destinationDirectory;

  /// No description provided for @preferredFormat.
  ///
  /// In en, this message translates to:
  /// **'Preferred download format'**
  String get preferredFormat;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @downloadsQueued.
  ///
  /// In en, this message translates to:
  /// **'Downloads queued'**
  String get downloadsQueued;

  /// No description provided for @downloadNotReady.
  ///
  /// In en, this message translates to:
  /// **'Chapters are still loading. Try again in a moment.'**
  String get downloadNotReady;

  /// No description provided for @formatAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get formatAutomatic;

  /// No description provided for @formatCbz.
  ///
  /// In en, this message translates to:
  /// **'CBZ'**
  String get formatCbz;

  /// No description provided for @formatImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get formatImages;

  /// No description provided for @destInternalStorage.
  ///
  /// In en, this message translates to:
  /// **'Internal shared storage'**
  String get destInternalStorage;

  /// No description provided for @destAppFiles.
  ///
  /// In en, this message translates to:
  /// **'App external files'**
  String get destAppFiles;

  /// No description provided for @destCacheFolder.
  ///
  /// In en, this message translates to:
  /// **'Cache'**
  String get destCacheFolder;

  /// No description provided for @historySelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String historySelectedCount(int count);

  /// No description provided for @historyRemovedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} removed from history'**
  String historyRemovedCount(int count);

  /// No description provided for @historyUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get historyUndo;

  /// No description provided for @historyEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get historyEdit;

  /// No description provided for @historyMarkCompleted.
  ///
  /// In en, this message translates to:
  /// **'Mark as completed'**
  String get historyMarkCompleted;

  /// No description provided for @historyComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get historyComingSoon;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @historyFavoritedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} added to favorites'**
  String historyFavoritedCount(int count);

  /// No description provided for @historyAlreadyFavorite.
  ///
  /// In en, this message translates to:
  /// **'Already in favorites'**
  String get historyAlreadyFavorite;

  /// No description provided for @removeFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFromFavorites;

  /// No description provided for @historyUnfavoritedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} removed from favorites'**
  String historyUnfavoritedCount(int count);

  /// No description provided for @historyNotFavorite.
  ///
  /// In en, this message translates to:
  /// **'Not in favorites'**
  String get historyNotFavorite;

  /// No description provided for @editPickFromFiles.
  ///
  /// In en, this message translates to:
  /// **'Pick custom file'**
  String get editPickFromFiles;

  /// No description provided for @editCoversFromSources.
  ///
  /// In en, this message translates to:
  /// **'Covers from other sources'**
  String get editCoversFromSources;

  /// No description provided for @editUseDefaultCover.
  ///
  /// In en, this message translates to:
  /// **'Use default cover'**
  String get editUseDefaultCover;

  /// No description provided for @editTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Manga title'**
  String get editTitleHint;

  /// No description provided for @editChangesNote.
  ///
  /// In en, this message translates to:
  /// **'These changes will affect how manga is displayed in the app.'**
  String get editChangesNote;

  /// No description provided for @editNoAltCovers.
  ///
  /// In en, this message translates to:
  /// **'No alternative covers available for this source.'**
  String get editNoAltCovers;

  /// No description provided for @editCoverSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the picked image.'**
  String get editCoverSaveFailed;

  /// No description provided for @editSelectOneToEdit.
  ///
  /// In en, this message translates to:
  /// **'Select exactly one manga to edit'**
  String get editSelectOneToEdit;

  /// No description provided for @coversProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} sources'**
  String coversProgress(int done, int total);

  /// No description provided for @coversCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current cover'**
  String get coversCurrent;

  /// No description provided for @coversUseThis.
  ///
  /// In en, this message translates to:
  /// **'Use this cover'**
  String get coversUseThis;

  /// No description provided for @coversNoResults.
  ///
  /// In en, this message translates to:
  /// **'No alternative covers found'**
  String get coversNoResults;

  /// No description provided for @storageUsageTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage usage'**
  String get storageUsageTitle;

  /// No description provided for @storageSavedManga.
  ///
  /// In en, this message translates to:
  /// **'Saved manga'**
  String get storageSavedManga;

  /// No description provided for @storagePagesCache.
  ///
  /// In en, this message translates to:
  /// **'Pages cache'**
  String get storagePagesCache;

  /// No description provided for @storageOtherCache.
  ///
  /// In en, this message translates to:
  /// **'Other cache'**
  String get storageOtherCache;

  /// No description provided for @storageAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get storageAvailable;

  /// No description provided for @storageDataRemoval.
  ///
  /// In en, this message translates to:
  /// **'Data removal'**
  String get storageDataRemoval;

  /// No description provided for @storageContentPreloading.
  ///
  /// In en, this message translates to:
  /// **'Content preloading'**
  String get storageContentPreloading;

  /// No description provided for @storageCacheSection.
  ///
  /// In en, this message translates to:
  /// **'Image cache'**
  String get storageCacheSection;

  /// No description provided for @storageCacheMaxTitle.
  ///
  /// In en, this message translates to:
  /// **'Cache size'**
  String get storageCacheMaxTitle;

  /// No description provided for @storageCacheMaxSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count} files'**
  String storageCacheMaxSubtitle(Object count);

  /// No description provided for @storageCacheStaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Cache staleness'**
  String get storageCacheStaleTitle;

  /// No description provided for @storageCacheStaleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String storageCacheStaleSubtitle(Object count);

  /// No description provided for @storagePreloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Pre-cache next chapter'**
  String get storagePreloadTitle;

  /// No description provided for @storagePreloadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Download the next chapter in the background while reading'**
  String get storagePreloadSubtitle;

  /// No description provided for @storageClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear image cache'**
  String get storageClearTitle;

  /// No description provided for @storageClearSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Currently using {size}'**
  String storageClearSubtitle(Object size);

  /// No description provided for @storageClearConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear image cache?'**
  String get storageClearConfirmTitle;

  /// No description provided for @storageClearConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'All cached pages and covers will be removed. They are re-downloaded when you next view them.'**
  String get storageClearConfirmBody;

  /// No description provided for @storageCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get storageCancel;

  /// No description provided for @storageClearDone.
  ///
  /// In en, this message translates to:
  /// **'Image cache cleared'**
  String get storageClearDone;

  /// No description provided for @storageUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get storageUnknown;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get backupRestore;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupSaved;

  /// No description provided for @importComplete.
  ///
  /// In en, this message translates to:
  /// **'Import complete'**
  String get importComplete;

  /// No description provided for @restoreComplete.
  ///
  /// In en, this message translates to:
  /// **'Restore complete'**
  String get restoreComplete;

  /// No description provided for @createDataBackup.
  ///
  /// In en, this message translates to:
  /// **'Create data backup'**
  String get createDataBackup;

  /// No description provided for @backupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can create backup of your history and favorites and restore it'**
  String get backupSubtitle;

  /// No description provided for @restoreFromBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get restoreFromBackup;

  /// No description provided for @restoreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore previously created backup'**
  String get restoreSubtitle;

  /// No description provided for @backupFixLibrary.
  ///
  /// In en, this message translates to:
  /// **'Remove unreadable entries'**
  String get backupFixLibrary;

  /// No description provided for @backupFixLibrarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Drop library items whose ids can never load chapters (e.g. mis-imported)'**
  String get backupFixLibrarySubtitle;

  /// No description provided for @backupFixLibraryNone.
  ///
  /// In en, this message translates to:
  /// **'Library is clean'**
  String get backupFixLibraryNone;

  /// No description provided for @backupFixLibraryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove {count} unreadable entries?'**
  String backupFixLibraryConfirm(num count);

  /// No description provided for @backupFixLibraryRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get backupFixLibraryRemove;

  /// No description provided for @backupFixLibraryDone.
  ///
  /// In en, this message translates to:
  /// **'Removed {count} entries'**
  String backupFixLibraryDone(num count);

  /// No description provided for @exportTachiyomi.
  ///
  /// In en, this message translates to:
  /// **'Export to Tachiyomi/Mihon'**
  String get exportTachiyomi;

  /// No description provided for @exportTachiyomiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Export favorites and history in Tachiyomi format'**
  String get exportTachiyomiSubtitle;

  /// No description provided for @importTachiyomi.
  ///
  /// In en, this message translates to:
  /// **'Import from Tachiyomi/Mihon'**
  String get importTachiyomi;

  /// No description provided for @importTachiyomiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import favorites from a .tachibk backup'**
  String get importTachiyomiSubtitle;

  /// No description provided for @importOptionsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Import options'**
  String get importOptionsSectionTitle;

  /// No description provided for @skipBackupScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Skip missing-title scan'**
  String get skipBackupScanTitle;

  /// No description provided for @skipBackupScanSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import the backup as-is without searching other sources for titles it doesn\'t carry'**
  String get skipBackupScanSubtitle;

  /// No description provided for @tachiyomiExportDone.
  ///
  /// In en, this message translates to:
  /// **'{count} manga exported to Tachiyomi/Mihon'**
  String tachiyomiExportDone(int count);

  /// No description provided for @tachiyomiImportDone.
  ///
  /// In en, this message translates to:
  /// **'{count} manga imported from Tachiyomi/Mihon'**
  String tachiyomiImportDone(int count);

  /// No description provided for @backupSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count} skipped'**
  String backupSkipped(int count);

  /// No description provided for @importResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Import results'**
  String get importResultsTitle;

  /// No description provided for @importResultsImported.
  ///
  /// In en, this message translates to:
  /// **'{count} imported'**
  String importResultsImported(int count);

  /// No description provided for @importResultsNotImported.
  ///
  /// In en, this message translates to:
  /// **'{count} not imported'**
  String importResultsNotImported(int count);

  /// No description provided for @importResultsAllImported.
  ///
  /// In en, this message translates to:
  /// **'All manga were imported successfully'**
  String get importResultsAllImported;

  /// No description provided for @importResultsImportedSection.
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get importResultsImportedSection;

  /// No description provided for @importResultsSkippedSection.
  ///
  /// In en, this message translates to:
  /// **'Not imported'**
  String get importResultsSkippedSection;

  /// No description provided for @importResultsSkippedReasonSource.
  ///
  /// In en, this message translates to:
  /// **'No supported source for {source}'**
  String importResultsSkippedReasonSource(String source);

  /// No description provided for @importResultsSkippedReasonSourceFallback.
  ///
  /// In en, this message translates to:
  /// **'Yomou doesn\'t have this source'**
  String get importResultsSkippedReasonSourceFallback;

  /// No description provided for @importResultsSkippedReasonId.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t match a manga url'**
  String get importResultsSkippedReasonId;

  /// No description provided for @importResultsReadTo.
  ///
  /// In en, this message translates to:
  /// **'Read to chapter {chapter}'**
  String importResultsReadTo(num chapter);

  /// No description provided for @importResultsRecoveredSection.
  ///
  /// In en, this message translates to:
  /// **'Found on another source'**
  String get importResultsRecoveredSection;

  /// No description provided for @importResultsRecoveredOn.
  ///
  /// In en, this message translates to:
  /// **'Found on {source}'**
  String importResultsRecoveredOn(String source);

  /// No description provided for @importScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Looking for missing titles'**
  String get importScanTitle;

  /// No description provided for @importScanProgress.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} scanned'**
  String importScanProgress(int done, int total);

  /// No description provided for @tachiyomiExportNone.
  ///
  /// In en, this message translates to:
  /// **'No compatible manga found to export'**
  String get tachiyomiExportNone;

  /// No description provided for @tachiyomiImportInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid Tachiyomi backup file'**
  String get tachiyomiImportInvalid;

  /// No description provided for @tachiyomiImportNone.
  ///
  /// In en, this message translates to:
  /// **'No compatible manga found to import'**
  String get tachiyomiImportNone;

  /// No description provided for @exportKotatsu.
  ///
  /// In en, this message translates to:
  /// **'Export to Kotatsu'**
  String get exportKotatsu;

  /// No description provided for @exportKotatsuSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Export favorites and history as a Kotatsu backup (.bk.zip)'**
  String get exportKotatsuSubtitle;

  /// No description provided for @importKotatsu.
  ///
  /// In en, this message translates to:
  /// **'Import from Kotatsu'**
  String get importKotatsu;

  /// No description provided for @importKotatsuSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import favorites from a Kotatsu backup (.bk.zip)'**
  String get importKotatsuSubtitle;

  /// No description provided for @encryptedSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup (coming soon)'**
  String get encryptedSectionTitle;

  /// No description provided for @otherSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get otherSectionTitle;

  /// No description provided for @exportEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Export encrypted backup'**
  String get exportEncrypted;

  /// No description provided for @exportEncryptedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Encrypted Yomou backup (.yenc) protected by a password'**
  String get exportEncryptedSubtitle;

  /// No description provided for @importEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Import encrypted backup'**
  String get importEncrypted;

  /// No description provided for @importEncryptedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from an encrypted Yomou backup (.yenc)'**
  String get importEncryptedSubtitle;

  /// No description provided for @encryptedBackupPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get encryptedBackupPassword;

  /// No description provided for @encryptedBackupPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a password'**
  String get encryptedBackupPasswordHint;

  /// No description provided for @encryptedBackupNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export'**
  String get encryptedBackupNone;

  /// No description provided for @encryptedBackupDone.
  ///
  /// In en, this message translates to:
  /// **'{count} entries exported'**
  String encryptedBackupDone(Object count);

  /// No description provided for @encryptedBackupImported.
  ///
  /// In en, this message translates to:
  /// **'{count} entries imported'**
  String encryptedBackupImported(Object count);

  /// No description provided for @encryptedBackupWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password or corrupt backup'**
  String get encryptedBackupWrongPassword;

  /// No description provided for @kotatsuSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Kotatsu'**
  String get kotatsuSectionTitle;

  /// No description provided for @tachiyomiSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Tachiyomi / Mihon'**
  String get tachiyomiSectionTitle;

  /// No description provided for @kotatsuExportDone.
  ///
  /// In en, this message translates to:
  /// **'{count} manga exported to Kotatsu'**
  String kotatsuExportDone(int count);

  /// No description provided for @kotatsuExportNone.
  ///
  /// In en, this message translates to:
  /// **'No compatible manga found to export'**
  String get kotatsuExportNone;

  /// No description provided for @kotatsuImportDone.
  ///
  /// In en, this message translates to:
  /// **'{count} manga imported from Kotatsu'**
  String kotatsuImportDone(int count);

  /// No description provided for @kotatsuImportNone.
  ///
  /// In en, this message translates to:
  /// **'No compatible manga found to import'**
  String get kotatsuImportNone;

  /// No description provided for @kotatsuImportInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid Kotatsu backup file'**
  String get kotatsuImportInvalid;

  /// No description provided for @periodicBackups.
  ///
  /// In en, this message translates to:
  /// **'Periodic backups'**
  String get periodicBackups;

  /// No description provided for @cloudBackup.
  ///
  /// In en, this message translates to:
  /// **'Cloud backup'**
  String get cloudBackup;

  /// No description provided for @googleDriveBackup.
  ///
  /// In en, this message translates to:
  /// **'Google Drive backup'**
  String get googleDriveBackup;

  /// No description provided for @enablePeriodicBackups.
  ///
  /// In en, this message translates to:
  /// **'Enable periodic backups'**
  String get enablePeriodicBackups;

  /// No description provided for @backupsOutputDirectory.
  ///
  /// In en, this message translates to:
  /// **'Backups output directory'**
  String get backupsOutputDirectory;

  /// No description provided for @backupsOutputDirectoryNone.
  ///
  /// In en, this message translates to:
  /// **'No directory chosen'**
  String get backupsOutputDirectoryNone;

  /// No description provided for @backupCreationFrequency.
  ///
  /// In en, this message translates to:
  /// **'Backup creation frequency'**
  String get backupCreationFrequency;

  /// No description provided for @deleteOldBackups.
  ///
  /// In en, this message translates to:
  /// **'Delete old backups'**
  String get deleteOldBackups;

  /// No description provided for @maxNumberOfBackups.
  ///
  /// In en, this message translates to:
  /// **'Max number of backups'**
  String get maxNumberOfBackups;

  /// No description provided for @lastSuccessfulBackup.
  ///
  /// In en, this message translates to:
  /// **'Last successful backup'**
  String get lastSuccessfulBackup;

  /// No description provided for @lastSuccessfulBackupTime.
  ///
  /// In en, this message translates to:
  /// **'Last successful backup: {time}'**
  String lastSuccessfulBackupTime(String time);

  /// No description provided for @backupNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get backupNever;

  /// No description provided for @backupJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get backupJustNow;

  /// No description provided for @backupMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute ago} other{{count} minutes ago}}'**
  String backupMinutesAgo(int count);

  /// No description provided for @backupHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{count} hours ago}}'**
  String backupHoursAgo(int count);

  /// No description provided for @backupDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String backupDaysAgo(int count);

  /// No description provided for @backupWeeksAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 week ago} other{{count} weeks ago}}'**
  String backupWeeksAgo(int count);

  /// No description provided for @backupMonthsAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month ago} other{{count} months ago}}'**
  String backupMonthsAgo(int count);

  /// No description provided for @backupYearsAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year ago} other{{count} years ago}}'**
  String backupYearsAgo(int count);

  /// No description provided for @refreshEveryHour.
  ///
  /// In en, this message translates to:
  /// **'Every hour'**
  String get refreshEveryHour;

  /// No description provided for @refreshEvery3Hours.
  ///
  /// In en, this message translates to:
  /// **'Every 3 hours'**
  String get refreshEvery3Hours;

  /// No description provided for @refreshEvery6Hours.
  ///
  /// In en, this message translates to:
  /// **'Every 6 hours'**
  String get refreshEvery6Hours;

  /// No description provided for @refreshEvery12Hours.
  ///
  /// In en, this message translates to:
  /// **'Every 12 hours'**
  String get refreshEvery12Hours;

  /// No description provided for @refreshDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get refreshDaily;

  /// No description provided for @refreshEvery2Days.
  ///
  /// In en, this message translates to:
  /// **'Every 2 days'**
  String get refreshEvery2Days;

  /// No description provided for @refreshEvery4Days.
  ///
  /// In en, this message translates to:
  /// **'Every 4 days'**
  String get refreshEvery4Days;

  /// No description provided for @refreshWeekly.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get refreshWeekly;

  /// No description provided for @suggestionsRefresh.
  ///
  /// In en, this message translates to:
  /// **'Suggestions refresh'**
  String get suggestionsRefresh;

  /// No description provided for @suggestionsRefreshTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggestions refresh rate'**
  String get suggestionsRefreshTitle;

  /// No description provided for @suggestionsLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get suggestionsLoadMore;

  /// No description provided for @notInterested.
  ///
  /// In en, this message translates to:
  /// **'Not interested'**
  String get notInterested;

  /// No description provided for @notInterestedTip.
  ///
  /// In en, this message translates to:
  /// **'It will not be suggested again, and similar titles will count for less.'**
  String get notInterestedTip;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @removedFromSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Removed from suggestions'**
  String get removedFromSuggestions;

  /// No description provided for @sourceFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get sourceFilter;

  /// No description provided for @sourceListOptions.
  ///
  /// In en, this message translates to:
  /// **'List options'**
  String get sourceListOptions;

  /// No description provided for @sourceListMode.
  ///
  /// In en, this message translates to:
  /// **'List mode'**
  String get sourceListMode;

  /// No description provided for @sourceGridSize.
  ///
  /// In en, this message translates to:
  /// **'Grid size'**
  String get sourceGridSize;

  /// No description provided for @sourceGridSizeColumns.
  ///
  /// In en, this message translates to:
  /// **'{columns} Columns'**
  String sourceGridSizeColumns(int columns);

  /// No description provided for @sourceDomain.
  ///
  /// In en, this message translates to:
  /// **'Domain'**
  String get sourceDomain;

  /// No description provided for @sourceDefault.
  ///
  /// In en, this message translates to:
  /// **'Default: {value}'**
  String sourceDefault(String value);

  /// No description provided for @sourceUserAgent.
  ///
  /// In en, this message translates to:
  /// **'UserAgent header'**
  String get sourceUserAgent;

  /// No description provided for @sourceSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get sourceSignIn;

  /// No description provided for @sourceNotSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get sourceNotSignedIn;

  /// No description provided for @sourceClearCookies.
  ///
  /// In en, this message translates to:
  /// **'Clear cookies'**
  String get sourceClearCookies;

  /// No description provided for @sourceClearCookiesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Clear cookies for specified domain only. In most cases this will invalidate authorization.'**
  String get sourceClearCookiesSubtitle;

  /// No description provided for @sourceCookiesCleared.
  ///
  /// In en, this message translates to:
  /// **'All cookies were removed'**
  String get sourceCookiesCleared;

  /// No description provided for @sourceAuthorized.
  ///
  /// In en, this message translates to:
  /// **'Authorized'**
  String get sourceAuthorized;

  /// No description provided for @sourceCaptchaSolver.
  ///
  /// In en, this message translates to:
  /// **'Disable automatic CAPTCHA solving'**
  String get sourceCaptchaSolver;

  /// No description provided for @sourceCaptchaSolverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Don\'t try to solve CAPTCHA silently in the background. You will be asked to solve it manually instead.'**
  String get sourceCaptchaSolverSubtitle;

  /// No description provided for @sourceCaptchaNotif.
  ///
  /// In en, this message translates to:
  /// **'Disable CAPTCHA notifications'**
  String get sourceCaptchaNotif;

  /// No description provided for @sourceCaptchaNotifSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You will not receive notifications about solving CAPTCHA for this source, but this can lead to breaking background operations (checking for new chapters, obtaining recommendations, etc.).'**
  String get sourceCaptchaNotifSubtitle;

  /// No description provided for @sourceDownloadSlowdown.
  ///
  /// In en, this message translates to:
  /// **'Download slowdown'**
  String get sourceDownloadSlowdown;

  /// No description provided for @sourceDownloadSlowdownSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Helps avoid blocking your IP address.'**
  String get sourceDownloadSlowdownSubtitle;

  /// No description provided for @sourceTest.
  ///
  /// In en, this message translates to:
  /// **'Test source'**
  String get sourceTest;

  /// No description provided for @sourceTestSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Check the connection and see the raw response'**
  String get sourceTestSubtitle;

  /// No description provided for @sourceTestTitles.
  ///
  /// In en, this message translates to:
  /// **'Titles'**
  String get sourceTestTitles;

  /// No description provided for @sourceTestError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get sourceTestError;

  /// No description provided for @sourceTestUnknown.
  ///
  /// In en, this message translates to:
  /// **'Source not found'**
  String get sourceTestUnknown;

  /// No description provided for @sourceOpenInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in web browser'**
  String get sourceOpenInBrowser;

  /// No description provided for @signInLoggedInAs.
  ///
  /// In en, this message translates to:
  /// **'Logged in as'**
  String get signInLoggedInAs;

  /// captchaRequiredTitle
  ///
  /// In en, this message translates to:
  /// **'This source requires solving a captcha to continue.'**
  String get captchaRequiredTitle;

  /// captchaSolve
  ///
  /// In en, this message translates to:
  /// **'Solve'**
  String get captchaSolve;

  /// captchaSolveTitle
  ///
  /// In en, this message translates to:
  /// **'Solve captcha'**
  String get captchaSolveTitle;

  /// captchaSolveHint
  ///
  /// In en, this message translates to:
  /// **'Finish the check in the browser below, then continue.'**
  String get captchaSolveHint;

  /// captchaContinue
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get captchaContinue;

  /// captchaStatusTitle
  ///
  /// In en, this message translates to:
  /// **'What the browser is showing'**
  String get captchaStatusTitle;

  /// captchaStatusPage
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get captchaStatusPage;

  /// captchaStatusChallenge
  ///
  /// In en, this message translates to:
  /// **'Challenge'**
  String get captchaStatusChallenge;

  /// captchaStatusContent
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get captchaStatusContent;

  /// captchaStatusCookies
  ///
  /// In en, this message translates to:
  /// **'Cookies'**
  String get captchaStatusCookies;

  /// captchaChallengeNone
  ///
  /// In en, this message translates to:
  /// **'none seen'**
  String get captchaChallengeNone;

  /// captchaChallengeOnScreen
  ///
  /// In en, this message translates to:
  /// **'ON SCREEN'**
  String get captchaChallengeOnScreen;

  /// captchaChallengeUnknown
  ///
  /// In en, this message translates to:
  /// **'page not loaded yet'**
  String get captchaChallengeUnknown;

  /// captchaContentEmpty
  ///
  /// In en, this message translates to:
  /// **'empty'**
  String get captchaContentEmpty;

  /// captchaContentLoaded
  ///
  /// In en, this message translates to:
  /// **'loaded'**
  String get captchaContentLoaded;

  /// webviewMissingTitle
  ///
  /// In en, this message translates to:
  /// **'No embedded browser here'**
  String get webviewMissingTitle;

  /// webviewMissingBody
  ///
  /// In en, this message translates to:
  /// **'This screen needs an in-app browser, which this platform does not have. A source behind a captcha check cannot be opened here.'**
  String get webviewMissingBody;

  /// No description provided for @rsetDefaultsNote.
  ///
  /// In en, this message translates to:
  /// **'These are the defaults for a new title. A manga you have already configured keeps its own setting.'**
  String get rsetDefaultsNote;

  /// No description provided for @rsetDefaultMode.
  ///
  /// In en, this message translates to:
  /// **'Default mode'**
  String get rsetDefaultMode;

  /// No description provided for @rsetDefaultModeSub.
  ///
  /// In en, this message translates to:
  /// **'How a chapter opens when you have not set one for this title'**
  String get rsetDefaultModeSub;

  /// No description provided for @rsetModeStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get rsetModeStandard;

  /// No description provided for @rsetModeRtl.
  ///
  /// In en, this message translates to:
  /// **'Right-to-left'**
  String get rsetModeRtl;

  /// No description provided for @rsetModeVertical.
  ///
  /// In en, this message translates to:
  /// **'Vertical'**
  String get rsetModeVertical;

  /// No description provided for @rsetModeWebtoon.
  ///
  /// In en, this message translates to:
  /// **'Webtoon'**
  String get rsetModeWebtoon;

  /// No description provided for @rsetScaleMode.
  ///
  /// In en, this message translates to:
  /// **'Scale mode'**
  String get rsetScaleMode;

  /// No description provided for @rsetScaleModeSub.
  ///
  /// In en, this message translates to:
  /// **'How a page fills the screen'**
  String get rsetScaleModeSub;

  /// No description provided for @rsetScaleFitCenter.
  ///
  /// In en, this message translates to:
  /// **'Fit center'**
  String get rsetScaleFitCenter;

  /// No description provided for @rsetScaleFitHeight.
  ///
  /// In en, this message translates to:
  /// **'Fit to height'**
  String get rsetScaleFitHeight;

  /// No description provided for @rsetScaleFitWidth.
  ///
  /// In en, this message translates to:
  /// **'Fit to width'**
  String get rsetScaleFitWidth;

  /// No description provided for @rsetScaleKeepAtStart.
  ///
  /// In en, this message translates to:
  /// **'Keep at start'**
  String get rsetScaleKeepAtStart;

  /// No description provided for @rsetSectionReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get rsetSectionReading;

  /// No description provided for @rsetSectionStrip.
  ///
  /// In en, this message translates to:
  /// **'Vertical & webtoon'**
  String get rsetSectionStrip;

  /// No description provided for @rsetWebtoonZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Default zoom out'**
  String get rsetWebtoonZoomOut;

  /// No description provided for @rsetWebtoonZoomOutSub.
  ///
  /// In en, this message translates to:
  /// **'Narrows the strip so long panels are easier to read'**
  String get rsetWebtoonZoomOutSub;

  /// No description provided for @rsetWebtoonGaps.
  ///
  /// In en, this message translates to:
  /// **'Gaps between pages'**
  String get rsetWebtoonGaps;

  /// No description provided for @rsetWebtoonGapsSub.
  ///
  /// In en, this message translates to:
  /// **'Separate the panels so the seam between them is visible'**
  String get rsetWebtoonGapsSub;

  /// No description provided for @rsetStripUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Only used in the vertical and webtoon modes'**
  String get rsetStripUnavailable;

  /// No description provided for @rsetTwoPagesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Only used in the standard and right-to-left modes'**
  String get rsetTwoPagesUnavailable;

  /// No description provided for @rsetVolumeButtons.
  ///
  /// In en, this message translates to:
  /// **'Enable volume buttons'**
  String get rsetVolumeButtons;

  /// No description provided for @rsetVolumeButtonsSub.
  ///
  /// In en, this message translates to:
  /// **'Turn pages with the volume keys while a chapter is open'**
  String get rsetVolumeButtonsSub;

  /// No description provided for @rsetVolumeButtonsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available on this device — iOS gives apps no way to read the volume buttons'**
  String get rsetVolumeButtonsUnavailable;

  /// No description provided for @rsetInvertNavigation.
  ///
  /// In en, this message translates to:
  /// **'Invert navigation control'**
  String get rsetInvertNavigation;

  /// No description provided for @rsetInvertNavigationSub.
  ///
  /// In en, this message translates to:
  /// **'Swipe and page the other way round'**
  String get rsetInvertNavigationSub;

  /// No description provided for @rsetReduceMemory.
  ///
  /// In en, this message translates to:
  /// **'Reduce memory consumption (beta)'**
  String get rsetReduceMemory;

  /// No description provided for @rsetReduceMemorySub.
  ///
  /// In en, this message translates to:
  /// **'Cuts the page cache and preloads less ahead'**
  String get rsetReduceMemorySub;

  /// No description provided for @rsetSectionEInk.
  ///
  /// In en, this message translates to:
  /// **'E-Ink'**
  String get rsetSectionEInk;

  /// No description provided for @rsetSectionControls.
  ///
  /// In en, this message translates to:
  /// **'Controls'**
  String get rsetSectionControls;

  /// No description provided for @rsetFlashOnChange.
  ///
  /// In en, this message translates to:
  /// **'Flash on page change'**
  String get rsetFlashOnChange;

  /// No description provided for @rsetFlashOnChangeSub.
  ///
  /// In en, this message translates to:
  /// **'Clear the screen between pages to drop ghosting'**
  String get rsetFlashOnChangeSub;

  /// No description provided for @rsetFlashDuration.
  ///
  /// In en, this message translates to:
  /// **'Flash duration'**
  String get rsetFlashDuration;

  /// No description provided for @rsetFlashDurationSub.
  ///
  /// In en, this message translates to:
  /// **'How long the screen stays cleared'**
  String get rsetFlashDurationSub;

  /// No description provided for @rsetFlashEvery.
  ///
  /// In en, this message translates to:
  /// **'Flash every'**
  String get rsetFlashEvery;

  /// No description provided for @rsetFlashEverySub.
  ///
  /// In en, this message translates to:
  /// **'Clear the screen once every few pages instead of every page'**
  String get rsetFlashEverySub;

  /// No description provided for @rsetFlashEveryUnit.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String rsetFlashEveryUnit(int count);

  /// No description provided for @rsetFlashWith.
  ///
  /// In en, this message translates to:
  /// **'Flash with'**
  String get rsetFlashWith;

  /// No description provided for @rsetFlashWithSub.
  ///
  /// In en, this message translates to:
  /// **'Which colour the screen is cleared to'**
  String get rsetFlashWithSub;

  /// No description provided for @rsetFlashWhite.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get rsetFlashWhite;

  /// No description provided for @rsetFlashBlack.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get rsetFlashBlack;

  /// No description provided for @rsetSectionDisplay.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get rsetSectionDisplay;

  /// No description provided for @rsetFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen mode'**
  String get rsetFullscreen;

  /// No description provided for @rsetFullscreenSub.
  ///
  /// In en, this message translates to:
  /// **'Hide the system bars while you read'**
  String get rsetFullscreenSub;

  /// No description provided for @rsetOrientation.
  ///
  /// In en, this message translates to:
  /// **'Screen orientation'**
  String get rsetOrientation;

  /// No description provided for @rsetOrientationSub.
  ///
  /// In en, this message translates to:
  /// **'Default keeps the reader the way you opened it'**
  String get rsetOrientationSub;

  /// No description provided for @rsetOrientDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get rsetOrientDefault;

  /// No description provided for @rsetOrientAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get rsetOrientAutomatic;

  /// No description provided for @rsetOrientPortrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get rsetOrientPortrait;

  /// No description provided for @rsetOrientLandscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get rsetOrientLandscape;

  /// No description provided for @rsetKeepScreenOn.
  ///
  /// In en, this message translates to:
  /// **'Keep screen on'**
  String get rsetKeepScreenOn;

  /// No description provided for @rsetKeepScreenOnSub.
  ///
  /// In en, this message translates to:
  /// **'Stop the display sleeping while a chapter is open'**
  String get rsetKeepScreenOnSub;

  /// No description provided for @rsetShowInfoBar.
  ///
  /// In en, this message translates to:
  /// **'Show information bar in reader'**
  String get rsetShowInfoBar;

  /// No description provided for @rsetShowInfoBarSub.
  ///
  /// In en, this message translates to:
  /// **'Progress, battery and time over the page'**
  String get rsetShowInfoBarSub;

  /// No description provided for @rsetTransparentInfoBar.
  ///
  /// In en, this message translates to:
  /// **'Transparent reader information bar'**
  String get rsetTransparentInfoBar;

  /// No description provided for @rsetTransparentInfoBarSub.
  ///
  /// In en, this message translates to:
  /// **'Off puts a dark strip behind the text instead'**
  String get rsetTransparentInfoBarSub;

  /// No description provided for @rsetShowChapterPopup.
  ///
  /// In en, this message translates to:
  /// **'Show chapter change popup'**
  String get rsetShowChapterPopup;

  /// No description provided for @rsetShowChapterPopupSub.
  ///
  /// In en, this message translates to:
  /// **'Say the chapter name when the page changes'**
  String get rsetShowChapterPopupSub;

  /// No description provided for @rsetSectionPages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get rsetSectionPages;

  /// No description provided for @rsetBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get rsetBackground;

  /// No description provided for @rsetBackgroundSub.
  ///
  /// In en, this message translates to:
  /// **'The colour behind the page'**
  String get rsetBackgroundSub;

  /// No description provided for @rsetBgDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get rsetBgDefault;

  /// No description provided for @rsetBgLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get rsetBgLight;

  /// No description provided for @rsetBgDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get rsetBgDark;

  /// No description provided for @rsetBgWhite.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get rsetBgWhite;

  /// No description provided for @rsetBgBlack.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get rsetBgBlack;

  /// No description provided for @rsetNumberedPages.
  ///
  /// In en, this message translates to:
  /// **'Numbered pages'**
  String get rsetNumberedPages;

  /// No description provided for @rsetNumberedPagesSub.
  ///
  /// In en, this message translates to:
  /// **'Print the page counter onto the page itself'**
  String get rsetNumberedPagesSub;

  /// No description provided for @rsetPreload.
  ///
  /// In en, this message translates to:
  /// **'Preload pages'**
  String get rsetPreload;

  /// No description provided for @rsetPreloadSub.
  ///
  /// In en, this message translates to:
  /// **'Fetch pages ahead of the one you are reading'**
  String get rsetPreloadSub;

  /// No description provided for @rsetPreloadAlways.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get rsetPreloadAlways;

  /// No description provided for @rsetPreloadWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Only on Wi-Fi'**
  String get rsetPreloadWifiOnly;

  /// No description provided for @rsetPreloadNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get rsetPreloadNever;

  /// No description provided for @rsetTwoPages.
  ///
  /// In en, this message translates to:
  /// **'Two pages in landscape'**
  String get rsetTwoPages;

  /// No description provided for @rsetTwoPagesSub.
  ///
  /// In en, this message translates to:
  /// **'Show a spread instead of a single page'**
  String get rsetTwoPagesSub;

  /// No description provided for @rsetReset.
  ///
  /// In en, this message translates to:
  /// **'Reset reader settings'**
  String get rsetReset;

  /// No description provided for @rsetResetSub.
  ///
  /// In en, this message translates to:
  /// **'Put every setting on this screen back to how it shipped'**
  String get rsetResetSub;

  /// No description provided for @rsetResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset reader settings?'**
  String get rsetResetTitle;

  /// No description provided for @rsetResetBody.
  ///
  /// In en, this message translates to:
  /// **'Every reader setting goes back to its default. Settings you have made on individual titles are not touched.'**
  String get rsetResetBody;

  /// No description provided for @settingsReaderActions.
  ///
  /// In en, this message translates to:
  /// **'Reader actions'**
  String get settingsReaderActions;

  /// No description provided for @ractMenuSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What a tap does in each part of the page'**
  String get ractMenuSubtitle;

  /// No description provided for @ractMenuOverflow.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get ractMenuOverflow;

  /// No description provided for @ractReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get ractReset;

  /// No description provided for @ractDisableAll.
  ///
  /// In en, this message translates to:
  /// **'Disable all'**
  String get ractDisableAll;

  /// No description provided for @ractResetDone.
  ///
  /// In en, this message translates to:
  /// **'Reader actions reset'**
  String get ractResetDone;

  /// No description provided for @ractDisabledAll.
  ///
  /// In en, this message translates to:
  /// **'All reader actions disabled'**
  String get ractDisabledAll;

  /// No description provided for @ractTapAction.
  ///
  /// In en, this message translates to:
  /// **'Tap action'**
  String get ractTapAction;

  /// No description provided for @ractLongTapAction.
  ///
  /// In en, this message translates to:
  /// **'Long tap action'**
  String get ractLongTapAction;

  /// No description provided for @ractActionNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get ractActionNone;

  /// No description provided for @ractActionNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get ractActionNextPage;

  /// No description provided for @ractActionPrevPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get ractActionPrevPage;

  /// No description provided for @ractActionNextChapter.
  ///
  /// In en, this message translates to:
  /// **'Next chapter'**
  String get ractActionNextChapter;

  /// No description provided for @ractActionPrevChapter.
  ///
  /// In en, this message translates to:
  /// **'Previous chapter'**
  String get ractActionPrevChapter;

  /// No description provided for @ractActionToggleUi.
  ///
  /// In en, this message translates to:
  /// **'Show/hide UI'**
  String get ractActionToggleUi;

  /// No description provided for @ractActionShowMenu.
  ///
  /// In en, this message translates to:
  /// **'Show menu'**
  String get ractActionShowMenu;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcomeTitle;

  /// No description provided for @welcomeIntro.
  ///
  /// In en, this message translates to:
  /// **'Yomou reads from community sources that each publish in their own languages and formats. Pick what you read and Explore, Search and Suggestions will favour it. Nothing here is permanent — you can change it later in Settings.'**
  String get welcomeIntro;

  /// No description provided for @welcomeRestoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get welcomeRestoreBackup;

  /// No description provided for @welcomeLoginSync.
  ///
  /// In en, this message translates to:
  /// **'Login to sync account'**
  String get welcomeLoginSync;

  /// No description provided for @welcomeComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get welcomeComingSoon;

  /// No description provided for @welcomeLocalDirs.
  ///
  /// In en, this message translates to:
  /// **'Local manga directories'**
  String get welcomeLocalDirs;

  /// No description provided for @welcomeLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get welcomeLanguages;

  /// No description provided for @welcomeType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get welcomeType;

  /// No description provided for @welcomeStart.
  ///
  /// In en, this message translates to:
  /// **'Start reading'**
  String get welcomeStart;

  /// No description provided for @backupRestoreDone.
  ///
  /// In en, this message translates to:
  /// **'Restored {count} items'**
  String backupRestoreDone(int count);

  /// No description provided for @backupRestoreKeptNewer.
  ///
  /// In en, this message translates to:
  /// **'{count} kept — already further along on this device'**
  String backupRestoreKeptNewer(int count);

  /// No description provided for @backupRestoreNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing to restore in that file'**
  String get backupRestoreNone;

  /// No description provided for @settingsContentPreferences.
  ///
  /// In en, this message translates to:
  /// **'Content preferences'**
  String get settingsContentPreferences;

  /// No description provided for @settingsContentPreferencesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The languages and formats you read'**
  String get settingsContentPreferencesSubtitle;

  /// No description provided for @langEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get langEnglish;

  /// No description provided for @langSpanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get langSpanish;

  /// No description provided for @langPortuguese.
  ///
  /// In en, this message translates to:
  /// **'Portuguese'**
  String get langPortuguese;

  /// No description provided for @langFrench.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get langFrench;

  /// No description provided for @langJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get langJapanese;

  /// No description provided for @langKorean.
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get langKorean;

  /// No description provided for @langChinese.
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get langChinese;

  /// No description provided for @langArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get langArabic;

  /// No description provided for @langRussian.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get langRussian;

  /// No description provided for @langItalian.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get langItalian;

  /// No description provided for @langGerman.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get langGerman;

  /// No description provided for @langIndonesian.
  ///
  /// In en, this message translates to:
  /// **'Indonesian'**
  String get langIndonesian;

  /// No description provided for @formatManga.
  ///
  /// In en, this message translates to:
  /// **'Manga'**
  String get formatManga;

  /// No description provided for @formatManhwa.
  ///
  /// In en, this message translates to:
  /// **'Manhwa'**
  String get formatManhwa;

  /// No description provided for @formatManhua.
  ///
  /// In en, this message translates to:
  /// **'Manhua'**
  String get formatManhua;

  /// No description provided for @formatNovel.
  ///
  /// In en, this message translates to:
  /// **'Novel'**
  String get formatNovel;

  /// No description provided for @presetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get presetsTitle;

  /// No description provided for @presetsAllSources.
  ///
  /// In en, this message translates to:
  /// **'All sources'**
  String get presetsAllSources;

  /// No description provided for @presetsMySources.
  ///
  /// In en, this message translates to:
  /// **'My sources'**
  String get presetsMySources;

  /// No description provided for @presetsManage.
  ///
  /// In en, this message translates to:
  /// **'Manage presets'**
  String get presetsManage;

  /// No description provided for @presetsNew.
  ///
  /// In en, this message translates to:
  /// **'New preset'**
  String get presetsNew;

  /// No description provided for @presetsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit preset'**
  String get presetsEdit;

  /// No description provided for @presetsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete preset'**
  String get presetsDelete;

  /// No description provided for @presetsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String presetsDeleteConfirm(String name);

  /// No description provided for @presetsRename.
  ///
  /// In en, this message translates to:
  /// **'Rename preset'**
  String get presetsRename;

  /// No description provided for @presetsNameHint.
  ///
  /// In en, this message translates to:
  /// **'Preset name'**
  String get presetsNameHint;

  /// No description provided for @presetsLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get presetsLanguages;

  /// No description provided for @presetsCreateFromCurrent.
  ///
  /// In en, this message translates to:
  /// **'Save current selection'**
  String get presetsCreateFromCurrent;

  /// No description provided for @presetsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No presets yet'**
  String get presetsEmpty;

  /// No description provided for @presetsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get presetsCancel;

  /// No description provided for @presetsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get presetsSave;

  /// No description provided for @presetsDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get presetsDeleteAction;

  /// No description provided for @presetsDefaultName.
  ///
  /// In en, this message translates to:
  /// **'My sources'**
  String get presetsDefaultName;

  /// No description provided for @whatsNewTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get whatsNewTitle;

  /// No description provided for @whatsNewVersionTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s new in {version}'**
  String whatsNewVersionTitle(String version);

  /// No description provided for @whatsNewGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get whatsNewGotIt;

  /// No description provided for @changelogAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get changelogAdded;

  /// No description provided for @changelogChanged.
  ///
  /// In en, this message translates to:
  /// **'Changed'**
  String get changelogChanged;

  /// No description provided for @changelogFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get changelogFixed;

  /// No description provided for @changelogRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get changelogRemoved;

  /// No description provided for @changelogDeprecated.
  ///
  /// In en, this message translates to:
  /// **'Deprecated'**
  String get changelogDeprecated;

  /// No description provided for @changelogSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get changelogSecurity;

  /// No description provided for @changelogPerformance.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get changelogPerformance;

  /// No description provided for @settingsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get settingsReset;

  /// No description provided for @settingsResetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reset settings or erase everything'**
  String get settingsResetSubtitle;

  /// No description provided for @settingsResetSettingsSection.
  ///
  /// In en, this message translates to:
  /// **'Reset settings'**
  String get settingsResetSettingsSection;

  /// No description provided for @settingsResetSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore the areas you pick to their defaults. Your library, history and downloads are kept.'**
  String get settingsResetSettingsSubtitle;

  /// No description provided for @settingsGroupAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsGroupAppearance;

  /// No description provided for @settingsGroupContent.
  ///
  /// In en, this message translates to:
  /// **'Content preferences & presets'**
  String get settingsGroupContent;

  /// No description provided for @settingsGroupReader.
  ///
  /// In en, this message translates to:
  /// **'Reader'**
  String get settingsGroupReader;

  /// No description provided for @settingsGroupNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsGroupNotifications;

  /// No description provided for @settingsGroupStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage & downloads'**
  String get settingsGroupStorage;

  /// No description provided for @settingsGroupSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get settingsGroupSources;

  /// No description provided for @settingsGroupReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get settingsGroupReading;

  /// No description provided for @settingsGroupFinding.
  ///
  /// In en, this message translates to:
  /// **'Finding manga'**
  String get settingsGroupFinding;

  /// No description provided for @settingsGroupData.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get settingsGroupData;

  /// No description provided for @settingsGroupApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get settingsGroupApp;

  /// No description provided for @settingsResetSelected.
  ///
  /// In en, this message translates to:
  /// **'Reset selected'**
  String get settingsResetSelected;

  /// No description provided for @settingsResetCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsResetCancel;

  /// No description provided for @settingsResetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset selected settings?'**
  String get settingsResetConfirmTitle;

  /// No description provided for @settingsResetConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'These settings go back to their defaults. This can\'t be undone.'**
  String get settingsResetConfirmBody;

  /// No description provided for @settingsEraseSection.
  ///
  /// In en, this message translates to:
  /// **'Erase all data'**
  String get settingsEraseSection;

  /// No description provided for @settingsEraseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your library, history, downloads and every setting. The app comes back exactly like a fresh install.'**
  String get settingsEraseSubtitle;

  /// No description provided for @settingsEraseTitle.
  ///
  /// In en, this message translates to:
  /// **'Erase all data'**
  String get settingsEraseTitle;

  /// No description provided for @settingsEraseConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Erase all data?'**
  String get settingsEraseConfirmTitle;

  /// No description provided for @settingsEraseConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your favorites, history, downloads and settings. Type {word} to confirm.'**
  String settingsEraseConfirmBody(String word);

  /// No description provided for @settingsEraseConfirmHint.
  ///
  /// In en, this message translates to:
  /// **'Type {word}'**
  String settingsEraseConfirmHint(String word);

  /// No description provided for @settingsEraseButton.
  ///
  /// In en, this message translates to:
  /// **'Erase everything'**
  String get settingsEraseButton;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @privacyPolicySubtitle.
  ///
  /// In en, this message translates to:
  /// **'How Yomou handles your data'**
  String get privacyPolicySubtitle;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get termsOfService;

  /// No description provided for @termsOfServiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Terms of use for Yomou'**
  String get termsOfServiceSubtitle;

  /// No description provided for @privacyPolicyBody.
  ///
  /// In en, this message translates to:
  /// **'Yomou is a manga reader. It stores your library, reading progress, favorites, bookmarks and settings locally on your device. Yomou does not collect personal data, run analytics, or include advertising.\n\nNetwork requests are made only to the manga sources you choose and to optional services you enable (cloud backup, update checks). Source requests use the source\'s own endpoints.\n\nOptional cloud backup (Google Drive / WebDAV) uploads an encrypted or plain backup of your library to a location you choose; Yomou never reads or transmits anything else. You can disable or delete these at any time.\n\nYou can export or erase all your data from Settings → Reset. Uninstalling the app removes all locally stored data.\n\nContact: see the project repository for support.'**
  String get privacyPolicyBody;

  /// No description provided for @termsOfServiceBody.
  ///
  /// In en, this message translates to:
  /// **'By using Yomou you agree to these terms.\n\nYomou is provided as-is, without warranty. It is a reader for manga hosted by third-party sources; you are responsible for the content you access and for complying with the terms of those sources and applicable law.\n\nYomou does not host, distribute or modify manga content. Cloud backup and sync features are optional and use your own storage (Google Drive / WebDAV); you are responsible for that storage.\n\nYou may export or delete your data at any time. The app may be updated to add or change features.\n\nFor questions, see the project repository.'**
  String get termsOfServiceBody;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
