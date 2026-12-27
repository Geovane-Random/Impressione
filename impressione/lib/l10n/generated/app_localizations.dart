import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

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
    Locale('pt'),
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Impressione - Wireless Print Server'**
  String get appTitle;

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Impressione'**
  String get appName;

  /// No description provided for @appVersionShort.
  ///
  /// In en, this message translates to:
  /// **'1.5 • Flutter'**
  String get appVersionShort;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @stopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get stopped;

  /// No description provided for @isolated.
  ///
  /// In en, this message translates to:
  /// **'Isolated'**
  String get isolated;

  /// No description provided for @hybrid.
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get hybrid;

  /// No description provided for @navSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get navSend;

  /// No description provided for @navReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive'**
  String get navReceive;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navLogs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get navLogs;

  /// No description provided for @receivedNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'File received'**
  String get receivedNoticeTitle;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'VIEW'**
  String get view;

  /// No description provided for @autoPrintTag.
  ///
  /// In en, this message translates to:
  /// **'Auto-Print'**
  String get autoPrintTag;

  /// No description provided for @logsTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity Audit and Logs'**
  String get logsTitle;

  /// No description provided for @logsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Real-time monitoring of the Impressione protocol and print queue.'**
  String get logsSubtitle;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @logsCopied.
  ///
  /// In en, this message translates to:
  /// **'Logs copied to clipboard.'**
  String get logsCopied;

  /// No description provided for @waitingForEvents.
  ///
  /// In en, this message translates to:
  /// **'Waiting for system events...'**
  String get waitingForEvents;

  /// No description provided for @sendTitle.
  ///
  /// In en, this message translates to:
  /// **'Send Documents'**
  String get sendTitle;

  /// No description provided for @sendSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select files and a destination node on the local network.'**
  String get sendSubtitle;

  /// No description provided for @refreshNetwork.
  ///
  /// In en, this message translates to:
  /// **'Refresh Network'**
  String get refreshNetwork;

  /// No description provided for @printOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Destination Print Options'**
  String get printOptionsTitle;

  /// No description provided for @printOptionsDescription.
  ///
  /// In en, this message translates to:
  /// **'Set pages, paper, and layout. The destination applies these options when printing; page ranges apply to PDFs.'**
  String get printOptionsDescription;

  /// No description provided for @thermalOptionsDescription.
  ///
  /// In en, this message translates to:
  /// **'Roll length is calculated from the content. Thermal roll width is fixed; orientation does not apply.'**
  String get thermalOptionsDescription;

  /// No description provided for @pages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get pages;

  /// No description provided for @pagesHint.
  ///
  /// In en, this message translates to:
  /// **'all or 1-3,5'**
  String get pagesHint;

  /// No description provided for @pagesHelper.
  ///
  /// In en, this message translates to:
  /// **'Use page numbers starting at 1.'**
  String get pagesHelper;

  /// No description provided for @paper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get paper;

  /// No description provided for @originalPaper.
  ///
  /// In en, this message translates to:
  /// **'Original / A4 for images'**
  String get originalPaper;

  /// No description provided for @a4.
  ///
  /// In en, this message translates to:
  /// **'A4'**
  String get a4;

  /// No description provided for @letter.
  ///
  /// In en, this message translates to:
  /// **'Letter'**
  String get letter;

  /// No description provided for @legal.
  ///
  /// In en, this message translates to:
  /// **'Legal'**
  String get legal;

  /// No description provided for @thermal58.
  ///
  /// In en, this message translates to:
  /// **'Thermal 58 mm'**
  String get thermal58;

  /// No description provided for @thermal80.
  ///
  /// In en, this message translates to:
  /// **'Thermal 80 mm'**
  String get thermal80;

  /// No description provided for @customThermal.
  ///
  /// In en, this message translates to:
  /// **'Custom thermal'**
  String get customThermal;

  /// No description provided for @rollWidth.
  ///
  /// In en, this message translates to:
  /// **'Roll width (mm)'**
  String get rollWidth;

  /// No description provided for @rollWidthRange.
  ///
  /// In en, this message translates to:
  /// **'20–200 mm'**
  String get rollWidthRange;

  /// No description provided for @invalidRollWidth.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid width.'**
  String get invalidRollWidth;

  /// No description provided for @orientation.
  ///
  /// In en, this message translates to:
  /// **'Orientation'**
  String get orientation;

  /// No description provided for @automatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get automatic;

  /// No description provided for @portrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get portrait;

  /// No description provided for @landscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get landscape;

  /// No description provided for @scaling.
  ///
  /// In en, this message translates to:
  /// **'Scaling'**
  String get scaling;

  /// No description provided for @fit.
  ///
  /// In en, this message translates to:
  /// **'Fit (no cropping)'**
  String get fit;

  /// No description provided for @fill.
  ///
  /// In en, this message translates to:
  /// **'Fill (crop)'**
  String get fill;

  /// No description provided for @filesToSend.
  ///
  /// In en, this message translates to:
  /// **'Files to Send ({count})'**
  String filesToSend(Object count);

  /// No description provided for @clearFiles.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearFiles;

  /// No description provided for @addFiles.
  ///
  /// In en, this message translates to:
  /// **'Add Files'**
  String get addFiles;

  /// No description provided for @dropFilesHere.
  ///
  /// In en, this message translates to:
  /// **'Drop files here.'**
  String get dropFilesHere;

  /// No description provided for @dragDropFiles.
  ///
  /// In en, this message translates to:
  /// **'Drag files here or choose Add Files.'**
  String get dragDropFiles;

  /// No description provided for @pagesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Pages: unavailable'**
  String get pagesUnavailable;

  /// No description provided for @countingPages.
  ///
  /// In en, this message translates to:
  /// **'Counting pages...'**
  String get countingPages;

  /// No description provided for @pageCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} page} other{{count} pages}}'**
  String pageCount(num count);

  /// No description provided for @discoveredDevices.
  ///
  /// In en, this message translates to:
  /// **'Discovered Network Devices ({count})'**
  String discoveredDevices(Object count);

  /// No description provided for @manualIp.
  ///
  /// In en, this message translates to:
  /// **'Enter IP Manually'**
  String get manualIp;

  /// No description provided for @searchingDevices.
  ///
  /// In en, this message translates to:
  /// **'Searching for Impressione devices on the local network...'**
  String get searchingDevices;

  /// No description provided for @ensureNetwork.
  ///
  /// In en, this message translates to:
  /// **'Make sure the other device is active on the same Wi-Fi/Ethernet network.'**
  String get ensureNetwork;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get sending;

  /// No description provided for @transferStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting transfer...'**
  String get transferStarting;

  /// No description provided for @awaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for handshake approval...'**
  String get awaitingApproval;

  /// No description provided for @handshakeFailed.
  ///
  /// In en, this message translates to:
  /// **'Handshake failed'**
  String get handshakeFailed;

  /// No description provided for @transferFailed.
  ///
  /// In en, this message translates to:
  /// **'Transfer failed'**
  String get transferFailed;

  /// No description provided for @invalidPageRange.
  ///
  /// In en, this message translates to:
  /// **'Invalid page range.'**
  String get invalidPageRange;

  /// No description provided for @sendingFile.
  ///
  /// In en, this message translates to:
  /// **'Sending {fileName} ({percent}%)'**
  String sendingFile(Object fileName, Object percent);

  /// No description provided for @transferComplete.
  ///
  /// In en, this message translates to:
  /// **'Transfer completed successfully!'**
  String get transferComplete;

  /// No description provided for @selectDeviceToSend.
  ///
  /// In en, this message translates to:
  /// **'Select a destination device to send'**
  String get selectDeviceToSend;

  /// No description provided for @sendToDevice.
  ///
  /// In en, this message translates to:
  /// **'Send to {device}'**
  String sendToDevice(Object device);

  /// No description provided for @connectManualIp.
  ///
  /// In en, this message translates to:
  /// **'Connect via Manual IP'**
  String get connectManualIp;

  /// No description provided for @ipAddressExample.
  ///
  /// In en, this message translates to:
  /// **'IP address (e.g. 192.168.1.50)'**
  String get ipAddressExample;

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// No description provided for @manualNode.
  ///
  /// In en, this message translates to:
  /// **'Manual node ({ip})'**
  String manualNode(Object ip);

  /// No description provided for @receiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Receive and Print'**
  String get receiveTitle;

  /// No description provided for @receiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage files received over the network and the destination printer.'**
  String get receiveSubtitle;

  /// No description provided for @openReceivedFolder.
  ///
  /// In en, this message translates to:
  /// **'Open Received Folder'**
  String get openReceivedFolder;

  /// No description provided for @receiveServerActive.
  ///
  /// In en, this message translates to:
  /// **'RECEIVING SERVER ACTIVE'**
  String get receiveServerActive;

  /// No description provided for @receiveServerStopped.
  ///
  /// In en, this message translates to:
  /// **'RECEIVING SERVER STOPPED'**
  String get receiveServerStopped;

  /// No description provided for @isolatedFromLocalSend.
  ///
  /// In en, this message translates to:
  /// **'Isolated from LocalSend'**
  String get isolatedFromLocalSend;

  /// No description provided for @hybridMode.
  ///
  /// In en, this message translates to:
  /// **'Hybrid Mode'**
  String get hybridMode;

  /// No description provided for @destinationPrinter.
  ///
  /// In en, this message translates to:
  /// **'Destination Printer'**
  String get destinationPrinter;

  /// No description provided for @noPrintersFound.
  ///
  /// In en, this message translates to:
  /// **'No printers found in the operating system.'**
  String get noPrintersFound;

  /// No description provided for @selectedPrinter.
  ///
  /// In en, this message translates to:
  /// **'Selected Printer'**
  String get selectedPrinter;

  /// No description provided for @autoPrintOnReceive.
  ///
  /// In en, this message translates to:
  /// **'Print Automatically on Receive'**
  String get autoPrintOnReceive;

  /// No description provided for @autoPrintOnReceiveDescription.
  ///
  /// In en, this message translates to:
  /// **'Print to the selected printer as soon as a document arrives.'**
  String get autoPrintOnReceiveDescription;

  /// No description provided for @receivedQueue.
  ///
  /// In en, this message translates to:
  /// **'Received Documents ({count})'**
  String receivedQueue(Object count);

  /// No description provided for @noReceivedDocuments.
  ///
  /// In en, this message translates to:
  /// **'No documents received yet.'**
  String get noReceivedDocuments;

  /// No description provided for @receivedEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Files sent by another Impressione device will appear here automatically.'**
  String get receivedEmptyHint;

  /// No description provided for @receivedFileInfo.
  ///
  /// In en, this message translates to:
  /// **'{size} KB • {time} • From: {sender}'**
  String receivedFileInfo(Object sender, Object size, Object time);

  /// No description provided for @printedOn.
  ///
  /// In en, this message translates to:
  /// **'Printed on {printer}'**
  String printedOn(Object printer);

  /// No description provided for @savedToDisk.
  ///
  /// In en, this message translates to:
  /// **'Saved to disk'**
  String get savedToDisk;

  /// No description provided for @openFile.
  ///
  /// In en, this message translates to:
  /// **'Open File'**
  String get openFile;

  /// No description provided for @reprint.
  ///
  /// In en, this message translates to:
  /// **'Print Again'**
  String get reprint;

  /// No description provided for @print.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get print;

  /// No description provided for @printDocument.
  ///
  /// In en, this message translates to:
  /// **'Print Document'**
  String get printDocument;

  /// No description provided for @fileName.
  ///
  /// In en, this message translates to:
  /// **'File: {fileName}'**
  String fileName(Object fileName);

  /// No description provided for @choosePrinter.
  ///
  /// In en, this message translates to:
  /// **'Choose a printer:'**
  String get choosePrinter;

  /// No description provided for @dispatch.
  ///
  /// In en, this message translates to:
  /// **'Send to Printer'**
  String get dispatch;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Configure network isolation, the server, and printing preferences.'**
  String get settingsSubtitle;

  /// No description provided for @networkIsolation.
  ///
  /// In en, this message translates to:
  /// **'Network Isolation'**
  String get networkIsolation;

  /// No description provided for @isolateOfficialLocalSend.
  ///
  /// In en, this message translates to:
  /// **'Isolate from Official LocalSend'**
  String get isolateOfficialLocalSend;

  /// No description provided for @isolateDescription.
  ///
  /// In en, this message translates to:
  /// **'Uses Impressione\'s own port and multicast channel (53388 / 224.0.0.188). Prevents official LocalSend instances from interfering or causing port conflicts.'**
  String get isolateDescription;

  /// No description provided for @networkServer.
  ///
  /// In en, this message translates to:
  /// **'Network Server'**
  String get networkServer;

  /// No description provided for @enableReceiveServer.
  ///
  /// In en, this message translates to:
  /// **'Enable Receiving Server'**
  String get enableReceiveServer;

  /// No description provided for @enableReceiveServerDescription.
  ///
  /// In en, this message translates to:
  /// **'Allows other devices on the network to send files for printing.'**
  String get enableReceiveServerDescription;

  /// No description provided for @localIpAddress.
  ///
  /// In en, this message translates to:
  /// **'Local IP Address'**
  String get localIpAddress;

  /// No description provided for @activePort.
  ///
  /// In en, this message translates to:
  /// **'Active Port'**
  String get activePort;

  /// No description provided for @printerConfiguration.
  ///
  /// In en, this message translates to:
  /// **'Printer Configuration'**
  String get printerConfiguration;

  /// No description provided for @noPhysicalPrinters.
  ///
  /// In en, this message translates to:
  /// **'No physical printers detected by the operating system.'**
  String get noPhysicalPrinters;

  /// No description provided for @defaultPrinterForReceiving.
  ///
  /// In en, this message translates to:
  /// **'Default Printer for Received Jobs:'**
  String get defaultPrinterForReceiving;

  /// No description provided for @defaultFromOs.
  ///
  /// In en, this message translates to:
  /// **'(System default)'**
  String get defaultFromOs;

  /// No description provided for @androidPrinterNote.
  ///
  /// In en, this message translates to:
  /// **'Printers are detected and selected in Android\'s native print dialog.'**
  String get androidPrinterNote;

  /// No description provided for @manageAndroidPrintServices.
  ///
  /// In en, this message translates to:
  /// **'Manage Print Services'**
  String get manageAndroidPrintServices;

  /// No description provided for @manageSystemPrinters.
  ///
  /// In en, this message translates to:
  /// **'Manage System Printers'**
  String get manageSystemPrinters;

  /// No description provided for @windowsPrinterTitle.
  ///
  /// In en, this message translates to:
  /// **'Make available as a Windows printer'**
  String get windowsPrinterTitle;

  /// No description provided for @windowsPrinterDescription.
  ///
  /// In en, this message translates to:
  /// **'Registers an Impressione IPP queue. Windows may ask for administrative confirmation; the app must be open or start with Windows.'**
  String get windowsPrinterDescription;

  /// No description provided for @windowsPrinterUpdateError.
  ///
  /// In en, this message translates to:
  /// **'Could not update the Windows queue: {error}'**
  String windowsPrinterUpdateError(Object error);

  /// No description provided for @autoPrintSettingsDescription.
  ///
  /// In en, this message translates to:
  /// **'Print documents and images to the spooler as soon as an upload finishes.'**
  String get autoPrintSettingsDescription;

  /// No description provided for @directPrint.
  ///
  /// In en, this message translates to:
  /// **'Direct Printing'**
  String get directPrint;

  /// No description provided for @directPrintDescription.
  ///
  /// In en, this message translates to:
  /// **'Send directly to the printer. Turn this off to open print preview and adjust the job.'**
  String get directPrintDescription;

  /// No description provided for @deleteTemporaryFile.
  ///
  /// In en, this message translates to:
  /// **'Delete Temporary File After Printing'**
  String get deleteTemporaryFile;

  /// No description provided for @deleteTemporaryFileDescription.
  ///
  /// In en, this message translates to:
  /// **'Remove the file from the temporary folder after it is successfully sent to the print queue.'**
  String get deleteTemporaryFileDescription;

  /// No description provided for @testPrint.
  ///
  /// In en, this message translates to:
  /// **'Print Test Page'**
  String get testPrint;

  /// No description provided for @startupConfiguration.
  ///
  /// In en, this message translates to:
  /// **'System Startup'**
  String get startupConfiguration;

  /// No description provided for @launchAtStartup.
  ///
  /// In en, this message translates to:
  /// **'Start with the system'**
  String get launchAtStartup;

  /// No description provided for @launchAtStartupDescription.
  ///
  /// In en, this message translates to:
  /// **'Open Impressione when you sign in to Windows, Linux, or macOS.'**
  String get launchAtStartupDescription;

  /// No description provided for @launchAtStartupError.
  ///
  /// In en, this message translates to:
  /// **'Could not change the startup setting: {error}'**
  String launchAtStartupError(Object error);

  /// No description provided for @networkDeviceName.
  ///
  /// In en, this message translates to:
  /// **'Network Device Name (Alias)'**
  String get networkDeviceName;

  /// No description provided for @enterNodeName.
  ///
  /// In en, this message translates to:
  /// **'Enter a device name'**
  String get enterNodeName;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @deviceNameUpdated.
  ///
  /// In en, this message translates to:
  /// **'Device name updated successfully.'**
  String get deviceNameUpdated;

  /// No description provided for @aboutLicenses.
  ///
  /// In en, this message translates to:
  /// **'About and Licenses'**
  String get aboutLicenses;

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicyTitle;

  /// No description provided for @privacyPolicyAction.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicyAction;

  /// No description provided for @privacyPolicyLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the privacy policy.'**
  String get privacyPolicyLoadError;

  /// No description provided for @supportProjectTitle.
  ///
  /// In en, this message translates to:
  /// **'Support Impressione'**
  String get supportProjectTitle;

  /// No description provided for @supportProjectDescription.
  ///
  /// In en, this message translates to:
  /// **'If you would like to support the project, make a one-time purchase of the gold icon. The price is set and displayed by Google Play.'**
  String get supportProjectDescription;

  /// No description provided for @goldIconPurchaseButton.
  ///
  /// In en, this message translates to:
  /// **'Support for {price}'**
  String goldIconPurchaseButton(String price);

  /// No description provided for @goldIconProductLoading.
  ///
  /// In en, this message translates to:
  /// **'Checking Google Play...'**
  String get goldIconProductLoading;

  /// No description provided for @goldIconStoreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Google Play is currently unavailable.'**
  String get goldIconStoreUnavailable;

  /// No description provided for @goldIconProductUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The support item is unavailable. Please try again later.'**
  String get goldIconProductUnavailable;

  /// No description provided for @goldIconPurchaseError.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the purchase: {error}'**
  String goldIconPurchaseError(String error);

  /// No description provided for @goldIconPurchasePending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for purchase confirmation...'**
  String get goldIconPurchasePending;

  /// No description provided for @goldIconUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Gold icon unlocked'**
  String get goldIconUnlocked;

  /// No description provided for @goldIconEnable.
  ///
  /// In en, this message translates to:
  /// **'Use gold icon'**
  String get goldIconEnable;

  /// No description provided for @restorePurchases.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get restorePurchases;

  /// No description provided for @goldIconRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring...'**
  String get goldIconRestoring;

  /// No description provided for @goldIconRestoreError.
  ///
  /// In en, this message translates to:
  /// **'Could not restore the purchase: {error}'**
  String goldIconRestoreError(String error);

  /// No description provided for @goldIconChangeError.
  ///
  /// In en, this message translates to:
  /// **'Could not change the app icon: {error}'**
  String goldIconChangeError(String error);

  /// No description provided for @versionDisplay.
  ///
  /// In en, this message translates to:
  /// **'Impressione 1.5 (1.5.0+2)'**
  String get versionDisplay;

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'Distributed under the Apache License, Version 2.0.\nNetwork and discovery layer adapted from LocalSend (Apache 2.0) for local network printing.'**
  String get aboutDescription;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About the App'**
  String get aboutApp;

  /// No description provided for @viewLicenses.
  ///
  /// In en, this message translates to:
  /// **'View Licenses and Notices'**
  String get viewLicenses;

  /// No description provided for @openPrintSettingsError.
  ///
  /// In en, this message translates to:
  /// **'Could not open print settings: {error}'**
  String openPrintSettingsError(Object error);

  /// No description provided for @openPrinterSettingsError.
  ///
  /// In en, this message translates to:
  /// **'Could not open printer settings: {error}'**
  String openPrinterSettingsError(Object error);

  /// No description provided for @printSettingsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Print settings are not available on this Android device.'**
  String get printSettingsUnavailable;

  /// No description provided for @noPrintersDetected.
  ///
  /// In en, this message translates to:
  /// **'No physical printers detected by the operating system.'**
  String get noPrintersDetected;

  /// No description provided for @applicationVersion.
  ///
  /// In en, this message translates to:
  /// **'1.5 (1.5.0+2)'**
  String get applicationVersion;

  /// No description provided for @applicationLegalese.
  ///
  /// In en, this message translates to:
  /// **'Copyright 2026 Geovane-Random (https://github.com/Geovane-Random)\nLicensed under the Apache License, Version 2.0.\nNetwork and discovery layer attributed to LocalSend (Apache 2.0) and adapted for local network printing.'**
  String get applicationLegalese;

  /// No description provided for @licensePageLegalese.
  ///
  /// In en, this message translates to:
  /// **'Copyright 2026 Geovane-Random (https://github.com/Geovane-Random)\nLicensed under the Apache License, Version 2.0.\nSee LICENSE and NOTICE in the repository root for the complete terms and LocalSend (Apache 2.0) attribution.'**
  String get licensePageLegalese;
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
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
