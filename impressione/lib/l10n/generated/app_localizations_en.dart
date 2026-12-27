// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Impressione - Wireless Print Server';

  @override
  String get appName => 'Impressione';

  @override
  String get appVersionShort => '1.5 • Flutter';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Offline';

  @override
  String get active => 'Active';

  @override
  String get stopped => 'Stopped';

  @override
  String get isolated => 'Isolated';

  @override
  String get hybrid => 'Hybrid';

  @override
  String get navSend => 'Send';

  @override
  String get navReceive => 'Receive';

  @override
  String get navSettings => 'Settings';

  @override
  String get navLogs => 'Logs';

  @override
  String get receivedNoticeTitle => 'File received';

  @override
  String get view => 'VIEW';

  @override
  String get autoPrintTag => 'Auto-Print';

  @override
  String get logsTitle => 'Activity Audit and Logs';

  @override
  String get logsSubtitle =>
      'Real-time monitoring of the Impressione protocol and print queue.';

  @override
  String get copy => 'Copy';

  @override
  String get clear => 'Clear';

  @override
  String get logsCopied => 'Logs copied to clipboard.';

  @override
  String get waitingForEvents => 'Waiting for system events...';

  @override
  String get sendTitle => 'Send Documents';

  @override
  String get sendSubtitle =>
      'Select files and a destination node on the local network.';

  @override
  String get refreshNetwork => 'Refresh Network';

  @override
  String get printOptionsTitle => 'Destination Print Options';

  @override
  String get printOptionsDescription =>
      'Set pages, paper, and layout. The destination applies these options when printing; page ranges apply to PDFs.';

  @override
  String get thermalOptionsDescription =>
      'Roll length is calculated from the content. Thermal roll width is fixed; orientation does not apply.';

  @override
  String get pages => 'Pages';

  @override
  String get pagesHint => 'all or 1-3,5';

  @override
  String get pagesHelper => 'Use page numbers starting at 1.';

  @override
  String get paper => 'Paper';

  @override
  String get originalPaper => 'Original / A4 for images';

  @override
  String get a4 => 'A4';

  @override
  String get letter => 'Letter';

  @override
  String get legal => 'Legal';

  @override
  String get thermal58 => 'Thermal 58 mm';

  @override
  String get thermal80 => 'Thermal 80 mm';

  @override
  String get customThermal => 'Custom thermal';

  @override
  String get rollWidth => 'Roll width (mm)';

  @override
  String get rollWidthRange => '20–200 mm';

  @override
  String get invalidRollWidth => 'Enter a valid width.';

  @override
  String get orientation => 'Orientation';

  @override
  String get automatic => 'Automatic';

  @override
  String get portrait => 'Portrait';

  @override
  String get landscape => 'Landscape';

  @override
  String get scaling => 'Scaling';

  @override
  String get fit => 'Fit (no cropping)';

  @override
  String get fill => 'Fill (crop)';

  @override
  String filesToSend(Object count) {
    return 'Files to Send ($count)';
  }

  @override
  String get clearFiles => 'Clear';

  @override
  String get addFiles => 'Add Files';

  @override
  String get dropFilesHere => 'Drop files here.';

  @override
  String get dragDropFiles => 'Drag files here or choose Add Files.';

  @override
  String get pagesUnavailable => 'Pages: unavailable';

  @override
  String get countingPages => 'Counting pages...';

  @override
  String pageCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '$count page',
    );
    return '$_temp0';
  }

  @override
  String discoveredDevices(Object count) {
    return 'Discovered Network Devices ($count)';
  }

  @override
  String get manualIp => 'Enter IP Manually';

  @override
  String get searchingDevices =>
      'Searching for Impressione devices on the local network...';

  @override
  String get ensureNetwork =>
      'Make sure the other device is active on the same Wi-Fi/Ethernet network.';

  @override
  String get sending => 'Sending...';

  @override
  String get transferStarting => 'Starting transfer...';

  @override
  String get awaitingApproval => 'Waiting for handshake approval...';

  @override
  String get handshakeFailed => 'Handshake failed';

  @override
  String get transferFailed => 'Transfer failed';

  @override
  String get invalidPageRange => 'Invalid page range.';

  @override
  String sendingFile(Object fileName, Object percent) {
    return 'Sending $fileName ($percent%)';
  }

  @override
  String get transferComplete => 'Transfer completed successfully!';

  @override
  String get selectDeviceToSend => 'Select a destination device to send';

  @override
  String sendToDevice(Object device) {
    return 'Send to $device';
  }

  @override
  String get connectManualIp => 'Connect via Manual IP';

  @override
  String get ipAddressExample => 'IP address (e.g. 192.168.1.50)';

  @override
  String get port => 'Port';

  @override
  String get cancel => 'Cancel';

  @override
  String get connect => 'Connect';

  @override
  String manualNode(Object ip) {
    return 'Manual node ($ip)';
  }

  @override
  String get receiveTitle => 'Receive and Print';

  @override
  String get receiveSubtitle =>
      'Manage files received over the network and the destination printer.';

  @override
  String get openReceivedFolder => 'Open Received Folder';

  @override
  String get receiveServerActive => 'RECEIVING SERVER ACTIVE';

  @override
  String get receiveServerStopped => 'RECEIVING SERVER STOPPED';

  @override
  String get isolatedFromLocalSend => 'Isolated from LocalSend';

  @override
  String get hybridMode => 'Hybrid Mode';

  @override
  String get destinationPrinter => 'Destination Printer';

  @override
  String get noPrintersFound => 'No printers found in the operating system.';

  @override
  String get selectedPrinter => 'Selected Printer';

  @override
  String get autoPrintOnReceive => 'Print Automatically on Receive';

  @override
  String get autoPrintOnReceiveDescription =>
      'Print to the selected printer as soon as a document arrives.';

  @override
  String receivedQueue(Object count) {
    return 'Received Documents ($count)';
  }

  @override
  String get noReceivedDocuments => 'No documents received yet.';

  @override
  String get receivedEmptyHint =>
      'Files sent by another Impressione device will appear here automatically.';

  @override
  String receivedFileInfo(Object sender, Object size, Object time) {
    return '$size KB • $time • From: $sender';
  }

  @override
  String printedOn(Object printer) {
    return 'Printed on $printer';
  }

  @override
  String get savedToDisk => 'Saved to disk';

  @override
  String get openFile => 'Open File';

  @override
  String get reprint => 'Print Again';

  @override
  String get print => 'Print';

  @override
  String get printDocument => 'Print Document';

  @override
  String fileName(Object fileName) {
    return 'File: $fileName';
  }

  @override
  String get choosePrinter => 'Choose a printer:';

  @override
  String get dispatch => 'Send to Printer';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSubtitle =>
      'Configure network isolation, the server, and printing preferences.';

  @override
  String get networkIsolation => 'Network Isolation';

  @override
  String get isolateOfficialLocalSend => 'Isolate from Official LocalSend';

  @override
  String get isolateDescription =>
      'Uses Impressione\'s own port and multicast channel (53388 / 224.0.0.188). Prevents official LocalSend instances from interfering or causing port conflicts.';

  @override
  String get networkServer => 'Network Server';

  @override
  String get enableReceiveServer => 'Enable Receiving Server';

  @override
  String get enableReceiveServerDescription =>
      'Allows other devices on the network to send files for printing.';

  @override
  String get localIpAddress => 'Local IP Address';

  @override
  String get activePort => 'Active Port';

  @override
  String get printerConfiguration => 'Printer Configuration';

  @override
  String get noPhysicalPrinters =>
      'No physical printers detected by the operating system.';

  @override
  String get defaultPrinterForReceiving => 'Default Printer for Received Jobs:';

  @override
  String get defaultFromOs => '(System default)';

  @override
  String get androidPrinterNote =>
      'Printers are detected and selected in Android\'s native print dialog.';

  @override
  String get manageAndroidPrintServices => 'Manage Print Services';

  @override
  String get manageSystemPrinters => 'Manage System Printers';

  @override
  String get windowsPrinterTitle => 'Make available as a Windows printer';

  @override
  String get windowsPrinterDescription =>
      'Registers an Impressione IPP queue. Windows may ask for administrative confirmation; the app must be open or start with Windows.';

  @override
  String windowsPrinterUpdateError(Object error) {
    return 'Could not update the Windows queue: $error';
  }

  @override
  String get autoPrintSettingsDescription =>
      'Print documents and images to the spooler as soon as an upload finishes.';

  @override
  String get directPrint => 'Direct Printing';

  @override
  String get directPrintDescription =>
      'Send directly to the printer. Turn this off to open print preview and adjust the job.';

  @override
  String get deleteTemporaryFile => 'Delete Temporary File After Printing';

  @override
  String get deleteTemporaryFileDescription =>
      'Remove the file from the temporary folder after it is successfully sent to the print queue.';

  @override
  String get testPrint => 'Print Test Page';

  @override
  String get startupConfiguration => 'System Startup';

  @override
  String get launchAtStartup => 'Start with the system';

  @override
  String get launchAtStartupDescription =>
      'Open Impressione when you sign in to Windows, Linux, or macOS.';

  @override
  String launchAtStartupError(Object error) {
    return 'Could not change the startup setting: $error';
  }

  @override
  String get networkDeviceName => 'Network Device Name (Alias)';

  @override
  String get enterNodeName => 'Enter a device name';

  @override
  String get save => 'Save';

  @override
  String get deviceNameUpdated => 'Device name updated successfully.';

  @override
  String get aboutLicenses => 'About and Licenses';

  @override
  String get privacyPolicyTitle => 'Privacy Policy';

  @override
  String get privacyPolicyAction => 'Privacy Policy';

  @override
  String get privacyPolicyLoadError => 'Could not load the privacy policy.';

  @override
  String get supportProjectTitle => 'Support Impressione';

  @override
  String get supportProjectDescription =>
      'If you would like to support the project, make a one-time purchase of the gold icon. The price is set and displayed by Google Play.';

  @override
  String goldIconPurchaseButton(String price) {
    return 'Support for $price';
  }

  @override
  String get goldIconProductLoading => 'Checking Google Play...';

  @override
  String get goldIconStoreUnavailable =>
      'Google Play is currently unavailable.';

  @override
  String get goldIconProductUnavailable =>
      'The support item is unavailable. Please try again later.';

  @override
  String goldIconPurchaseError(String error) {
    return 'Could not complete the purchase: $error';
  }

  @override
  String get goldIconPurchasePending => 'Waiting for purchase confirmation...';

  @override
  String get goldIconUnlocked => 'Gold icon unlocked';

  @override
  String get goldIconEnable => 'Use gold icon';

  @override
  String get restorePurchases => 'Restore purchases';

  @override
  String get goldIconRestoring => 'Restoring...';

  @override
  String goldIconRestoreError(String error) {
    return 'Could not restore the purchase: $error';
  }

  @override
  String goldIconChangeError(String error) {
    return 'Could not change the app icon: $error';
  }

  @override
  String get versionDisplay => 'Impressione 1.5 (1.5.0+2)';

  @override
  String get aboutDescription =>
      'Distributed under the Apache License, Version 2.0.\nNetwork and discovery layer adapted from LocalSend (Apache 2.0) for local network printing.';

  @override
  String get aboutApp => 'About the App';

  @override
  String get viewLicenses => 'View Licenses and Notices';

  @override
  String openPrintSettingsError(Object error) {
    return 'Could not open print settings: $error';
  }

  @override
  String openPrinterSettingsError(Object error) {
    return 'Could not open printer settings: $error';
  }

  @override
  String get printSettingsUnavailable =>
      'Print settings are not available on this Android device.';

  @override
  String get noPrintersDetected =>
      'No physical printers detected by the operating system.';

  @override
  String get applicationVersion => '1.5 (1.5.0+2)';

  @override
  String get applicationLegalese =>
      'Copyright 2026 Geovane-Random (https://github.com/Geovane-Random)\nLicensed under the Apache License, Version 2.0.\nNetwork and discovery layer attributed to LocalSend (Apache 2.0) and adapted for local network printing.';

  @override
  String get licensePageLegalese =>
      'Copyright 2026 Geovane-Random (https://github.com/Geovane-Random)\nLicensed under the Apache License, Version 2.0.\nSee LICENSE and NOTICE in the repository root for the complete terms and LocalSend (Apache 2.0) attribution.';
}
