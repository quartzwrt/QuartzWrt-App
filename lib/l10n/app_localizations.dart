import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppL10n
/// returned by `AppL10n.of(context)`.
///
/// Applications need to include `AppL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppL10n.localizationsDelegates,
///   supportedLocales: AppL10n.supportedLocales,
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
/// be consistent with the languages listed in the AppL10n.supportedLocales
/// property.
abstract class AppL10n {
  AppL10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppL10n of(BuildContext context) {
    return Localizations.of<AppL10n>(context, AppL10n)!;
  }

  static const LocalizationsDelegate<AppL10n> delegate = _AppL10nDelegate();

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
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'QuartzWrt'**
  String get appTitle;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get navNetwork;

  /// No description provided for @navApps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get navApps;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @unknownValue.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get unknownValue;

  /// No description provided for @unavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get unavailable;

  /// No description provided for @notInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get notInstalled;

  /// No description provided for @running.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get running;

  /// No description provided for @stopped2.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get stopped2;

  /// No description provided for @actionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get actionDone;

  /// No description provided for @cellularAtNoResponse.
  ///
  /// In en, this message translates to:
  /// **'The modem returned no output (busy, or the command has no echo)'**
  String get cellularAtNoResponse;

  /// No description provided for @actionFailed.
  ///
  /// In en, this message translates to:
  /// **'Action failed: {detail}'**
  String actionFailed(String detail);

  /// No description provided for @discoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect a router'**
  String get discoverTitle;

  /// No description provided for @discoverScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning local network (mDNS)…'**
  String get discoverScanning;

  /// No description provided for @discoverNone.
  ///
  /// In en, this message translates to:
  /// **'No other devices found — make sure your phone is on the same network.'**
  String get discoverNone;

  /// No description provided for @discoverFailed.
  ///
  /// In en, this message translates to:
  /// **'Scan failed — make sure the phone is on the router\'s Wi-Fi (not a guest network) and temporarily disable any VPN, then retry.'**
  String get discoverFailed;

  /// No description provided for @addByAddress.
  ///
  /// In en, this message translates to:
  /// **'Add by address…'**
  String get addByAddress;

  /// No description provided for @addByAddressTitle.
  ///
  /// In en, this message translates to:
  /// **'Add router by address'**
  String get addByAddressTitle;

  /// No description provided for @hostLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get hostLabel;

  /// No description provided for @portLabel.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get portLabel;

  /// No description provided for @badgeVerifiable.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint verifiable'**
  String get badgeVerifiable;

  /// No description provided for @badgeUnverified.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint unverified'**
  String get badgeUnverified;

  /// No description provided for @noTabAfterPair.
  ///
  /// In en, this message translates to:
  /// **'Main screen appears after pairing'**
  String get noTabAfterPair;

  /// No description provided for @pairTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to {name}'**
  String pairTitle(String name);

  /// No description provided for @certFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Certificate fingerprint (SHA-256)'**
  String get certFingerprint;

  /// No description provided for @firmwareLabel.
  ///
  /// In en, this message translates to:
  /// **'Firmware'**
  String get firmwareLabel;

  /// No description provided for @routerPassword.
  ///
  /// In en, this message translates to:
  /// **'Router admin password'**
  String get routerPassword;

  /// No description provided for @routerPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Used once to pair; the app then signs in with a revocable token.'**
  String get routerPasswordHint;

  /// No description provided for @pairButton.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get pairButton;

  /// No description provided for @pairing.
  ///
  /// In en, this message translates to:
  /// **'Pairing…'**
  String get pairing;

  /// No description provided for @devicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Select a device'**
  String get devicesTitle;

  /// No description provided for @devicesLan.
  ///
  /// In en, this message translates to:
  /// **'LAN'**
  String get devicesLan;

  /// No description provided for @devicesRemote.
  ///
  /// In en, this message translates to:
  /// **'Remote'**
  String get devicesRemote;

  /// No description provided for @myDevices.
  ///
  /// In en, this message translates to:
  /// **'My devices'**
  String get myDevices;

  /// No description provided for @lanDiscovered.
  ///
  /// In en, this message translates to:
  /// **'Discovered on LAN'**
  String get lanDiscovered;

  /// No description provided for @currentDevice.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get currentDevice;

  /// No description provided for @alreadyPaired.
  ///
  /// In en, this message translates to:
  /// **'Paired'**
  String get alreadyPaired;

  /// No description provided for @onlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get onlineLabel;

  /// No description provided for @offlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineLabel;

  /// No description provided for @pairAction.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get pairAction;

  /// No description provided for @remoteIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage from anywhere'**
  String get remoteIntroTitle;

  /// No description provided for @remoteIntroBody.
  ///
  /// In en, this message translates to:
  /// **'After signing in to Tailscale, the app lists QuartzWrt devices in the same tailnet. No LAN or mobile Tailscale app required.'**
  String get remoteIntroBody;

  /// No description provided for @remoteEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable embedded connection'**
  String get remoteEnable;

  /// No description provided for @remoteLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Tailscale'**
  String get remoteLogin;

  /// No description provided for @remoteOpenBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get remoteOpenBrowser;

  /// No description provided for @remoteCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get remoteCopyLink;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @remoteWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for browser authorization'**
  String get remoteWaiting;

  /// No description provided for @remoteWaitingBody.
  ///
  /// In en, this message translates to:
  /// **'Finish signing in in the browser and return to the app; the device list refreshes automatically.'**
  String get remoteWaitingBody;

  /// No description provided for @remoteConnected.
  ///
  /// In en, this message translates to:
  /// **'Tailscale connected'**
  String get remoteConnected;

  /// No description provided for @remoteSelfNode.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get remoteSelfNode;

  /// No description provided for @remoteTailnet.
  ///
  /// In en, this message translates to:
  /// **'Tailnet'**
  String get remoteTailnet;

  /// No description provided for @remoteClose.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get remoteClose;

  /// No description provided for @remoteDevices.
  ///
  /// In en, this message translates to:
  /// **'Manageable devices'**
  String get remoteDevices;

  /// No description provided for @remoteOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Only devices running QuartzWrt are shown'**
  String get remoteOnlyHint;

  /// No description provided for @remoteOnlyManage.
  ///
  /// In en, this message translates to:
  /// **'Manage remote-only devices from the device selector.'**
  String get remoteOnlyManage;

  /// No description provided for @remoteScanHint.
  ///
  /// In en, this message translates to:
  /// **'Checked {count} tailnet nodes'**
  String remoteScanHint(int count);

  /// No description provided for @remoteEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No manageable QuartzWrt devices found'**
  String get remoteEmptyTitle;

  /// No description provided for @remoteEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Checked {count} tailnet nodes. Make sure the device is online and signed in to the same tailnet.'**
  String remoteEmptyBody(int count);

  /// No description provided for @remoteChecklistTitle.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get remoteChecklistTitle;

  /// No description provided for @remoteCheck1.
  ///
  /// In en, this message translates to:
  /// **'Device is powered on and in the same tailnet'**
  String get remoteCheck1;

  /// No description provided for @remoteCheck2.
  ///
  /// In en, this message translates to:
  /// **'Router has Tailscale enabled'**
  String get remoteCheck2;

  /// No description provided for @remoteCheck3.
  ///
  /// In en, this message translates to:
  /// **'app-api is listening on 443'**
  String get remoteCheck3;

  /// No description provided for @remoteNotEnabled.
  ///
  /// In en, this message translates to:
  /// **'Embedded connection is off'**
  String get remoteNotEnabled;

  /// No description provided for @remoteNotEnabledBody.
  ///
  /// In en, this message translates to:
  /// **'Turn it on to sign in to Tailscale inside the app; no mobile Tailscale app required.'**
  String get remoteNotEnabledBody;

  /// No description provided for @remoteUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Embedded connection isn\'t available in this build'**
  String get remoteUnavailable;

  /// No description provided for @remoteUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Install a build that includes the tailnet engine.'**
  String get remoteUnavailableBody;

  /// No description provided for @remoteError.
  ///
  /// In en, this message translates to:
  /// **'Embedded connection error'**
  String get remoteError;

  /// No description provided for @remoteRescan.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get remoteRescan;

  /// No description provided for @remoteScanning.
  ///
  /// In en, this message translates to:
  /// **'Checking tailnet devices…'**
  String get remoteScanning;

  /// No description provided for @remoteNeedRepair.
  ///
  /// In en, this message translates to:
  /// **'Pairing expired'**
  String get remoteNeedRepair;

  /// No description provided for @remoteRePair.
  ///
  /// In en, this message translates to:
  /// **'Re-pair'**
  String get remoteRePair;

  /// No description provided for @switchDevice.
  ///
  /// In en, this message translates to:
  /// **'Switch device'**
  String get switchDevice;

  /// No description provided for @manageAllDevices.
  ///
  /// In en, this message translates to:
  /// **'Manage all devices…'**
  String get manageAllDevices;

  /// No description provided for @otherDevices.
  ///
  /// In en, this message translates to:
  /// **'Other devices'**
  String get otherDevices;

  /// No description provided for @pairRemoteNote.
  ///
  /// In en, this message translates to:
  /// **'Remote pairing uses the embedded Tailscale connection.'**
  String get pairRemoteNote;

  /// No description provided for @deviceNoPaired.
  ///
  /// In en, this message translates to:
  /// **'No paired devices yet'**
  String get deviceNoPaired;

  /// No description provided for @errInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Wrong password'**
  String get errInvalidCredentials;

  /// No description provided for @errRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts, retry in {sec}s'**
  String errRateLimited(int sec);

  /// No description provided for @errPasswordNotSet.
  ///
  /// In en, this message translates to:
  /// **'Set the router admin password first (LuCI → System → Administration).'**
  String get errPasswordNotSet;

  /// No description provided for @errFingerprintMismatch.
  ///
  /// In en, this message translates to:
  /// **'Router identity changed — pairing blocked.'**
  String get errFingerprintMismatch;

  /// No description provided for @errConnect.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach the router.'**
  String get errConnect;

  /// No description provided for @errBadCert.
  ///
  /// In en, this message translates to:
  /// **'Certificate check failed.'**
  String get errBadCert;

  /// No description provided for @errTimeout.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out.'**
  String get errTimeout;

  /// No description provided for @overviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overviewTitle;

  /// No description provided for @connectedLan.
  ///
  /// In en, this message translates to:
  /// **'Connected · LAN'**
  String get connectedLan;

  /// No description provided for @connectedRemote.
  ///
  /// In en, this message translates to:
  /// **'Connected · Remote'**
  String get connectedRemote;

  /// No description provided for @runFor.
  ///
  /// In en, this message translates to:
  /// **'Up {d}d {h}:{m}'**
  String runFor(int d, int h, String m);

  /// No description provided for @runForShort.
  ///
  /// In en, this message translates to:
  /// **'Up {h}:{m}'**
  String runForShort(int h, String m);

  /// No description provided for @systemCardTitle.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemCardTitle;

  /// No description provided for @cpuLabel.
  ///
  /// In en, this message translates to:
  /// **'CPU'**
  String get cpuLabel;

  /// No description provided for @memLabel.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get memLabel;

  /// No description provided for @storageLabel.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storageLabel;

  /// No description provided for @tempLabel.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get tempLabel;

  /// No description provided for @loadLabel.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get loadLabel;

  /// No description provided for @tempUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable (no sensor)'**
  String get tempUnavailable;

  /// No description provided for @batteryCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get batteryCardTitle;

  /// No description provided for @batteryChargeLabel.
  ///
  /// In en, this message translates to:
  /// **'Charge'**
  String get batteryChargeLabel;

  /// No description provided for @batteryVoltageLabel.
  ///
  /// In en, this message translates to:
  /// **'Voltage'**
  String get batteryVoltageLabel;

  /// No description provided for @batteryEnergyLabel.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get batteryEnergyLabel;

  /// No description provided for @batteryPluggedIn.
  ///
  /// In en, this message translates to:
  /// **'Plugged in'**
  String get batteryPluggedIn;

  /// No description provided for @batteryNotPluggedIn.
  ///
  /// In en, this message translates to:
  /// **'Not plugged in'**
  String get batteryNotPluggedIn;

  /// No description provided for @batteryNotPresent.
  ///
  /// In en, this message translates to:
  /// **'Battery not present'**
  String get batteryNotPresent;

  /// No description provided for @batteryStatusCharging.
  ///
  /// In en, this message translates to:
  /// **'Charging'**
  String get batteryStatusCharging;

  /// No description provided for @batteryStatusDischarging.
  ///
  /// In en, this message translates to:
  /// **'Discharging'**
  String get batteryStatusDischarging;

  /// No description provided for @batteryStatusFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get batteryStatusFull;

  /// No description provided for @batteryStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get batteryStatusUnknown;

  /// No description provided for @firmwareTitle.
  ///
  /// In en, this message translates to:
  /// **'Firmware'**
  String get firmwareTitle;

  /// No description provided for @firmwareDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get firmwareDescription;

  /// No description provided for @firmwareDistribution.
  ///
  /// In en, this message translates to:
  /// **'Distribution'**
  String get firmwareDistribution;

  /// No description provided for @firmwareRelease.
  ///
  /// In en, this message translates to:
  /// **'Release'**
  String get firmwareRelease;

  /// No description provided for @firmwareRevision.
  ///
  /// In en, this message translates to:
  /// **'Revision'**
  String get firmwareRevision;

  /// No description provided for @firmwareTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get firmwareTarget;

  /// No description provided for @firmwareOtaUrl.
  ///
  /// In en, this message translates to:
  /// **'OTA source'**
  String get firmwareOtaUrl;

  /// No description provided for @firmwareNoData.
  ///
  /// In en, this message translates to:
  /// **'Firmware information is unavailable.'**
  String get firmwareNoData;

  /// No description provided for @processesTitle.
  ///
  /// In en, this message translates to:
  /// **'Processes'**
  String get processesTitle;

  /// No description provided for @processesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No processes returned.'**
  String get processesEmpty;

  /// No description provided for @processesCount.
  ///
  /// In en, this message translates to:
  /// **'{n} processes'**
  String processesCount(int n);

  /// No description provided for @wifiScanEntry.
  ///
  /// In en, this message translates to:
  /// **'Channel analysis'**
  String get wifiScanEntry;

  /// No description provided for @wifiScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Channel analysis'**
  String get wifiScanTitle;

  /// No description provided for @wifiScanHint.
  ///
  /// In en, this message translates to:
  /// **'Scanning briefly interrupts Wi-Fi; run only when needed.'**
  String get wifiScanHint;

  /// No description provided for @wifiScanRun.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get wifiScanRun;

  /// No description provided for @wifiScanRunning.
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get wifiScanRunning;

  /// No description provided for @wifiScanEmpty.
  ///
  /// In en, this message translates to:
  /// **'No networks found.'**
  String get wifiScanEmpty;

  /// No description provided for @wifiScanError.
  ///
  /// In en, this message translates to:
  /// **'Scan failed'**
  String get wifiScanError;

  /// No description provided for @wifiOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get wifiOpen;

  /// No description provided for @wifiHidden.
  ///
  /// In en, this message translates to:
  /// **'(hidden)'**
  String get wifiHidden;

  /// No description provided for @wifiBand24.
  ///
  /// In en, this message translates to:
  /// **'2.4 GHz'**
  String get wifiBand24;

  /// No description provided for @wifiBand5.
  ///
  /// In en, this message translates to:
  /// **'5 GHz'**
  String get wifiBand5;

  /// No description provided for @wifiBand6.
  ///
  /// In en, this message translates to:
  /// **'6 GHz'**
  String get wifiBand6;

  /// No description provided for @networkDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Network diagnostics'**
  String get networkDiagnostics;

  /// No description provided for @routerGroupTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get routerGroupTools;

  /// No description provided for @diagnosticsPing.
  ///
  /// In en, this message translates to:
  /// **'Ping'**
  String get diagnosticsPing;

  /// No description provided for @diagnosticsTraceroute.
  ///
  /// In en, this message translates to:
  /// **'Traceroute'**
  String get diagnosticsTraceroute;

  /// No description provided for @diagnosticsNslookup.
  ///
  /// In en, this message translates to:
  /// **'Nslookup'**
  String get diagnosticsNslookup;

  /// No description provided for @diagnosticsHost.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get diagnosticsHost;

  /// No description provided for @diagnosticsHostHint.
  ///
  /// In en, this message translates to:
  /// **'IP address or hostname'**
  String get diagnosticsHostHint;

  /// No description provided for @diagnosticsRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get diagnosticsRun;

  /// No description provided for @diagnosticsRunning.
  ///
  /// In en, this message translates to:
  /// **'Running…'**
  String get diagnosticsRunning;

  /// No description provided for @diagnosticsOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get diagnosticsOutput;

  /// No description provided for @diagnosticsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Run a diagnostic to see output.'**
  String get diagnosticsEmpty;

  /// No description provided for @diagnosticsTruncated.
  ///
  /// In en, this message translates to:
  /// **'Output truncated.'**
  String get diagnosticsTruncated;

  /// No description provided for @diagnosticsExit.
  ///
  /// In en, this message translates to:
  /// **'Exit {code} · {ms} ms'**
  String diagnosticsExit(int code, int ms);

  /// No description provided for @networkCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Network · WAN'**
  String get networkCardTitle;

  /// No description provided for @networkTopologyTitle.
  ///
  /// In en, this message translates to:
  /// **'Network topology'**
  String get networkTopologyTitle;

  /// No description provided for @networkPrimaryUplink.
  ///
  /// In en, this message translates to:
  /// **'Primary uplink'**
  String get networkPrimaryUplink;

  /// No description provided for @networkTopoInternet.
  ///
  /// In en, this message translates to:
  /// **'Internet'**
  String get networkTopoInternet;

  /// No description provided for @networkTopoRouter.
  ///
  /// In en, this message translates to:
  /// **'Router'**
  String get networkTopoRouter;

  /// No description provided for @networkTopoLan.
  ///
  /// In en, this message translates to:
  /// **'LAN'**
  String get networkTopoLan;

  /// No description provided for @networkTopoOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get networkTopoOnline;

  /// No description provided for @networkTopoNoUplink.
  ///
  /// In en, this message translates to:
  /// **'No uplink'**
  String get networkTopoNoUplink;

  /// No description provided for @networkPeak.
  ///
  /// In en, this message translates to:
  /// **'2 min peak ↓ {down} · ↑ {up}'**
  String networkPeak(String down, String up);

  /// No description provided for @clientsCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Clients'**
  String get clientsCardTitle;

  /// No description provided for @appsCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get appsCardTitle;

  /// No description provided for @dockerCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Docker'**
  String get dockerCardTitle;

  /// No description provided for @dockerRunning.
  ///
  /// In en, this message translates to:
  /// **'Running containers'**
  String get dockerRunning;

  /// No description provided for @dockerImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get dockerImages;

  /// No description provided for @dockerUnhealthy.
  ///
  /// In en, this message translates to:
  /// **'Unhealthy'**
  String get dockerUnhealthy;

  /// No description provided for @bannerCollectorDown.
  ///
  /// In en, this message translates to:
  /// **'Collector not running'**
  String get bannerCollectorDown;

  /// No description provided for @bannerCollectorDownBody.
  ///
  /// In en, this message translates to:
  /// **'Router data service unavailable (quartz-daemon not running or starting). It refreshes automatically.'**
  String get bannerCollectorDownBody;

  /// No description provided for @bannerConnectionLost.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get bannerConnectionLost;

  /// No description provided for @bannerConnectionLostBody.
  ///
  /// In en, this message translates to:
  /// **'Showing the last known data. Retrying automatically.'**
  String get bannerConnectionLostBody;

  /// No description provided for @attentionWanOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'WAN is offline'**
  String get attentionWanOfflineTitle;

  /// No description provided for @attentionWanOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'The router reports no active uplink. Check the modem, SIM, or WAN cable.'**
  String get attentionWanOfflineBody;

  /// No description provided for @attentionServiceStoppedTitle.
  ///
  /// In en, this message translates to:
  /// **'Service stopped'**
  String get attentionServiceStoppedTitle;

  /// No description provided for @attentionServiceStoppedBody.
  ///
  /// In en, this message translates to:
  /// **'{names} is not running.'**
  String attentionServiceStoppedBody(String names);

  /// No description provided for @bannerNeedRepair.
  ///
  /// In en, this message translates to:
  /// **'Pairing revoked or expired'**
  String get bannerNeedRepair;

  /// No description provided for @bannerNeedRepairBody.
  ///
  /// In en, this message translates to:
  /// **'Re-pair this router to continue.'**
  String get bannerNeedRepairBody;

  /// No description provided for @otherClientsCount.
  ///
  /// In en, this message translates to:
  /// **'+{n} more'**
  String otherClientsCount(int n);

  /// No description provided for @networkTitle.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get networkTitle;

  /// No description provided for @wanNetworkCardTitle.
  ///
  /// In en, this message translates to:
  /// **'WAN · Network'**
  String get wanNetworkCardTitle;

  /// No description provided for @wanDown.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get wanDown;

  /// No description provided for @wirelessCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Wireless'**
  String get wirelessCardTitle;

  /// No description provided for @noiseLabel.
  ///
  /// In en, this message translates to:
  /// **'Noise'**
  String get noiseLabel;

  /// No description provided for @clientsOnlineHeader.
  ///
  /// In en, this message translates to:
  /// **'{n} online'**
  String clientsOnlineHeader(int n);

  /// No description provided for @clientsOnlineActive.
  ///
  /// In en, this message translates to:
  /// **'{online} online · {active} active'**
  String clientsOnlineActive(int online, int active);

  /// No description provided for @allClientsEntry.
  ///
  /// In en, this message translates to:
  /// **'All clients ({n})'**
  String allClientsEntry(int n);

  /// No description provided for @clientsPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Clients'**
  String get clientsPageTitle;

  /// No description provided for @clientsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No clients online.'**
  String get clientsEmpty;

  /// No description provided for @networkServicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Network services'**
  String get networkServicesTitle;

  /// No description provided for @dnsServiceLabel.
  ///
  /// In en, this message translates to:
  /// **'DNS (dnsmasq)'**
  String get dnsServiceLabel;

  /// No description provided for @wanReconnectPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get wanReconnectPlanned;

  /// No description provided for @lastSeenNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get lastSeenNow;

  /// No description provided for @lastSeenMin.
  ///
  /// In en, this message translates to:
  /// **'{n} min ago'**
  String lastSeenMin(int n);

  /// No description provided for @lastSeenHour.
  ///
  /// In en, this message translates to:
  /// **'{n} h ago'**
  String lastSeenHour(int n);

  /// No description provided for @lastSeenDay.
  ///
  /// In en, this message translates to:
  /// **'{n} d ago'**
  String lastSeenDay(int n);

  /// No description provided for @appsTitle.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get appsTitle;

  /// No description provided for @segApps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get segApps;

  /// No description provided for @segPackages.
  ///
  /// In en, this message translates to:
  /// **'Packages'**
  String get segPackages;

  /// No description provided for @appsControllableIntro.
  ///
  /// In en, this message translates to:
  /// **'Installed apps with in-app control; tap for details.'**
  String get appsControllableIntro;

  /// No description provided for @appsCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 app} other{{n} apps}}'**
  String appsCount(int n);

  /// No description provided for @appsNone.
  ///
  /// In en, this message translates to:
  /// **'No controllable apps installed.'**
  String get appsNone;

  /// No description provided for @appsNotInstalledTitle.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get appsNotInstalledTitle;

  /// No description provided for @appsNotInstalledBody.
  ///
  /// In en, this message translates to:
  /// **'Docker, Tailscale and others appear here automatically once installed.'**
  String get appsNotInstalledBody;

  /// No description provided for @appDetailStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get appDetailStatusTitle;

  /// No description provided for @appDetailStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get appDetailStatusRunning;

  /// No description provided for @appDetailStateLabel.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get appDetailStateLabel;

  /// No description provided for @probeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get probeUnknown;

  /// No description provided for @coreLabel.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get coreLabel;

  /// No description provided for @statusSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Status source'**
  String get statusSourceLabel;

  /// No description provided for @statusSourceProbe.
  ///
  /// In en, this message translates to:
  /// **'Router probe (no rebuild)'**
  String get statusSourceProbe;

  /// No description provided for @actionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actionsTitle;

  /// No description provided for @actionsNote.
  ///
  /// In en, this message translates to:
  /// **'Actions follow router capability registry (WP-5 allowlist / WP-8 bridge).'**
  String get actionsNote;

  /// No description provided for @actionRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart service'**
  String get actionRestart;

  /// No description provided for @actionStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get actionStop;

  /// No description provided for @actionStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get actionStart;

  /// No description provided for @packageCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Package'**
  String get packageCardTitle;

  /// No description provided for @packageVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get packageVersion;

  /// No description provided for @packageSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get packageSource;

  /// No description provided for @packageSize.
  ///
  /// In en, this message translates to:
  /// **'Installed size'**
  String get packageSize;

  /// No description provided for @packageRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove…'**
  String get packageRemove;

  /// No description provided for @packagesApiMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'Package management not available'**
  String get packagesApiMissingTitle;

  /// No description provided for @packagesApiMissingBody.
  ///
  /// In en, this message translates to:
  /// **'The router API has no package support yet (requires quartz-app-api update). Installed/upgrade list will appear here automatically.'**
  String get packagesApiMissingBody;

  /// No description provided for @upgradableHeader.
  ///
  /// In en, this message translates to:
  /// **'Upgradable · {n}'**
  String upgradableHeader(int n);

  /// No description provided for @upgradeAllBtn.
  ///
  /// In en, this message translates to:
  /// **'Upgrade all ({n})'**
  String upgradeAllBtn(int n);

  /// No description provided for @installedHeader.
  ///
  /// In en, this message translates to:
  /// **'Installed · {n}'**
  String installedHeader(int n);

  /// No description provided for @allPackagesEntry.
  ///
  /// In en, this message translates to:
  /// **'All packages ({n}) · search'**
  String allPackagesEntry(int n);

  /// No description provided for @installNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Install a new package'**
  String get installNewTitle;

  /// No description provided for @installNewBody.
  ///
  /// In en, this message translates to:
  /// **'Browsing and installing new packages is planned (v1 focuses on installed/upgrade/records).'**
  String get installNewBody;

  /// No description provided for @opLogEntry.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get opLogEntry;

  /// No description provided for @opLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Operation records'**
  String get opLogTitle;

  /// No description provided for @opLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No recent operations.'**
  String get opLogEmpty;

  /// No description provided for @opLogRetain.
  ///
  /// In en, this message translates to:
  /// **'Only the latest 30 operations are kept (upgrade / remove / update lists).'**
  String get opLogRetain;

  /// No description provided for @opReindex.
  ///
  /// In en, this message translates to:
  /// **'Software index refreshed'**
  String get opReindex;

  /// No description provided for @opUpgradeAll.
  ///
  /// In en, this message translates to:
  /// **'Upgraded packages ({n})'**
  String opUpgradeAll(int n);

  /// No description provided for @opUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade {name}'**
  String opUpgrade(String name);

  /// No description provided for @opRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String opRemove(String name);

  /// No description provided for @opResultOk.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get opResultOk;

  /// No description provided for @opResultFail.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get opResultFail;

  /// No description provided for @opResultPartial.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get opResultPartial;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @sysSettingsGroup.
  ///
  /// In en, this message translates to:
  /// **'System settings · Router'**
  String get sysSettingsGroup;

  /// No description provided for @routerSystemGroup.
  ///
  /// In en, this message translates to:
  /// **'Router system'**
  String get routerSystemGroup;

  /// No description provided for @appSettingsGroup.
  ///
  /// In en, this message translates to:
  /// **'App settings · This phone'**
  String get appSettingsGroup;

  /// No description provided for @pairedLan.
  ///
  /// In en, this message translates to:
  /// **'Paired · LAN'**
  String get pairedLan;

  /// No description provided for @pairedRemote.
  ///
  /// In en, this message translates to:
  /// **'Paired · Remote'**
  String get pairedRemote;

  /// No description provided for @fingerprintLabel.
  ///
  /// In en, this message translates to:
  /// **'Certificate fingerprint'**
  String get fingerprintLabel;

  /// No description provided for @pairedDevicesEntry.
  ///
  /// In en, this message translates to:
  /// **'Paired devices'**
  String get pairedDevicesEntry;

  /// No description provided for @addRouterEntry.
  ///
  /// In en, this message translates to:
  /// **'Add a router'**
  String get addRouterEntry;

  /// No description provided for @deviceControlTitle.
  ///
  /// In en, this message translates to:
  /// **'Device control'**
  String get deviceControlTitle;

  /// No description provided for @deviceGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get deviceGroupTitle;

  /// No description provided for @deviceStatusEntry.
  ///
  /// In en, this message translates to:
  /// **'Device status'**
  String get deviceStatusEntry;

  /// No description provided for @deviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get deviceTitle;

  /// No description provided for @deviceNone.
  ///
  /// In en, this message translates to:
  /// **'No supported device controls found on this router.'**
  String get deviceNone;

  /// No description provided for @deviceOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get deviceOff;

  /// No description provided for @deviceEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get deviceEnabled;

  /// No description provided for @deviceEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get deviceEdit;

  /// No description provided for @deviceInvalidRange.
  ///
  /// In en, this message translates to:
  /// **'Full-speed temperature must exceed start; start speed cannot exceed max.'**
  String get deviceInvalidRange;

  /// No description provided for @deviceStartTemp.
  ///
  /// In en, this message translates to:
  /// **'Start temperature'**
  String get deviceStartTemp;

  /// No description provided for @deviceFullSpeedTemp.
  ///
  /// In en, this message translates to:
  /// **'Full-speed temperature'**
  String get deviceFullSpeedTemp;

  /// No description provided for @deviceStartSpeed.
  ///
  /// In en, this message translates to:
  /// **'Start speed'**
  String get deviceStartSpeed;

  /// No description provided for @deviceMaxSpeed.
  ///
  /// In en, this message translates to:
  /// **'Max speed'**
  String get deviceMaxSpeed;

  /// No description provided for @deviceBrightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get deviceBrightness;

  /// No description provided for @deviceTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get deviceTheme;

  /// No description provided for @deviceRotate.
  ///
  /// In en, this message translates to:
  /// **'Rotation'**
  String get deviceRotate;

  /// No description provided for @deviceInterval.
  ///
  /// In en, this message translates to:
  /// **'Refresh interval'**
  String get deviceInterval;

  /// No description provided for @devicePages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get devicePages;

  /// No description provided for @deviceNight.
  ///
  /// In en, this message translates to:
  /// **'Night mode'**
  String get deviceNight;

  /// No description provided for @devicePwm.
  ///
  /// In en, this message translates to:
  /// **'PWM'**
  String get devicePwm;

  /// No description provided for @deviceCurve.
  ///
  /// In en, this message translates to:
  /// **'Temperature curve'**
  String get deviceCurve;

  /// No description provided for @deviceSpeed.
  ///
  /// In en, this message translates to:
  /// **'Fan speed range'**
  String get deviceSpeed;

  /// No description provided for @deviceHysteresis.
  ///
  /// In en, this message translates to:
  /// **'Hysteresis'**
  String get deviceHysteresis;

  /// No description provided for @deviceGovernor.
  ///
  /// In en, this message translates to:
  /// **'Governor'**
  String get deviceGovernor;

  /// No description provided for @deviceCurrentFreq.
  ///
  /// In en, this message translates to:
  /// **'Current frequency'**
  String get deviceCurrentFreq;

  /// No description provided for @deviceMinFreq.
  ///
  /// In en, this message translates to:
  /// **'Minimum frequency'**
  String get deviceMinFreq;

  /// No description provided for @deviceMaxFreq.
  ///
  /// In en, this message translates to:
  /// **'Maximum frequency'**
  String get deviceMaxFreq;

  /// No description provided for @deviceAvailableGovernors.
  ///
  /// In en, this message translates to:
  /// **'Available governors'**
  String get deviceAvailableGovernors;

  /// No description provided for @screenDisplay.
  ///
  /// In en, this message translates to:
  /// **'Screen display'**
  String get screenDisplay;

  /// No description provided for @fanControl.
  ///
  /// In en, this message translates to:
  /// **'Fan control'**
  String get fanControl;

  /// No description provided for @cpuFrequency.
  ///
  /// In en, this message translates to:
  /// **'CPU frequency'**
  String get cpuFrequency;

  /// No description provided for @deviceSeconds.
  ///
  /// In en, this message translates to:
  /// **'{n}s'**
  String deviceSeconds(int n);

  /// No description provided for @maintenanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get maintenanceTitle;

  /// No description provided for @rebootRouter.
  ///
  /// In en, this message translates to:
  /// **'Reboot router'**
  String get rebootRouter;

  /// No description provided for @restartService.
  ///
  /// In en, this message translates to:
  /// **'Restart service…'**
  String get restartService;

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @followSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get followSystem;

  /// No description provided for @modeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get modeDark;

  /// No description provided for @modeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get modeLight;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @appVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get appVersionLabel;

  /// No description provided for @apiLabel.
  ///
  /// In en, this message translates to:
  /// **'API'**
  String get apiLabel;

  /// No description provided for @devicesPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Paired devices'**
  String get devicesPageTitle;

  /// No description provided for @devicesCurrentBadge.
  ///
  /// In en, this message translates to:
  /// **'this phone'**
  String get devicesCurrentBadge;

  /// No description provided for @devicesRevokedBadge.
  ///
  /// In en, this message translates to:
  /// **'revoked'**
  String get devicesRevokedBadge;

  /// No description provided for @revokeBtn.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get revokeBtn;

  /// No description provided for @revokeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Revoke this device?'**
  String get revokeConfirmTitle;

  /// No description provided for @revokeConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The device must pair again to regain access.'**
  String get revokeConfirmBody;

  /// No description provided for @rebootConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reboot router?'**
  String get rebootConfirmTitle;

  /// No description provided for @rebootConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will reboot now. Network drops for about 1–2 minutes; the app reconnects automatically.'**
  String rebootConfirmBody(String name);

  /// No description provided for @removeRouterTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this router from the app?'**
  String get removeRouterTitle;

  /// No description provided for @removeRouterBody.
  ///
  /// In en, this message translates to:
  /// **'Also revoke this phone on the router (recommended).'**
  String get removeRouterBody;

  /// No description provided for @removeRouterBtn.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeRouterBtn;

  /// No description provided for @kernelLabel.
  ///
  /// In en, this message translates to:
  /// **'kernel'**
  String get kernelLabel;

  /// No description provided for @rePair.
  ///
  /// In en, this message translates to:
  /// **'Re-pair'**
  String get rePair;

  /// No description provided for @collectorErrors.
  ///
  /// In en, this message translates to:
  /// **'Collector messages'**
  String get collectorErrors;

  /// No description provided for @remoteEntry.
  ///
  /// In en, this message translates to:
  /// **'Remote management'**
  String get remoteEntry;

  /// No description provided for @remotePageTitle.
  ///
  /// In en, this message translates to:
  /// **'Remote management'**
  String get remotePageTitle;

  /// No description provided for @remoteRouterTailscale.
  ///
  /// In en, this message translates to:
  /// **'Router Tailscale'**
  String get remoteRouterTailscale;

  /// No description provided for @remoteRouterNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Tailscale is not installed on the router'**
  String get remoteRouterNotInstalled;

  /// No description provided for @remoteRouterDisabled.
  ///
  /// In en, this message translates to:
  /// **'Tailscale is disabled'**
  String get remoteRouterDisabled;

  /// No description provided for @remoteRouterEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable Tailscale'**
  String get remoteRouterEnable;

  /// No description provided for @remoteRouterLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Tailscale'**
  String get remoteRouterLogin;

  /// No description provided for @remoteRouterLogout.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get remoteRouterLogout;

  /// No description provided for @remoteRouterDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable Tailscale'**
  String get remoteRouterDisable;

  /// No description provided for @remoteRouterDisableConfirm.
  ///
  /// In en, this message translates to:
  /// **'Tailscaled stops and remote access drops; identity and state are preserved and can be re-enabled.'**
  String get remoteRouterDisableConfirm;

  /// No description provided for @remoteRouterDisabledOk.
  ///
  /// In en, this message translates to:
  /// **'Tailscale disabled'**
  String get remoteRouterDisabledOk;

  /// No description provided for @remoteRouterApply.
  ///
  /// In en, this message translates to:
  /// **'Apply configuration'**
  String get remoteRouterApply;

  /// No description provided for @remoteRouterRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh status'**
  String get remoteRouterRefresh;

  /// No description provided for @remoteRouterSelfCheck.
  ///
  /// In en, this message translates to:
  /// **'Self-check'**
  String get remoteRouterSelfCheck;

  /// No description provided for @remoteRouterSelfCheckRefresh.
  ///
  /// In en, this message translates to:
  /// **'Re-run check'**
  String get remoteRouterSelfCheckRefresh;

  /// No description provided for @remoteRouterChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking router Tailscale…'**
  String get remoteRouterChecking;

  /// No description provided for @remoteRouterUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This firmware doesn\'t expose the Tailscale control API (requires luci-app-tailscale-quartz v2.0.0+).'**
  String get remoteRouterUnsupported;

  /// No description provided for @remoteRouterLoginHint.
  ///
  /// In en, this message translates to:
  /// **'Finish authorization in the browser and return to the app; status refreshes and applies automatically.'**
  String get remoteRouterLoginHint;

  /// No description provided for @remoteRouterLoginPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for browser authorization…'**
  String get remoteRouterLoginPending;

  /// No description provided for @remoteRouterLoginFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed'**
  String get remoteRouterLoginFailed;

  /// No description provided for @remoteRouterLogoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Signing out of Tailscale disables remote access. Continue?'**
  String get remoteRouterLogoutConfirm;

  /// No description provided for @remoteRouterEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get remoteRouterEnabled;

  /// No description provided for @remoteRouterRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get remoteRouterRunning;

  /// No description provided for @remoteRouterPeers.
  ///
  /// In en, this message translates to:
  /// **'Peers online'**
  String get remoteRouterPeers;

  /// No description provided for @remoteRouterVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get remoteRouterVersion;

  /// No description provided for @remoteRouterIp.
  ///
  /// In en, this message translates to:
  /// **'Tailnet address'**
  String get remoteRouterIp;

  /// No description provided for @remoteRouterDns.
  ///
  /// In en, this message translates to:
  /// **'MagicDNS'**
  String get remoteRouterDns;

  /// No description provided for @remoteRouterApplyOk.
  ///
  /// In en, this message translates to:
  /// **'Configuration applied'**
  String get remoteRouterApplyOk;

  /// No description provided for @remoteRouterLogoutOk.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get remoteRouterLogoutOk;

  /// No description provided for @remoteDevicesMoved.
  ///
  /// In en, this message translates to:
  /// **'Remote device list and embedded connection moved to the device selector.'**
  String get remoteDevicesMoved;

  /// No description provided for @openDeviceSelector.
  ///
  /// In en, this message translates to:
  /// **'Open device selector'**
  String get openDeviceSelector;

  /// No description provided for @remoteAdvancedTitle.
  ///
  /// In en, this message translates to:
  /// **'Advanced · Remote address'**
  String get remoteAdvancedTitle;

  /// No description provided for @remoteRouterStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Router · Tailscale'**
  String get remoteRouterStatusTitle;

  /// No description provided for @remoteTsIpLabel.
  ///
  /// In en, this message translates to:
  /// **'Tailscale address'**
  String get remoteTsIpLabel;

  /// No description provided for @remoteUseThisAddr.
  ///
  /// In en, this message translates to:
  /// **'Add remote access with this address'**
  String get remoteUseThisAddr;

  /// No description provided for @remoteNotDetected.
  ///
  /// In en, this message translates to:
  /// **'Tailscale not detected — install and enable it from the router\'s Apps page.'**
  String get remoteNotDetected;

  /// No description provided for @remoteStepsTitle.
  ///
  /// In en, this message translates to:
  /// **'Setup steps'**
  String get remoteStepsTitle;

  /// No description provided for @remoteStep1.
  ///
  /// In en, this message translates to:
  /// **'Install and enable Tailscale on the router (Apps → Tailscale).'**
  String get remoteStep1;

  /// No description provided for @remoteStep2.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your tailnet on the router\'s Tailscale page.'**
  String get remoteStep2;

  /// No description provided for @remoteStep3.
  ///
  /// In en, this message translates to:
  /// **'Install the Tailscale client on your phone and sign in to the same tailnet.'**
  String get remoteStep3;

  /// No description provided for @remoteStep4.
  ///
  /// In en, this message translates to:
  /// **'Add the tailnet address here (100.x.y.z or a MagicDNS name); the certificate pin is reused from the LAN pairing.'**
  String get remoteStep4;

  /// No description provided for @remoteAddrTitle.
  ///
  /// In en, this message translates to:
  /// **'Remote address'**
  String get remoteAddrTitle;

  /// No description provided for @remoteAddrNone.
  ///
  /// In en, this message translates to:
  /// **'Not set — direct LAN connection at home; add a tailnet address here to manage the router from anywhere.'**
  String get remoteAddrNone;

  /// No description provided for @remoteAddBtn.
  ///
  /// In en, this message translates to:
  /// **'Add remote address…'**
  String get remoteAddBtn;

  /// No description provided for @remoteEditBtn.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get remoteEditBtn;

  /// No description provided for @remoteTestBtn.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get remoteTestBtn;

  /// No description provided for @remoteInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get remoteInUse;

  /// No description provided for @remoteHostLabel.
  ///
  /// In en, this message translates to:
  /// **'Address (100.x.y.z or hostname)'**
  String get remoteHostLabel;

  /// No description provided for @remoteTestSave.
  ///
  /// In en, this message translates to:
  /// **'Test & save'**
  String get remoteTestSave;

  /// No description provided for @remoteTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get remoteTesting;

  /// No description provided for @remoteTestOk.
  ///
  /// In en, this message translates to:
  /// **'Remote connection works — saved.'**
  String get remoteTestOk;

  /// No description provided for @remoteTestFail.
  ///
  /// In en, this message translates to:
  /// **'Connection failed: {detail}'**
  String remoteTestFail(String detail);

  /// No description provided for @remoteHostRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter an address.'**
  String get remoteHostRequired;

  /// No description provided for @remoteRemoveBtn.
  ///
  /// In en, this message translates to:
  /// **'Remove remote address'**
  String get remoteRemoveBtn;

  /// No description provided for @remoteRemoveShort.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remoteRemoveShort;

  /// No description provided for @remoteRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove remote address?'**
  String get remoteRemoveTitle;

  /// No description provided for @remoteRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'The app will connect over LAN only; pairing and tokens are unaffected.'**
  String get remoteRemoveBody;

  /// No description provided for @remoteRemoved.
  ///
  /// In en, this message translates to:
  /// **'Remote address removed.'**
  String get remoteRemoved;

  /// No description provided for @remoteAutoTitle.
  ///
  /// In en, this message translates to:
  /// **'Automatic switching'**
  String get remoteAutoTitle;

  /// No description provided for @remoteAutoBody.
  ///
  /// In en, this message translates to:
  /// **'LAN is preferred on the same network; on failure the app falls back to the remote address and switches back once LAN is reachable again.'**
  String get remoteAutoBody;

  /// No description provided for @remoteSecurityTitle.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get remoteSecurityTitle;

  /// No description provided for @remoteSecurityBody.
  ///
  /// In en, this message translates to:
  /// **'Remote connections use the same certificate pinning as LAN (MITM-resistant). Rebooting or disconnecting the router remotely may briefly drop the connection; the router recovers on its own. Removing the remote address never affects the LAN pairing.'**
  String get remoteSecurityBody;

  /// No description provided for @embedTitle.
  ///
  /// In en, this message translates to:
  /// **'Embedded direct (experimental)'**
  String get embedTitle;

  /// No description provided for @embedBody.
  ///
  /// In en, this message translates to:
  /// **'Runs a tailnet node inside the app: reach the router over your tailnet without installing the Tailscale client on this phone. Enabling creates a device in your tailnet (login required); disabling falls back to the regular direct connection.'**
  String get embedBody;

  /// No description provided for @embedUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This build does not include the embedded engine (release builds do).'**
  String get embedUnavailable;

  /// No description provided for @embedEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable embedded direct'**
  String get embedEnable;

  /// No description provided for @embedStateLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get embedStateLabel;

  /// No description provided for @embedPhaseStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get embedPhaseStarting;

  /// No description provided for @embedPhaseNeedsLogin.
  ///
  /// In en, this message translates to:
  /// **'Waiting for login'**
  String get embedPhaseNeedsLogin;

  /// No description provided for @embedPhaseRunning.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get embedPhaseRunning;

  /// No description provided for @embedPhaseStopped.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get embedPhaseStopped;

  /// No description provided for @embedPhaseError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get embedPhaseError;

  /// No description provided for @embedSelfIpLabel.
  ///
  /// In en, this message translates to:
  /// **'This device tailnet address'**
  String get embedSelfIpLabel;

  /// No description provided for @embedLoginBtn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Tailscale'**
  String get embedLoginBtn;

  /// No description provided for @embedLoginHint.
  ///
  /// In en, this message translates to:
  /// **'After signing in, this device joins your tailnet and remote addresses prefer the embedded node automatically.'**
  String get embedLoginHint;

  /// No description provided for @embedCopyBtn.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get embedCopyBtn;

  /// No description provided for @embedCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get embedCopied;

  /// No description provided for @embedErrorDetail.
  ///
  /// In en, this message translates to:
  /// **'Error detail'**
  String get embedErrorDetail;

  /// No description provided for @pkgViewUpgradable.
  ///
  /// In en, this message translates to:
  /// **'Upgradable'**
  String get pkgViewUpgradable;

  /// No description provided for @pkgViewUpgradableN.
  ///
  /// In en, this message translates to:
  /// **'Upgradable ({n})'**
  String pkgViewUpgradableN(int n);

  /// No description provided for @pkgViewInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get pkgViewInstalled;

  /// No description provided for @pkgViewAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get pkgViewAll;

  /// No description provided for @pkgSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search packages (by name)'**
  String get pkgSearchHint;

  /// No description provided for @pkgSearchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type a name to search packages. Installed / Upgradable live in the other two tabs.'**
  String get pkgSearchPrompt;

  /// No description provided for @pkgSearchNone.
  ///
  /// In en, this message translates to:
  /// **'No matching packages.'**
  String get pkgSearchNone;

  /// No description provided for @pkgEmptyUpgradable.
  ///
  /// In en, this message translates to:
  /// **'All packages are up to date.'**
  String get pkgEmptyUpgradable;

  /// No description provided for @pkgEmptyInstalled.
  ///
  /// In en, this message translates to:
  /// **'No installed packages found.'**
  String get pkgEmptyInstalled;

  /// No description provided for @pkgRefreshDone.
  ///
  /// In en, this message translates to:
  /// **'Package lists updated ({s}s)'**
  String pkgRefreshDone(int s);

  /// No description provided for @pkgUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get pkgUpgrade;

  /// No description provided for @pkgUpgradeTo.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to {version}'**
  String pkgUpgradeTo(String version);

  /// No description provided for @pkgUpgraded.
  ///
  /// In en, this message translates to:
  /// **'Upgraded {name}'**
  String pkgUpgraded(String name);

  /// No description provided for @pkgRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get pkgRemove;

  /// No description provided for @pkgRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed {name}'**
  String pkgRemoved(String name);

  /// No description provided for @pkgRemoveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String pkgRemoveConfirmTitle(String name);

  /// No description provided for @pkgRemoveConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Removes the package from the router. Dependent components may break and related services stop. This cannot be undone.'**
  String get pkgRemoveConfirmBody;

  /// No description provided for @pkgUpgradeAllConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Upgrade all?'**
  String get pkgUpgradeAllConfirmTitle;

  /// No description provided for @pkgUpgradeAllConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Upgrades all upgradable packages ({n}). Related services may restart and network is used; do not power off.'**
  String pkgUpgradeAllConfirmBody(int n);

  /// No description provided for @pkgBadgeInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get pkgBadgeInstalled;

  /// No description provided for @pkgBadgeUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get pkgBadgeUpgrade;

  /// No description provided for @pkgLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more ({shown}/{total})'**
  String pkgLoadMore(int shown, int total);

  /// No description provided for @pkgShownOf.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown}/{total}'**
  String pkgShownOf(int shown, int total);

  /// No description provided for @pkgCardName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get pkgCardName;

  /// No description provided for @pkgCardUpgradeTo.
  ///
  /// In en, this message translates to:
  /// **'Upgrade available: {version}'**
  String pkgCardUpgradeTo(String version);

  /// No description provided for @pkgCardNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'This app is not installed as a package (or the name differs). Search in the Packages tab to confirm.'**
  String get pkgCardNotInstalled;

  /// No description provided for @opLogMeta.
  ///
  /// In en, this message translates to:
  /// **'{status} · {dur}'**
  String opLogMeta(String status, String dur);

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @bandixRowOnline.
  ///
  /// In en, this message translates to:
  /// **'Online {online}/{devices}'**
  String bandixRowOnline(int online, int devices);

  /// No description provided for @bandixTitle.
  ///
  /// In en, this message translates to:
  /// **'Bandix traffic & limits'**
  String get bandixTitle;

  /// No description provided for @bandixTrafficTitle.
  ///
  /// In en, this message translates to:
  /// **'Traffic detail'**
  String get bandixTrafficTitle;

  /// No description provided for @bandixUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Traffic data unavailable (collector did not return it or upstream is down).'**
  String get bandixUnavailable;

  /// No description provided for @bandixNotEnabled.
  ///
  /// In en, this message translates to:
  /// **'Bandix traffic monitoring is not enabled or not installed — enable it on the web settings page.'**
  String get bandixNotEnabled;

  /// No description provided for @bandixOnlineDevices.
  ///
  /// In en, this message translates to:
  /// **'Online devices'**
  String get bandixOnlineDevices;

  /// No description provided for @bandixWanRate.
  ///
  /// In en, this message translates to:
  /// **'WAN rate'**
  String get bandixWanRate;

  /// No description provided for @bandixDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get bandixDownload;

  /// No description provided for @bandixUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get bandixUpload;

  /// No description provided for @bandixDnsQueriesLabel.
  ///
  /// In en, this message translates to:
  /// **'DNS queries'**
  String get bandixDnsQueriesLabel;

  /// No description provided for @connectionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get connectionsLabel;

  /// No description provided for @notEnabled.
  ///
  /// In en, this message translates to:
  /// **'Not enabled'**
  String get notEnabled;

  /// No description provided for @ipClickToReveal.
  ///
  /// In en, this message translates to:
  /// **'Click to reveal'**
  String get ipClickToReveal;

  /// No description provided for @ipClickToHide.
  ///
  /// In en, this message translates to:
  /// **'Click to hide'**
  String get ipClickToHide;

  /// No description provided for @bandixLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Default rate limit'**
  String get bandixLimitTitle;

  /// No description provided for @bandixLimitBody.
  ///
  /// In en, this message translates to:
  /// **'Applies to devices without an individual limit; 0 = unlimited. Unit: KB/s.'**
  String get bandixLimitBody;

  /// No description provided for @bandixLimitRx.
  ///
  /// In en, this message translates to:
  /// **'Download limit (KB/s)'**
  String get bandixLimitRx;

  /// No description provided for @bandixLimitTx.
  ///
  /// In en, this message translates to:
  /// **'Upload limit (KB/s)'**
  String get bandixLimitTx;

  /// No description provided for @bandixLimitsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not read current config (bridge unavailable); saving will still be attempted.'**
  String get bandixLimitsUnavailable;

  /// No description provided for @bandixInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a non-negative integer.'**
  String get bandixInvalidNumber;

  /// No description provided for @bandixWhitelistTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate-limit whitelist'**
  String get bandixWhitelistTitle;

  /// No description provided for @bandixWhitelistBody.
  ///
  /// In en, this message translates to:
  /// **'Whitelisted devices are not rate-limited; the switch applies immediately.'**
  String get bandixWhitelistBody;

  /// No description provided for @bandixWhitelistEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enable whitelist'**
  String get bandixWhitelistEnabled;

  /// No description provided for @bandixAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get bandixAdd;

  /// No description provided for @bandixHostnameTitle.
  ///
  /// In en, this message translates to:
  /// **'Hostname binding'**
  String get bandixHostnameTitle;

  /// No description provided for @bandixHostnameBody.
  ///
  /// In en, this message translates to:
  /// **'Bind a display name to a device (leave empty to clear); it may take a few seconds to apply.'**
  String get bandixHostnameBody;

  /// No description provided for @bandixHostnameField.
  ///
  /// In en, this message translates to:
  /// **'Hostname'**
  String get bandixHostnameField;

  /// No description provided for @bandixHostnameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. living-room-tv'**
  String get bandixHostnameHint;

  /// No description provided for @bandixMacRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter or pick a device MAC first.'**
  String get bandixMacRequired;

  /// No description provided for @bandixPanelNote.
  ///
  /// In en, this message translates to:
  /// **'Data comes from the bridge contract quartz.bandix (same source as the web UI); engine params (port/interface/data dir) stay on the web settings page.'**
  String get bandixPanelNote;

  /// No description provided for @bandixTopTitle.
  ///
  /// In en, this message translates to:
  /// **'Top devices by traffic'**
  String get bandixTopTitle;

  /// No description provided for @bandixTopNote.
  ///
  /// In en, this message translates to:
  /// **'Rate = device-side WAN; Total = all traffic; share = cumulative; sorted by total (top 8); policy = whitelist/schedule/quota.'**
  String get bandixTopNote;

  /// No description provided for @bandixSummaryNote.
  ///
  /// In en, this message translates to:
  /// **'The default rate limit applies to devices without an individual limit; whitelisted devices are exempt (full rules on the web Bandix page).'**
  String get bandixSummaryNote;

  /// No description provided for @bandixDefaultLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Default rate limit'**
  String get bandixDefaultLimitLabel;

  /// No description provided for @bandixWhitelistState.
  ///
  /// In en, this message translates to:
  /// **'Whitelist'**
  String get bandixWhitelistState;

  /// No description provided for @bandixUnlimited.
  ///
  /// In en, this message translates to:
  /// **'unlimited'**
  String get bandixUnlimited;

  /// No description provided for @bandixOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get bandixOn;

  /// No description provided for @bandixOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get bandixOff;

  /// No description provided for @bandixRulesCount.
  ///
  /// In en, this message translates to:
  /// **'rules {n}'**
  String bandixRulesCount(int n);

  /// No description provided for @bandixQuotasCount.
  ///
  /// In en, this message translates to:
  /// **'quotas {n}'**
  String bandixQuotasCount(int n);

  /// No description provided for @bandixWlDevicesCount.
  ///
  /// In en, this message translates to:
  /// **'devices {n}'**
  String bandixWlDevicesCount(int n);

  /// No description provided for @bandixPolicyWhitelisted.
  ///
  /// In en, this message translates to:
  /// **'Whitelisted'**
  String get bandixPolicyWhitelisted;

  /// No description provided for @bandixPolicyLimits.
  ///
  /// In en, this message translates to:
  /// **'Limits {n}'**
  String bandixPolicyLimits(int n);

  /// No description provided for @bandixPolicyQuota.
  ///
  /// In en, this message translates to:
  /// **'Quota'**
  String get bandixPolicyQuota;

  /// No description provided for @bandixPolicyDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get bandixPolicyDefault;

  /// No description provided for @bandixTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get bandixTotalLabel;

  /// No description provided for @navRouter.
  ///
  /// In en, this message translates to:
  /// **'Router'**
  String get navRouter;

  /// No description provided for @navCellular.
  ///
  /// In en, this message translates to:
  /// **'Cellular'**
  String get navCellular;

  /// No description provided for @cellularUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Cellular management unavailable'**
  String get cellularUnavailableTitle;

  /// No description provided for @cellularUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'qmodem / QuartzModem is not installed on this firmware, or no modem is detected. The uplink may still be 5G SA, but the app cannot show cellular details, SMS or AT.'**
  String get cellularUnavailableBody;

  /// No description provided for @cellularUnavailableHint.
  ///
  /// In en, this message translates to:
  /// **'The app only shows capabilities the router actually provides; missing packages have no entry.'**
  String get cellularUnavailableHint;

  /// No description provided for @cellularUnavailableStep1.
  ///
  /// In en, this message translates to:
  /// **'Check whether qmodem / QuartzModem is installed'**
  String get cellularUnavailableStep1;

  /// No description provided for @cellularUnavailableStep2.
  ///
  /// In en, this message translates to:
  /// **'Check the USB / PCIe modem and its power'**
  String get cellularUnavailableStep2;

  /// No description provided for @cellularUnavailableStep3.
  ///
  /// In en, this message translates to:
  /// **'Confirm the modem is visible in LuCI → 5G Modem'**
  String get cellularUnavailableStep3;

  /// No description provided for @cellularCumulativeUsage.
  ///
  /// In en, this message translates to:
  /// **'Module total {size}'**
  String cellularCumulativeUsage(String size);

  /// No description provided for @cellularSignal.
  ///
  /// In en, this message translates to:
  /// **'Signal'**
  String get cellularSignal;

  /// No description provided for @cellularSignalQuality.
  ///
  /// In en, this message translates to:
  /// **'Signal quality'**
  String get cellularSignalQuality;

  /// No description provided for @cellularSignalUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Signal metrics not supported by this modem'**
  String get cellularSignalUnsupported;

  /// No description provided for @cellularQualityGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get cellularQualityGood;

  /// No description provided for @cellularQualityFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get cellularQualityFair;

  /// No description provided for @cellularQualityPoor.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get cellularQualityPoor;

  /// No description provided for @cellularRsrpHistory.
  ///
  /// In en, this message translates to:
  /// **'RSRP history'**
  String get cellularRsrpHistory;

  /// No description provided for @cellularSeriesHint.
  ///
  /// In en, this message translates to:
  /// **'every {step}s · {points} points'**
  String cellularSeriesHint(String step, String points);

  /// No description provided for @cellularOperatorChinaMobile.
  ///
  /// In en, this message translates to:
  /// **'China Mobile'**
  String get cellularOperatorChinaMobile;

  /// No description provided for @cellularOperatorChinaUnicom.
  ///
  /// In en, this message translates to:
  /// **'China Unicom'**
  String get cellularOperatorChinaUnicom;

  /// No description provided for @cellularOperatorChinaTelecom.
  ///
  /// In en, this message translates to:
  /// **'China Telecom'**
  String get cellularOperatorChinaTelecom;

  /// No description provided for @cellularNoResetPlan.
  ///
  /// In en, this message translates to:
  /// **'No reset plan'**
  String get cellularNoResetPlan;

  /// No description provided for @cellularResetMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly {day} · {time}'**
  String cellularResetMonthly(int day, String time);

  /// No description provided for @cellularResetWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly · {time}'**
  String cellularResetWeekly(String time);

  /// No description provided for @cellularResetDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily · {time}'**
  String cellularResetDaily(String time);

  /// No description provided for @tcpLabel.
  ///
  /// In en, this message translates to:
  /// **'TCP'**
  String get tcpLabel;

  /// No description provided for @udpLabel.
  ///
  /// In en, this message translates to:
  /// **'UDP'**
  String get udpLabel;

  /// No description provided for @cellularNetworkSim.
  ///
  /// In en, this message translates to:
  /// **'Network · SIM'**
  String get cellularNetworkSim;

  /// No description provided for @cellularServingCell.
  ///
  /// In en, this message translates to:
  /// **'Serving cell'**
  String get cellularServingCell;

  /// No description provided for @cellularRadioSection.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get cellularRadioSection;

  /// No description provided for @cellularCellSimSection.
  ///
  /// In en, this message translates to:
  /// **'Cell & SIM'**
  String get cellularCellSimSection;

  /// No description provided for @cellularConnectionSection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get cellularConnectionSection;

  /// No description provided for @cellularHardwareSection.
  ///
  /// In en, this message translates to:
  /// **'Hardware'**
  String get cellularHardwareSection;

  /// No description provided for @cellularBandLabel.
  ///
  /// In en, this message translates to:
  /// **'Band'**
  String get cellularBandLabel;

  /// No description provided for @cellularArfcnLabel.
  ///
  /// In en, this message translates to:
  /// **'ARFCN'**
  String get cellularArfcnLabel;

  /// No description provided for @cellularPciLabel.
  ///
  /// In en, this message translates to:
  /// **'PCI'**
  String get cellularPciLabel;

  /// No description provided for @cellularBwLabel.
  ///
  /// In en, this message translates to:
  /// **'UL / DL BW'**
  String get cellularBwLabel;

  /// No description provided for @cellularScsLabel.
  ///
  /// In en, this message translates to:
  /// **'SCS'**
  String get cellularScsLabel;

  /// No description provided for @cellularDuplexLabel.
  ///
  /// In en, this message translates to:
  /// **'Duplex'**
  String get cellularDuplexLabel;

  /// No description provided for @cellularMccMncLabel.
  ///
  /// In en, this message translates to:
  /// **'MCC / MNC'**
  String get cellularMccMncLabel;

  /// No description provided for @cellularTacLabel.
  ///
  /// In en, this message translates to:
  /// **'TAC'**
  String get cellularTacLabel;

  /// No description provided for @cellularCellIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Cell ID'**
  String get cellularCellIdLabel;

  /// No description provided for @cellularSimStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'SIM status'**
  String get cellularSimStatusLabel;

  /// No description provided for @cellularSimSlotLabel.
  ///
  /// In en, this message translates to:
  /// **'SIM slot'**
  String get cellularSimSlotLabel;

  /// No description provided for @cellularSwitchableLabel.
  ///
  /// In en, this message translates to:
  /// **'Switchable'**
  String get cellularSwitchableLabel;

  /// No description provided for @cellularCqiLabel.
  ///
  /// In en, this message translates to:
  /// **'CQI UL / DL'**
  String get cellularCqiLabel;

  /// No description provided for @cellularAmbrLabel.
  ///
  /// In en, this message translates to:
  /// **'AMBR UL / DL'**
  String get cellularAmbrLabel;

  /// No description provided for @cellularPreferenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Preference'**
  String get cellularPreferenceLabel;

  /// No description provided for @cellularManufacturerLabel.
  ///
  /// In en, this message translates to:
  /// **'Manufacturer'**
  String get cellularManufacturerLabel;

  /// No description provided for @cellularRevisionLabel.
  ///
  /// In en, this message translates to:
  /// **'Revision'**
  String get cellularRevisionLabel;

  /// No description provided for @cellularVoltageLabel.
  ///
  /// In en, this message translates to:
  /// **'Voltage'**
  String get cellularVoltageLabel;

  /// No description provided for @cellularConnectStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Connect status'**
  String get cellularConnectStatusLabel;

  /// No description provided for @simStatusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get simStatusReady;

  /// No description provided for @yesLabel.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yesLabel;

  /// No description provided for @noLabel.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get noLabel;

  /// No description provided for @unlockedLabel.
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get unlockedLabel;

  /// No description provided for @lockedLabel.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get lockedLabel;

  /// No description provided for @cellularNeighborIntra.
  ///
  /// In en, this message translates to:
  /// **'Intra-frequency'**
  String get cellularNeighborIntra;

  /// No description provided for @cellularNeighborInter.
  ///
  /// In en, this message translates to:
  /// **'Inter-frequency'**
  String get cellularNeighborInter;

  /// No description provided for @cellularSimLabel.
  ///
  /// In en, this message translates to:
  /// **'SIM'**
  String get cellularSimLabel;

  /// No description provided for @cellularSimSlot.
  ///
  /// In en, this message translates to:
  /// **'SIM slot'**
  String get cellularSimSlot;

  /// No description provided for @cellularFirmware.
  ///
  /// In en, this message translates to:
  /// **'Firmware'**
  String get cellularFirmware;

  /// No description provided for @cellularDial.
  ///
  /// In en, this message translates to:
  /// **'Dial-up'**
  String get cellularDial;

  /// No description provided for @cellularDialConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get cellularDialConnected;

  /// No description provided for @cellularDialDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get cellularDialDisconnected;

  /// No description provided for @cellularDialNow.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get cellularDialNow;

  /// No description provided for @cellularHang.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get cellularHang;

  /// No description provided for @cellularRedial.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get cellularRedial;

  /// No description provided for @cellularHangWarning.
  ///
  /// In en, this message translates to:
  /// **'Disconnecting takes the modem offline; if your LAN routes through it, this device may lose connectivity.'**
  String get cellularHangWarning;

  /// No description provided for @cellularRedialWarning.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting briefly interrupts the modem link.'**
  String get cellularRedialWarning;

  /// No description provided for @cellularEntryNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get cellularEntryNetwork;

  /// No description provided for @cellularEntryAt.
  ///
  /// In en, this message translates to:
  /// **'AT debug'**
  String get cellularEntryAt;

  /// No description provided for @cellularEntryLog.
  ///
  /// In en, this message translates to:
  /// **'Dial log'**
  String get cellularEntryLog;

  /// No description provided for @cellularGroupDial.
  ///
  /// In en, this message translates to:
  /// **'Dial'**
  String get cellularGroupDial;

  /// No description provided for @cellularGroupAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced modem settings'**
  String get cellularGroupAdvanced;

  /// No description provided for @cellularGroupMessages.
  ///
  /// In en, this message translates to:
  /// **'SMS & SIM'**
  String get cellularGroupMessages;

  /// No description provided for @cellularTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get cellularTabOverview;

  /// No description provided for @cellularTabConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get cellularTabConnection;

  /// No description provided for @cellularTabSimSms.
  ///
  /// In en, this message translates to:
  /// **'SIM & SMS'**
  String get cellularTabSimSms;

  /// No description provided for @cellularTabSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get cellularTabSystem;

  /// No description provided for @cellularCellSection.
  ///
  /// In en, this message translates to:
  /// **'Cell'**
  String get cellularCellSection;

  /// No description provided for @cellularEntryNetworkSub.
  ///
  /// In en, this message translates to:
  /// **'Network preference and band lock'**
  String get cellularEntryNetworkSub;

  /// No description provided for @cellularEntryNeighbor.
  ///
  /// In en, this message translates to:
  /// **'Neighbor cells'**
  String get cellularEntryNeighbor;

  /// No description provided for @cellularEntryNeighborSub.
  ///
  /// In en, this message translates to:
  /// **'LTE / NR measurements (read-only)'**
  String get cellularEntryNeighborSub;

  /// No description provided for @cellularEntryAtSub.
  ///
  /// In en, this message translates to:
  /// **'Port, presets and response history'**
  String get cellularEntryAtSub;

  /// No description provided for @cellularEntryMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Modem maintenance'**
  String get cellularEntryMaintenance;

  /// No description provided for @cellularEntryMaintenanceSub.
  ///
  /// In en, this message translates to:
  /// **'Dial mode, IMEI, reboot, counters'**
  String get cellularEntryMaintenanceSub;

  /// No description provided for @cellularEntryLogSub.
  ///
  /// In en, this message translates to:
  /// **'Dial and link events'**
  String get cellularEntryLogSub;

  /// No description provided for @cellularEntrySmsSub.
  ///
  /// In en, this message translates to:
  /// **'Messages, storage and sync'**
  String get cellularEntrySmsSub;

  /// No description provided for @cellularEntrySimSub.
  ///
  /// In en, this message translates to:
  /// **'SIM state and slot switch'**
  String get cellularEntrySimSub;

  /// No description provided for @cellularNeighborReadonly.
  ///
  /// In en, this message translates to:
  /// **'Cell locking stays in the web UI; the app only shows neighbor measurements.'**
  String get cellularNeighborReadonly;

  /// No description provided for @cellularNeighborEmpty.
  ///
  /// In en, this message translates to:
  /// **'No neighbor cells reported (unsupported by the modem or none visible).'**
  String get cellularNeighborEmpty;

  /// No description provided for @cellularNeighborLte.
  ///
  /// In en, this message translates to:
  /// **'LTE neighbors'**
  String get cellularNeighborLte;

  /// No description provided for @cellularNeighborNr.
  ///
  /// In en, this message translates to:
  /// **'NR neighbors'**
  String get cellularNeighborNr;

  /// No description provided for @cellularNeighborLock.
  ///
  /// In en, this message translates to:
  /// **'Cell lock state'**
  String get cellularNeighborLock;

  /// No description provided for @cellularRetryHint.
  ///
  /// In en, this message translates to:
  /// **'Refresh or try again later.'**
  String get cellularRetryHint;

  /// No description provided for @cellularStatsResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Traffic reset schedule'**
  String get cellularStatsResetTitle;

  /// No description provided for @cellularStatsResetHint.
  ///
  /// In en, this message translates to:
  /// **'Clears traffic counters on schedule (monthly uses day 1–28).'**
  String get cellularStatsResetHint;

  /// No description provided for @cellularStatsResetEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable automatic reset'**
  String get cellularStatsResetEnable;

  /// No description provided for @cellularStatsResetType.
  ///
  /// In en, this message translates to:
  /// **'Reset cycle'**
  String get cellularStatsResetType;

  /// No description provided for @cellularStatsDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get cellularStatsDaily;

  /// No description provided for @cellularStatsMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get cellularStatsMonthly;

  /// No description provided for @cellularStatsHour.
  ///
  /// In en, this message translates to:
  /// **'Reset hour'**
  String get cellularStatsHour;

  /// No description provided for @cellularStatsDay.
  ///
  /// In en, this message translates to:
  /// **'Reset day'**
  String get cellularStatsDay;

  /// No description provided for @cellularStatsApply.
  ///
  /// In en, this message translates to:
  /// **'Save reset schedule'**
  String get cellularStatsApply;

  /// No description provided for @cellularStatsSaved.
  ///
  /// In en, this message translates to:
  /// **'Reset schedule saved'**
  String get cellularStatsSaved;

  /// No description provided for @cellularAtPort.
  ///
  /// In en, this message translates to:
  /// **'AT port'**
  String get cellularAtPort;

  /// No description provided for @cellularAtPortInvalid.
  ///
  /// In en, this message translates to:
  /// **'{port} (invalid)'**
  String cellularAtPortInvalid(String port);

  /// No description provided for @cellularAtPortOther.
  ///
  /// In en, this message translates to:
  /// **'{port} (not this modem)'**
  String cellularAtPortOther(String port);

  /// No description provided for @cellularAtOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get cellularAtOutput;

  /// No description provided for @cellularAtOutputEmpty.
  ///
  /// In en, this message translates to:
  /// **'Commands and responses accumulate here after you send an AT command.'**
  String get cellularAtOutputEmpty;

  /// No description provided for @cellularAtClearOutput.
  ///
  /// In en, this message translates to:
  /// **'Clear output'**
  String get cellularAtClearOutput;

  /// No description provided for @cellularAtNoPorts.
  ///
  /// In en, this message translates to:
  /// **'No AT ports found'**
  String get cellularAtNoPorts;

  /// No description provided for @cellularAtSelectPort.
  ///
  /// In en, this message translates to:
  /// **'Select AT port'**
  String get cellularAtSelectPort;

  /// No description provided for @cellularAtInvalidPortWarning.
  ///
  /// In en, this message translates to:
  /// **'This port is invalid or does not belong to this modem; sending is disabled.'**
  String get cellularAtInvalidPortWarning;

  /// No description provided for @cellularMoreEntriesPlanned.
  ///
  /// In en, this message translates to:
  /// **'SIM switch · SMS · Advanced are planned for later rounds'**
  String get cellularMoreEntriesPlanned;

  /// No description provided for @cellularNetworkPrefer.
  ///
  /// In en, this message translates to:
  /// **'Network preference'**
  String get cellularNetworkPrefer;

  /// No description provided for @cellularNetworkPreferHint.
  ///
  /// In en, this message translates to:
  /// **'Multiple choices allowed; disabling a RAT forbids registering it (sent as an array).'**
  String get cellularNetworkPreferHint;

  /// No description provided for @cellularApplyPrefer.
  ///
  /// In en, this message translates to:
  /// **'Apply preference'**
  String get cellularApplyPrefer;

  /// No description provided for @cellularLockband.
  ///
  /// In en, this message translates to:
  /// **'Band lock'**
  String get cellularLockband;

  /// No description provided for @cellularLockbandUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Not locked (all bands available)'**
  String get cellularLockbandUnlocked;

  /// No description provided for @cellularLockbandHint.
  ///
  /// In en, this message translates to:
  /// **'Locking triggers a modem re-scan. Changes are read back and must be confirmed within 90 seconds, otherwise they roll back automatically (also on cellular health-check failure).'**
  String get cellularLockbandHint;

  /// No description provided for @cellularLockbandUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock this group'**
  String get cellularLockbandUnlock;

  /// No description provided for @cellularAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get cellularAdvanced;

  /// No description provided for @cellularUsbMode.
  ///
  /// In en, this message translates to:
  /// **'USB dial mode'**
  String get cellularUsbMode;

  /// No description provided for @cellularUsbSpeed.
  ///
  /// In en, this message translates to:
  /// **'USB speed'**
  String get cellularUsbSpeed;

  /// No description provided for @cellularTemp.
  ///
  /// In en, this message translates to:
  /// **'Modem temperature'**
  String get cellularTemp;

  /// No description provided for @cellularSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Failed to read current settings; pull to refresh and retry.'**
  String get cellularSettingsHint;

  /// No description provided for @cellularDangerWarning.
  ///
  /// In en, this message translates to:
  /// **'This rewrites modem configuration and may interrupt connectivity.'**
  String get cellularDangerWarning;

  /// No description provided for @cellularAtSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get cellularAtSend;

  /// No description provided for @cellularAtPresets.
  ///
  /// In en, this message translates to:
  /// **'Quick commands'**
  String get cellularAtPresets;

  /// No description provided for @cellularAtWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Same command surface as the web UI; use at your own risk'**
  String get cellularAtWarningTitle;

  /// No description provided for @cellularAtWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Quick commands come from the router (same source as the web UI). Any AT command is sent to the modem for real and can modify NV items, lock bands, or drop the link. Each send is confirmed and audited.'**
  String get cellularAtWarningBody;

  /// No description provided for @cellularAtConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Send {at}?'**
  String cellularAtConfirmTitle(String at);

  /// No description provided for @clearAction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearAction;

  /// No description provided for @cellularLogHintTitle.
  ///
  /// In en, this message translates to:
  /// **'Log comes from the modem dial script (last 100 lines)'**
  String get cellularLogHintTitle;

  /// No description provided for @cellularLogHintBody.
  ///
  /// In en, this message translates to:
  /// **'May contain carrier details and phone numbers; avoid sharing screenshots.'**
  String get cellularLogHintBody;

  /// No description provided for @cellularLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'(no log yet)'**
  String get cellularLogEmpty;

  /// No description provided for @model.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get model;

  /// No description provided for @deleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAction;

  /// No description provided for @cellularEntrySim.
  ///
  /// In en, this message translates to:
  /// **'SIM'**
  String get cellularEntrySim;

  /// No description provided for @cellularEntrySms.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get cellularEntrySms;

  /// No description provided for @cellularSimNoSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'SIM switching is not supported by this modem'**
  String get cellularSimNoSwitchTitle;

  /// No description provided for @cellularSimNoSwitchBody.
  ///
  /// In en, this message translates to:
  /// **'The modem does not expose SIM slot switching (`supportSwitch=0`); read-only.'**
  String get cellularSimNoSwitchBody;

  /// No description provided for @cellularSimStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get cellularSimStatus;

  /// No description provided for @cellularSimSwitch.
  ///
  /// In en, this message translates to:
  /// **'Switch SIM slot'**
  String get cellularSimSwitch;

  /// No description provided for @cellularSimSwitchApply.
  ///
  /// In en, this message translates to:
  /// **'Apply switch'**
  String get cellularSimSwitchApply;

  /// No description provided for @cellularSimSwitchConfirm.
  ///
  /// In en, this message translates to:
  /// **'Switch to SIM {slot}?'**
  String cellularSimSwitchConfirm(String slot);

  /// No description provided for @cellularSimSwitchWarning.
  ///
  /// In en, this message translates to:
  /// **'Switching restarts the modem data path; the network drops during the switch.'**
  String get cellularSimSwitchWarning;

  /// No description provided for @cellularSmsStorage.
  ///
  /// In en, this message translates to:
  /// **'SMS storage'**
  String get cellularSmsStorage;

  /// No description provided for @cellularSmsPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages stay in device memory only'**
  String get cellularSmsPrivacyTitle;

  /// No description provided for @cellularSmsPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Not persisted or uploaded; cleared when you leave the page.'**
  String get cellularSmsPrivacyBody;

  /// No description provided for @cellularSmsEmpty.
  ///
  /// In en, this message translates to:
  /// **'(no messages)'**
  String get cellularSmsEmpty;

  /// No description provided for @cellularSmsCount.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{1 message} other{{total} messages}} · {unread} unread'**
  String cellularSmsCount(int total, int unread);

  /// No description provided for @cellularSmsSentTag.
  ///
  /// In en, this message translates to:
  /// **'sent'**
  String get cellularSmsSentTag;

  /// No description provided for @cellularSmsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this message?'**
  String get cellularSmsDeleteConfirm;

  /// No description provided for @cellularSmsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get cellularSmsDeleteBody;

  /// No description provided for @cellularSmsCompose.
  ///
  /// In en, this message translates to:
  /// **'New message'**
  String get cellularSmsCompose;

  /// No description provided for @cellularSmsRecipient.
  ///
  /// In en, this message translates to:
  /// **'Recipient'**
  String get cellularSmsRecipient;

  /// No description provided for @cellularSmsContent.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get cellularSmsContent;

  /// No description provided for @cellularSmsSendAction.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get cellularSmsSendAction;

  /// No description provided for @cellularModule.
  ///
  /// In en, this message translates to:
  /// **'Modem'**
  String get cellularModule;

  /// No description provided for @cellularUsbModeSection.
  ///
  /// In en, this message translates to:
  /// **'USB dial mode'**
  String get cellularUsbModeSection;

  /// No description provided for @cellularUsbModeWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Re-enumerates the USB data path'**
  String get cellularUsbModeWarningTitle;

  /// No description provided for @cellularUsbModeWarningBody.
  ///
  /// In en, this message translates to:
  /// **'The mode (qmi/ecm/mbim/rndis/ncm) decides how the modem exposes its data port; switching drops the current link and re-enumerates. Unrelated to 5G/4G network preference.'**
  String get cellularUsbModeWarningBody;

  /// No description provided for @cellularUsbModeApply.
  ///
  /// In en, this message translates to:
  /// **'Apply USB mode'**
  String get cellularUsbModeApply;

  /// No description provided for @cellularReboot.
  ///
  /// In en, this message translates to:
  /// **'Modem reboot'**
  String get cellularReboot;

  /// No description provided for @cellularRebootSoft.
  ///
  /// In en, this message translates to:
  /// **'Soft reboot'**
  String get cellularRebootSoft;

  /// No description provided for @cellularRebootHard.
  ///
  /// In en, this message translates to:
  /// **'Hard reboot'**
  String get cellularRebootHard;

  /// No description provided for @cellularRebootUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This modem declares no reboot capability.'**
  String get cellularRebootUnsupported;

  /// No description provided for @cellularRebootWarning.
  ///
  /// In en, this message translates to:
  /// **'Rebooting interrupts the data link; a soft reboot takes about 45 seconds (USB re-enumeration).'**
  String get cellularRebootWarning;

  /// No description provided for @cellularImeiSection.
  ///
  /// In en, this message translates to:
  /// **'IMEI (sensitive)'**
  String get cellularImeiSection;

  /// No description provided for @cellularImeiWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Changing IMEI carries legal and compliance risk'**
  String get cellularImeiWarningTitle;

  /// No description provided for @cellularImeiWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Same as the web UI: the capability is not blocked; the risk is yours. Verify local regulations first — the change is audited.'**
  String get cellularImeiWarningBody;

  /// No description provided for @cellularImeiInput.
  ///
  /// In en, this message translates to:
  /// **'New IMEI (15 digits)'**
  String get cellularImeiInput;

  /// No description provided for @cellularImeiApply.
  ///
  /// In en, this message translates to:
  /// **'Write IMEI'**
  String get cellularImeiApply;

  /// No description provided for @cellularMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Statistics & logs'**
  String get cellularMaintenance;

  /// No description provided for @cellularSaveStats.
  ///
  /// In en, this message translates to:
  /// **'Save stats to NVM'**
  String get cellularSaveStats;

  /// No description provided for @cellularClearStats.
  ///
  /// In en, this message translates to:
  /// **'Clear traffic stats'**
  String get cellularClearStats;

  /// No description provided for @cellularClearDialLog.
  ///
  /// In en, this message translates to:
  /// **'Clear dial log'**
  String get cellularClearDialLog;

  /// No description provided for @cellularDisabledFeatures.
  ///
  /// In en, this message translates to:
  /// **'Disabled features: {list}'**
  String cellularDisabledFeatures(String list);

  /// No description provided for @routerGroupNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get routerGroupNetwork;

  /// No description provided for @routerGroupSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get routerGroupSecurity;

  /// No description provided for @routerGroupSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get routerGroupSystem;

  /// No description provided for @routerGroupLan.
  ///
  /// In en, this message translates to:
  /// **'LAN'**
  String get routerGroupLan;

  /// No description provided for @routerEntryInterfaces.
  ///
  /// In en, this message translates to:
  /// **'Interfaces'**
  String get routerEntryInterfaces;

  /// No description provided for @routerEntryInterfacesSub.
  ///
  /// In en, this message translates to:
  /// **'Manage LAN/WAN interfaces and protocols'**
  String get routerEntryInterfacesSub;

  /// No description provided for @routerEntryWireless.
  ///
  /// In en, this message translates to:
  /// **'Wireless'**
  String get routerEntryWireless;

  /// No description provided for @routerEntryWirelessSub.
  ///
  /// In en, this message translates to:
  /// **'Radios and SSID settings'**
  String get routerEntryWirelessSub;

  /// No description provided for @routerEntryDhcp.
  ///
  /// In en, this message translates to:
  /// **'DHCP & DNS'**
  String get routerEntryDhcp;

  /// No description provided for @routerEntryDhcpSub.
  ///
  /// In en, this message translates to:
  /// **'Address pool, leases and dnsmasq'**
  String get routerEntryDhcpSub;

  /// No description provided for @routerEntryRoutes.
  ///
  /// In en, this message translates to:
  /// **'Static routes'**
  String get routerEntryRoutes;

  /// No description provided for @routerEntryRoutesSub.
  ///
  /// In en, this message translates to:
  /// **'Routes and rules'**
  String get routerEntryRoutesSub;

  /// No description provided for @routerEntryFirewall.
  ///
  /// In en, this message translates to:
  /// **'Firewall'**
  String get routerEntryFirewall;

  /// No description provided for @routerEntryFirewallSub.
  ///
  /// In en, this message translates to:
  /// **'Zones, rules and port forwarding'**
  String get routerEntryFirewallSub;

  /// No description provided for @routerEntrySystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get routerEntrySystem;

  /// No description provided for @routerEntrySystemSub.
  ///
  /// In en, this message translates to:
  /// **'Hostname, time and logs'**
  String get routerEntrySystemSub;

  /// No description provided for @routerEntryAdmin.
  ///
  /// In en, this message translates to:
  /// **'Administration'**
  String get routerEntryAdmin;

  /// No description provided for @routerEntryAdminSub.
  ///
  /// In en, this message translates to:
  /// **'Password and SSH'**
  String get routerEntryAdminSub;

  /// No description provided for @adminPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Root password'**
  String get adminPasswordTitle;

  /// No description provided for @adminPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'After changing, SSH and web login use the new password immediately; the current App session is unaffected.'**
  String get adminPasswordHint;

  /// No description provided for @adminNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get adminNewPassword;

  /// No description provided for @adminConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get adminConfirmPassword;

  /// No description provided for @adminChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get adminChangePassword;

  /// No description provided for @adminPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get adminPasswordTooShort;

  /// No description provided for @adminPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two passwords do not match'**
  String get adminPasswordMismatch;

  /// No description provided for @adminPasswordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password updated'**
  String get adminPasswordChanged;

  /// No description provided for @adminPasswordFailed.
  ///
  /// In en, this message translates to:
  /// **'Password update failed'**
  String get adminPasswordFailed;

  /// No description provided for @adminPasswordWarning.
  ///
  /// In en, this message translates to:
  /// **'Change the root password? Verify SSH/web login with the new password immediately; a forgotten password requires a reset or reflash.'**
  String get adminPasswordWarning;

  /// No description provided for @adminShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get adminShowPassword;

  /// No description provided for @adminHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get adminHidePassword;

  /// No description provided for @adminSshTitle.
  ///
  /// In en, this message translates to:
  /// **'SSH access'**
  String get adminSshTitle;

  /// No description provided for @adminSshHint.
  ///
  /// In en, this message translates to:
  /// **'dropbear settings; restart the SSH service after saving.'**
  String get adminSshHint;

  /// No description provided for @adminSshEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable SSH'**
  String get adminSshEnable;

  /// No description provided for @adminSshEnableHint.
  ///
  /// In en, this message translates to:
  /// **'Disabling makes SSH unavailable (web/App still work).'**
  String get adminSshEnableHint;

  /// No description provided for @adminSshInterface.
  ///
  /// In en, this message translates to:
  /// **'Listen interface'**
  String get adminSshInterface;

  /// No description provided for @adminSshInterfaceHint.
  ///
  /// In en, this message translates to:
  /// **'Empty = all interfaces; e.g. lan'**
  String get adminSshInterfaceHint;

  /// No description provided for @adminSshPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get adminSshPort;

  /// No description provided for @adminPasswordAuth.
  ///
  /// In en, this message translates to:
  /// **'Password authentication'**
  String get adminPasswordAuth;

  /// No description provided for @adminRootPasswordAuth.
  ///
  /// In en, this message translates to:
  /// **'Allow root password login'**
  String get adminRootPasswordAuth;

  /// No description provided for @adminGatewayPorts.
  ///
  /// In en, this message translates to:
  /// **'GatewayPorts'**
  String get adminGatewayPorts;

  /// No description provided for @adminOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get adminOn;

  /// No description provided for @adminOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get adminOff;

  /// No description provided for @adminSshService.
  ///
  /// In en, this message translates to:
  /// **'SSH service'**
  String get adminSshService;

  /// No description provided for @adminSshRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart SSH service'**
  String get adminSshRestart;

  /// No description provided for @adminSshRestartHint.
  ///
  /// In en, this message translates to:
  /// **'Restart after changing the port/authentication; current SSH sessions drop, the App is unaffected.'**
  String get adminSshRestartHint;

  /// No description provided for @adminSshRestartWarning.
  ///
  /// In en, this message translates to:
  /// **'Restarting dropbear disconnects current SSH sessions. Verify the port/password settings first or you may lock yourself out of SSH.'**
  String get adminSshRestartWarning;

  /// No description provided for @adminSshRestarted.
  ///
  /// In en, this message translates to:
  /// **'SSH service restarted'**
  String get adminSshRestarted;

  /// No description provided for @adminSshUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No dropbear configuration found (SSH not installed).'**
  String get adminSshUnavailable;

  /// No description provided for @adminNote.
  ///
  /// In en, this message translates to:
  /// **'A forgotten root password requires a factory reset or reflash; keep a working SSH key or backup login method.'**
  String get adminNote;

  /// No description provided for @routerEntryInit.
  ///
  /// In en, this message translates to:
  /// **'Startup'**
  String get routerEntryInit;

  /// No description provided for @routerEntryInitSub.
  ///
  /// In en, this message translates to:
  /// **'Boot services and control'**
  String get routerEntryInitSub;

  /// No description provided for @routerEntryClientsSub.
  ///
  /// In en, this message translates to:
  /// **'{n} online'**
  String routerEntryClientsSub(int n);

  /// No description provided for @firewallDefaults.
  ///
  /// In en, this message translates to:
  /// **'Default policy'**
  String get firewallDefaults;

  /// No description provided for @firewallZones.
  ///
  /// In en, this message translates to:
  /// **'Zones'**
  String get firewallZones;

  /// No description provided for @firewallForwards.
  ///
  /// In en, this message translates to:
  /// **'Zone forwarding'**
  String get firewallForwards;

  /// No description provided for @firewallRules.
  ///
  /// In en, this message translates to:
  /// **'Traffic rules'**
  String get firewallRules;

  /// No description provided for @firewallRedirects.
  ///
  /// In en, this message translates to:
  /// **'Port forwards'**
  String get firewallRedirects;

  /// No description provided for @firewallAddZone.
  ///
  /// In en, this message translates to:
  /// **'Add zone'**
  String get firewallAddZone;

  /// No description provided for @firewallAddForward.
  ///
  /// In en, this message translates to:
  /// **'Add forwarding'**
  String get firewallAddForward;

  /// No description provided for @firewallAddRule.
  ///
  /// In en, this message translates to:
  /// **'Add rule'**
  String get firewallAddRule;

  /// No description provided for @firewallAddRedirect.
  ///
  /// In en, this message translates to:
  /// **'Add port forward'**
  String get firewallAddRedirect;

  /// No description provided for @firewallEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get firewallEdit;

  /// No description provided for @firewallDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get firewallDelete;

  /// No description provided for @firewallDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\"? It takes effect immediately; it will auto-rollback if not confirmed within 90 seconds.'**
  String firewallDeleteBody(String title);

  /// No description provided for @firewallEmptyZones.
  ///
  /// In en, this message translates to:
  /// **'No zones'**
  String get firewallEmptyZones;

  /// No description provided for @firewallEmptyForwards.
  ///
  /// In en, this message translates to:
  /// **'No zone forwarding'**
  String get firewallEmptyForwards;

  /// No description provided for @firewallEmptyRules.
  ///
  /// In en, this message translates to:
  /// **'No rules'**
  String get firewallEmptyRules;

  /// No description provided for @firewallEmptyRedirects.
  ///
  /// In en, this message translates to:
  /// **'No port forwards'**
  String get firewallEmptyRedirects;

  /// No description provided for @firewallHint.
  ///
  /// In en, this message translates to:
  /// **'Common fields only; ipset, time windows and raw arguments remain in the web UI.'**
  String get firewallHint;

  /// No description provided for @firewallInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get firewallInput;

  /// No description provided for @firewallOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get firewallOutput;

  /// No description provided for @firewallForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get firewallForward;

  /// No description provided for @firewallSynFlood.
  ///
  /// In en, this message translates to:
  /// **'SYN-flood protection'**
  String get firewallSynFlood;

  /// No description provided for @firewallFullcone.
  ///
  /// In en, this message translates to:
  /// **'FullCone NAT'**
  String get firewallFullcone;

  /// No description provided for @firewallFlowOffloading.
  ///
  /// In en, this message translates to:
  /// **'Software flow offloading'**
  String get firewallFlowOffloading;

  /// No description provided for @firewallFlowOffloadingHw.
  ///
  /// In en, this message translates to:
  /// **'Hardware flow offloading'**
  String get firewallFlowOffloadingHw;

  /// No description provided for @firewallName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get firewallName;

  /// No description provided for @firewallNetwork.
  ///
  /// In en, this message translates to:
  /// **'Covered networks'**
  String get firewallNetwork;

  /// No description provided for @firewallDevice.
  ///
  /// In en, this message translates to:
  /// **'Covered devices'**
  String get firewallDevice;

  /// No description provided for @firewallMasq.
  ///
  /// In en, this message translates to:
  /// **'IPv4 masquerading'**
  String get firewallMasq;

  /// No description provided for @firewallMtuFix.
  ///
  /// In en, this message translates to:
  /// **'MSS clamping'**
  String get firewallMtuFix;

  /// No description provided for @firewallEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get firewallEnabled;

  /// No description provided for @firewallLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get firewallLog;

  /// No description provided for @firewallFamily.
  ///
  /// In en, this message translates to:
  /// **'Address family'**
  String get firewallFamily;

  /// No description provided for @firewallSrc.
  ///
  /// In en, this message translates to:
  /// **'Source zone'**
  String get firewallSrc;

  /// No description provided for @firewallDest.
  ///
  /// In en, this message translates to:
  /// **'Destination zone'**
  String get firewallDest;

  /// No description provided for @firewallProto.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get firewallProto;

  /// No description provided for @firewallSrcPort.
  ///
  /// In en, this message translates to:
  /// **'Source port'**
  String get firewallSrcPort;

  /// No description provided for @firewallDestPort.
  ///
  /// In en, this message translates to:
  /// **'Destination port'**
  String get firewallDestPort;

  /// No description provided for @firewallSrcIp.
  ///
  /// In en, this message translates to:
  /// **'Source address'**
  String get firewallSrcIp;

  /// No description provided for @firewallDestIp.
  ///
  /// In en, this message translates to:
  /// **'Destination address'**
  String get firewallDestIp;

  /// No description provided for @firewallDport.
  ///
  /// In en, this message translates to:
  /// **'External port'**
  String get firewallDport;

  /// No description provided for @firewallTarget.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get firewallTarget;

  /// No description provided for @firewallReflection.
  ///
  /// In en, this message translates to:
  /// **'NAT reflection'**
  String get firewallReflection;

  /// No description provided for @firewallAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get firewallAccept;

  /// No description provided for @firewallReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get firewallReject;

  /// No description provided for @firewallDrop.
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get firewallDrop;

  /// No description provided for @firewallMark.
  ///
  /// In en, this message translates to:
  /// **'Mark'**
  String get firewallMark;

  /// No description provided for @firewallDnat.
  ///
  /// In en, this message translates to:
  /// **'DNAT'**
  String get firewallDnat;

  /// No description provided for @firewallSnat.
  ///
  /// In en, this message translates to:
  /// **'SNAT'**
  String get firewallSnat;

  /// No description provided for @firewallAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get firewallAny;

  /// No description provided for @firewallIpv4.
  ///
  /// In en, this message translates to:
  /// **'IPv4'**
  String get firewallIpv4;

  /// No description provided for @firewallIpv6.
  ///
  /// In en, this message translates to:
  /// **'IPv6'**
  String get firewallIpv6;

  /// No description provided for @firewallZoneWarning.
  ///
  /// In en, this message translates to:
  /// **'Changing a zone name/network/masquerading may disconnect the current session; unconfirmed changes auto-rollback within 90 seconds.'**
  String get firewallZoneWarning;

  /// No description provided for @firewallAtLeastOne.
  ///
  /// In en, this message translates to:
  /// **'Fill in at least one field'**
  String get firewallAtLeastOne;

  /// No description provided for @firewallDisabled.
  ///
  /// In en, this message translates to:
  /// **'disabled'**
  String get firewallDisabled;

  /// No description provided for @routerGroupAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get routerGroupAdvanced;

  /// No description provided for @routerEntryMounts.
  ///
  /// In en, this message translates to:
  /// **'Mount points'**
  String get routerEntryMounts;

  /// No description provided for @routerEntryMountsSub.
  ///
  /// In en, this message translates to:
  /// **'Disks and swap'**
  String get routerEntryMountsSub;

  /// No description provided for @routerEntryCron.
  ///
  /// In en, this message translates to:
  /// **'Scheduled tasks'**
  String get routerEntryCron;

  /// No description provided for @routerEntryCronSub.
  ///
  /// In en, this message translates to:
  /// **'Run commands on a schedule'**
  String get routerEntryCronSub;

  /// No description provided for @cronHint.
  ///
  /// In en, this message translates to:
  /// **'One cron job per line (minute hour day month weekday command); cron reloads after saving.'**
  String get cronHint;

  /// No description provided for @cronSave.
  ///
  /// In en, this message translates to:
  /// **'Save and reload cron'**
  String get cronSave;

  /// No description provided for @cronSaved.
  ///
  /// In en, this message translates to:
  /// **'Crontab saved and reloaded'**
  String get cronSaved;

  /// No description provided for @cronReloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Crontab saved, but cron reload failed'**
  String get cronReloadFailed;

  /// No description provided for @cronDanger.
  ///
  /// In en, this message translates to:
  /// **'Scheduled tasks run as root; a bad line can affect the system. Save anyway?'**
  String get cronDanger;

  /// No description provided for @cronLines.
  ///
  /// In en, this message translates to:
  /// **'Non-empty lines: {n}'**
  String cronLines(int n);

  /// No description provided for @routerEntryLed.
  ///
  /// In en, this message translates to:
  /// **'LED configuration'**
  String get routerEntryLed;

  /// No description provided for @routerEntryLedSub.
  ///
  /// In en, this message translates to:
  /// **'Indicators and triggers'**
  String get routerEntryLedSub;

  /// No description provided for @mountsCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current mounts'**
  String get mountsCurrent;

  /// No description provided for @mountsConfigured.
  ///
  /// In en, this message translates to:
  /// **'Mount configuration'**
  String get mountsConfigured;

  /// No description provided for @mountsSwaps.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get mountsSwaps;

  /// No description provided for @mountsGlobal.
  ///
  /// In en, this message translates to:
  /// **'Global mount options'**
  String get mountsGlobal;

  /// No description provided for @mountsAddMount.
  ///
  /// In en, this message translates to:
  /// **'Add mount'**
  String get mountsAddMount;

  /// No description provided for @mountsAddSwap.
  ///
  /// In en, this message translates to:
  /// **'Add swap'**
  String get mountsAddSwap;

  /// No description provided for @mountsEmptyMounts.
  ///
  /// In en, this message translates to:
  /// **'No mount configuration'**
  String get mountsEmptyMounts;

  /// No description provided for @mountsEmptySwaps.
  ///
  /// In en, this message translates to:
  /// **'No swap'**
  String get mountsEmptySwaps;

  /// No description provided for @mountsEmptyCurrent.
  ///
  /// In en, this message translates to:
  /// **'No mount points to show'**
  String get mountsEmptyCurrent;

  /// No description provided for @mountsDevice.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get mountsDevice;

  /// No description provided for @mountsTarget.
  ///
  /// In en, this message translates to:
  /// **'Mount point'**
  String get mountsTarget;

  /// No description provided for @mountsFstype.
  ///
  /// In en, this message translates to:
  /// **'Filesystem'**
  String get mountsFstype;

  /// No description provided for @mountsOptions.
  ///
  /// In en, this message translates to:
  /// **'Mount options'**
  String get mountsOptions;

  /// No description provided for @mountsEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get mountsEnabled;

  /// No description provided for @mountsFsck.
  ///
  /// In en, this message translates to:
  /// **'Check on boot'**
  String get mountsFsck;

  /// No description provided for @mountsUuid.
  ///
  /// In en, this message translates to:
  /// **'UUID'**
  String get mountsUuid;

  /// No description provided for @mountsLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get mountsLabel;

  /// No description provided for @mountsGlobalAnonSwap.
  ///
  /// In en, this message translates to:
  /// **'Auto-mount anonymous swap'**
  String get mountsGlobalAnonSwap;

  /// No description provided for @mountsGlobalAnonMount.
  ///
  /// In en, this message translates to:
  /// **'Auto-mount anonymous disks'**
  String get mountsGlobalAnonMount;

  /// No description provided for @mountsGlobalAutoSwap.
  ///
  /// In en, this message translates to:
  /// **'Auto-mount swap'**
  String get mountsGlobalAutoSwap;

  /// No description provided for @mountsGlobalAutoMount.
  ///
  /// In en, this message translates to:
  /// **'Auto-mount configured disks'**
  String get mountsGlobalAutoMount;

  /// No description provided for @mountsGlobalCheckFsck.
  ///
  /// In en, this message translates to:
  /// **'Check filesystems on boot'**
  String get mountsGlobalCheckFsck;

  /// No description provided for @mountsGlobalDelayRoot.
  ///
  /// In en, this message translates to:
  /// **'Root mount delay (s)'**
  String get mountsGlobalDelayRoot;

  /// No description provided for @mountsUsage.
  ///
  /// In en, this message translates to:
  /// **'used {used} / {total}'**
  String mountsUsage(String used, String total);

  /// No description provided for @mountsHint.
  ///
  /// In en, this message translates to:
  /// **'Mount/swap settings are written to fstab; they take effect on next boot or a manual fstab reload.'**
  String get mountsHint;

  /// No description provided for @mountsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete the configuration for \"{title}\"? Already-mounted filesystems are not unmounted.'**
  String mountsDeleteBody(String title);

  /// No description provided for @ledsConfigured.
  ///
  /// In en, this message translates to:
  /// **'LED configuration'**
  String get ledsConfigured;

  /// No description provided for @ledsAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available LEDs'**
  String get ledsAvailable;

  /// No description provided for @ledsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add LED'**
  String get ledsAdd;

  /// No description provided for @ledsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No LED configuration'**
  String get ledsEmpty;

  /// No description provided for @ledsEmptyAvailable.
  ///
  /// In en, this message translates to:
  /// **'No LED devices available'**
  String get ledsEmptyAvailable;

  /// No description provided for @ledsName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get ledsName;

  /// No description provided for @ledsSysfs.
  ///
  /// In en, this message translates to:
  /// **'Device (sysfs)'**
  String get ledsSysfs;

  /// No description provided for @ledsTrigger.
  ///
  /// In en, this message translates to:
  /// **'Trigger'**
  String get ledsTrigger;

  /// No description provided for @ledsDefault.
  ///
  /// In en, this message translates to:
  /// **'Default on'**
  String get ledsDefault;

  /// No description provided for @ledsDev.
  ///
  /// In en, this message translates to:
  /// **'Trigger device'**
  String get ledsDev;

  /// No description provided for @ledsInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval (ms)'**
  String get ledsInterval;

  /// No description provided for @ledsDelayOn.
  ///
  /// In en, this message translates to:
  /// **'On delay (ms)'**
  String get ledsDelayOn;

  /// No description provided for @ledsDelayOff.
  ///
  /// In en, this message translates to:
  /// **'Off delay (ms)'**
  String get ledsDelayOff;

  /// No description provided for @ledsHint.
  ///
  /// In en, this message translates to:
  /// **'sysfs and triggers come from the current device; apply and confirm after editing.'**
  String get ledsHint;

  /// No description provided for @ledsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete the LED configuration for \"{title}\"?'**
  String ledsDeleteBody(String title);

  /// No description provided for @routerChipNative.
  ///
  /// In en, this message translates to:
  /// **'Native'**
  String get routerChipNative;

  /// No description provided for @routerChipGeneric.
  ///
  /// In en, this message translates to:
  /// **'Form'**
  String get routerChipGeneric;

  /// No description provided for @routerChipReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get routerChipReady;

  /// No description provided for @routerChipSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get routerChipSoon;

  /// No description provided for @routerMoreHint.
  ///
  /// In en, this message translates to:
  /// **'More router settings are coming in a later version.'**
  String get routerMoreHint;

  /// No description provided for @bandixPolicyLabel.
  ///
  /// In en, this message translates to:
  /// **'Policy'**
  String get bandixPolicyLabel;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @clientHost.
  ///
  /// In en, this message translates to:
  /// **'Hostname'**
  String get clientHost;

  /// No description provided for @clientIp.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get clientIp;

  /// No description provided for @clientLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last seen'**
  String get clientLastSeen;

  /// No description provided for @servicesCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Services & cores'**
  String get servicesCardTitle;

  /// No description provided for @dockerContainers.
  ///
  /// In en, this message translates to:
  /// **'Containers'**
  String get dockerContainers;

  /// No description provided for @dockerNetworks.
  ///
  /// In en, this message translates to:
  /// **'Networks'**
  String get dockerNetworks;

  /// No description provided for @dockerVolumes.
  ///
  /// In en, this message translates to:
  /// **'Volumes'**
  String get dockerVolumes;

  /// No description provided for @dockerEngine.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get dockerEngine;

  /// No description provided for @dockerRoot.
  ///
  /// In en, this message translates to:
  /// **'Root'**
  String get dockerRoot;

  /// No description provided for @dockerNoContainers.
  ///
  /// In en, this message translates to:
  /// **'No containers'**
  String get dockerNoContainers;

  /// No description provided for @bandixCardNote.
  ///
  /// In en, this message translates to:
  /// **'WAN rates; policy = whitelist / limit / quota'**
  String get bandixCardNote;

  /// No description provided for @cellularRegistered.
  ///
  /// In en, this message translates to:
  /// **'Registered'**
  String get cellularRegistered;

  /// No description provided for @cellularNotRegistered.
  ///
  /// In en, this message translates to:
  /// **'Not registered'**
  String get cellularNotRegistered;

  /// No description provided for @cellularRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get cellularRate;

  /// No description provided for @cellularCumulative.
  ///
  /// In en, this message translates to:
  /// **'Module total'**
  String get cellularCumulative;

  /// No description provided for @cellularTrafficNote.
  ///
  /// In en, this message translates to:
  /// **'From modem counters, not an operator bill.'**
  String get cellularTrafficNote;

  /// No description provided for @heroUptime.
  ///
  /// In en, this message translates to:
  /// **'Uptime'**
  String get heroUptime;

  /// No description provided for @heroUplink.
  ///
  /// In en, this message translates to:
  /// **'Uplink'**
  String get heroUplink;

  /// No description provided for @heroCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get heroCollected;

  /// No description provided for @networkOnline.
  ///
  /// In en, this message translates to:
  /// **'online'**
  String get networkOnline;

  /// No description provided for @networkOffline.
  ///
  /// In en, this message translates to:
  /// **'offline'**
  String get networkOffline;

  /// No description provided for @networkCaption.
  ///
  /// In en, this message translates to:
  /// **'Download (blue) / Upload (grey) — last 2 minutes'**
  String get networkCaption;

  /// No description provided for @processesLabel.
  ///
  /// In en, this message translates to:
  /// **'Processes'**
  String get processesLabel;

  /// No description provided for @appearancePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get appearancePreview;

  /// No description provided for @appearanceMode.
  ///
  /// In en, this message translates to:
  /// **'Appearance mode'**
  String get appearanceMode;

  /// No description provided for @appearanceModeHint.
  ///
  /// In en, this message translates to:
  /// **'Follows the system on first use; the local choice takes precedence.'**
  String get appearanceModeHint;

  /// No description provided for @appearanceMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get appearanceMaterial;

  /// No description provided for @appearanceOpacity.
  ///
  /// In en, this message translates to:
  /// **'Interface opacity'**
  String get appearanceOpacity;

  /// No description provided for @appearanceOpacityHint.
  ///
  /// In en, this message translates to:
  /// **'50–100%; applies to panels, top bar and tab bar; below 100% enables backdrop blur.'**
  String get appearanceOpacityHint;

  /// No description provided for @appearanceBlur.
  ///
  /// In en, this message translates to:
  /// **'Blur strength'**
  String get appearanceBlur;

  /// No description provided for @appearanceBlurHint.
  ///
  /// In en, this message translates to:
  /// **'0–40px; applies to chrome and translucent panels; 0 = off.'**
  String get appearanceBlurHint;

  /// No description provided for @appearanceWallpaper.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper'**
  String get appearanceWallpaper;

  /// No description provided for @appearanceWallpaperHint.
  ///
  /// In en, this message translates to:
  /// **'Single image ≤1920px / JPEG / ≤2MB; removing falls back to noise; never uploaded.'**
  String get appearanceWallpaperHint;

  /// No description provided for @appearanceWallpaperEmpty.
  ///
  /// In en, this message translates to:
  /// **'No wallpaper'**
  String get appearanceWallpaperEmpty;

  /// No description provided for @appearanceDefaultNoise.
  ///
  /// In en, this message translates to:
  /// **'Default quartz noise'**
  String get appearanceDefaultNoise;

  /// No description provided for @appearanceChangeWallpaper.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get appearanceChangeWallpaper;

  /// No description provided for @appearanceChooseWallpaper.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get appearanceChooseWallpaper;

  /// No description provided for @appearanceRemoveWallpaper.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get appearanceRemoveWallpaper;

  /// No description provided for @appearanceReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get appearanceReset;

  /// No description provided for @appearanceResetDone.
  ///
  /// In en, this message translates to:
  /// **'Appearance reset to defaults'**
  String get appearanceResetDone;

  /// No description provided for @appearanceLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'App appearance affects this device only; it never writes /etc/config/quartz on the router.'**
  String get appearanceLocalOnly;

  /// No description provided for @appearanceWallpaperFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save wallpaper: {detail}'**
  String appearanceWallpaperFailed(Object detail);

  /// No description provided for @appearanceWallpaperTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Image exceeds 2 MB. Choose a smaller image.'**
  String get appearanceWallpaperTooLarge;

  /// No description provided for @appearanceLocal.
  ///
  /// In en, this message translates to:
  /// **'On device'**
  String get appearanceLocal;

  /// No description provided for @configSessionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Configuration session unavailable. Sign in to the router again to enable configuration.'**
  String get configSessionUnavailable;

  /// No description provided for @configSessionExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Configuration session expired'**
  String get configSessionExpiredTitle;

  /// No description provided for @configSessionExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the router admin password to revalidate. Pairing and the app token are kept.'**
  String get configSessionExpiredBody;

  /// No description provided for @configSessionReauth.
  ///
  /// In en, this message translates to:
  /// **'Revalidate'**
  String get configSessionReauth;

  /// No description provided for @configSessionReauthed.
  ///
  /// In en, this message translates to:
  /// **'Configuration session restored'**
  String get configSessionReauthed;

  /// No description provided for @configSessionLabel.
  ///
  /// In en, this message translates to:
  /// **'Configuration session'**
  String get configSessionLabel;

  /// No description provided for @configSessionManage.
  ///
  /// In en, this message translates to:
  /// **'Check status and revalidate'**
  String get configSessionManage;

  /// No description provided for @configSessionValid.
  ///
  /// In en, this message translates to:
  /// **'Configuration session is valid'**
  String get configSessionValid;

  /// No description provided for @configSessionUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This firmware does not support session checks'**
  String get configSessionUnsupported;

  /// No description provided for @configForbidden.
  ///
  /// In en, this message translates to:
  /// **'This setting is not exposed.'**
  String get configForbidden;

  /// No description provided for @configBadValue.
  ///
  /// In en, this message translates to:
  /// **'Invalid value: {detail}'**
  String configBadValue(String detail);

  /// No description provided for @configApplyFailed.
  ///
  /// In en, this message translates to:
  /// **'Apply failed: {detail}'**
  String configApplyFailed(String detail);

  /// No description provided for @configWebPending.
  ///
  /// In en, this message translates to:
  /// **'The web UI has unconfirmed changes. Confirm or roll them back there first.'**
  String get configWebPending;

  /// No description provided for @configNoChanges.
  ///
  /// In en, this message translates to:
  /// **'No changes to save.'**
  String get configNoChanges;

  /// No description provided for @configDirtyChip.
  ///
  /// In en, this message translates to:
  /// **'Unsaved'**
  String get configDirtyChip;

  /// No description provided for @configReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review changes'**
  String get configReviewTitle;

  /// No description provided for @configReviewBody.
  ///
  /// In en, this message translates to:
  /// **'These fields will be written to the router.'**
  String get configReviewBody;

  /// No description provided for @configReviewApply.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get configReviewApply;

  /// No description provided for @configSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get configSaving;

  /// No description provided for @configSheetHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm within 90 seconds after saving, otherwise changes auto-rollback.'**
  String get configSheetHint;

  /// No description provided for @configUnset.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get configUnset;

  /// No description provided for @configChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get configChoose;

  /// No description provided for @configSensitiveHint.
  ///
  /// In en, this message translates to:
  /// **'Set; leave blank to keep'**
  String get configSensitiveHint;

  /// No description provided for @configSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved and confirmed.'**
  String get configSaved;

  /// No description provided for @configRollbackDone.
  ///
  /// In en, this message translates to:
  /// **'Rolled back.'**
  String get configRollbackDone;

  /// No description provided for @configAutoRolledBack.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed; rolled back automatically.'**
  String get configAutoRolledBack;

  /// No description provided for @configDangerTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm changes'**
  String get configDangerTitle;

  /// No description provided for @configDangerBody.
  ///
  /// In en, this message translates to:
  /// **'This change may interrupt this device\'s connection to the router; unconfirmed changes roll back after 90 seconds.'**
  String get configDangerBody;

  /// No description provided for @configApplyTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm changes'**
  String get configApplyTitle;

  /// No description provided for @configApplyCountdown.
  ///
  /// In en, this message translates to:
  /// **'Auto rollback in {sec}s'**
  String configApplyCountdown(int sec);

  /// No description provided for @configApplyBody.
  ///
  /// In en, this message translates to:
  /// **'If you changed IP or wireless settings, this device may disconnect; the router will roll back automatically when the countdown ends.'**
  String get configApplyBody;

  /// No description provided for @configRollbackNow.
  ///
  /// In en, this message translates to:
  /// **'Roll back now'**
  String get configRollbackNow;

  /// No description provided for @configKeepChanges.
  ///
  /// In en, this message translates to:
  /// **'Keep changes'**
  String get configKeepChanges;

  /// No description provided for @configLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load configuration'**
  String get configLoadFailedTitle;

  /// No description provided for @configSectionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This configuration section is unavailable.'**
  String get configSectionUnavailable;

  /// No description provided for @ipv6Label.
  ///
  /// In en, this message translates to:
  /// **'IPv6'**
  String get ipv6Label;

  /// No description provided for @systemGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get systemGeneral;

  /// No description provided for @systemHostname.
  ///
  /// In en, this message translates to:
  /// **'Hostname'**
  String get systemHostname;

  /// No description provided for @systemDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get systemDescription;

  /// No description provided for @systemTimezone.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get systemTimezone;

  /// No description provided for @systemTimezoneHint.
  ///
  /// In en, this message translates to:
  /// **'Times are interpreted by the router using the selected zone.'**
  String get systemTimezoneHint;

  /// No description provided for @systemTimezonePicker.
  ///
  /// In en, this message translates to:
  /// **'Choose time zone'**
  String get systemTimezonePicker;

  /// No description provided for @systemTimezoneSearch.
  ///
  /// In en, this message translates to:
  /// **'Search time zones'**
  String get systemTimezoneSearch;

  /// No description provided for @systemLogging.
  ///
  /// In en, this message translates to:
  /// **'Logging'**
  String get systemLogging;

  /// No description provided for @systemLogSize.
  ///
  /// In en, this message translates to:
  /// **'Log size (KB)'**
  String get systemLogSize;

  /// No description provided for @systemLogProto.
  ///
  /// In en, this message translates to:
  /// **'Log protocol'**
  String get systemLogProto;

  /// No description provided for @systemLogIp.
  ///
  /// In en, this message translates to:
  /// **'Remote log server'**
  String get systemLogIp;

  /// No description provided for @systemLogIpHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to disable remote logging'**
  String get systemLogIpHint;

  /// No description provided for @systemLogPort.
  ///
  /// In en, this message translates to:
  /// **'Remote log port'**
  String get systemLogPort;

  /// No description provided for @systemAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get systemAdvanced;

  /// No description provided for @systemConsoleLogLevel.
  ///
  /// In en, this message translates to:
  /// **'Console log level'**
  String get systemConsoleLogLevel;

  /// No description provided for @systemCronLogLevel.
  ///
  /// In en, this message translates to:
  /// **'Cron log level'**
  String get systemCronLogLevel;

  /// No description provided for @systemTtyLogin.
  ///
  /// In en, this message translates to:
  /// **'Serial console login'**
  String get systemTtyLogin;

  /// No description provided for @initSearch.
  ///
  /// In en, this message translates to:
  /// **'Search services'**
  String get initSearch;

  /// No description provided for @initEmpty.
  ///
  /// In en, this message translates to:
  /// **'No startup services found.'**
  String get initEmpty;

  /// No description provided for @initIndex.
  ///
  /// In en, this message translates to:
  /// **'Start order {n}'**
  String initIndex(int n);

  /// No description provided for @initStopIndex.
  ///
  /// In en, this message translates to:
  /// **'Stop order {n}'**
  String initStopIndex(int n);

  /// No description provided for @initEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get initEnabled;

  /// No description provided for @initDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get initDisabled;

  /// No description provided for @initEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get initEnable;

  /// No description provided for @initDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get initDisable;

  /// No description provided for @initStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get initStart;

  /// No description provided for @initStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get initStop;

  /// No description provided for @initRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get initRestart;

  /// No description provided for @initActionDone.
  ///
  /// In en, this message translates to:
  /// **'{action} done: {name}'**
  String initActionDone(String action, String name);

  /// No description provided for @initToggleWarning.
  ///
  /// In en, this message translates to:
  /// **'If disabled, this service will not start automatically on next boot.'**
  String get initToggleWarning;

  /// No description provided for @initStopWarning.
  ///
  /// In en, this message translates to:
  /// **'Stopping or restarting this service may interrupt router functions or this device\'s connection.'**
  String get initStopWarning;

  /// No description provided for @interfaceProto.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get interfaceProto;

  /// No description provided for @interfaceDevice.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get interfaceDevice;

  /// No description provided for @interfaceDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get interfaceDisabled;

  /// No description provided for @interfaceAuto.
  ///
  /// In en, this message translates to:
  /// **'Enable on boot'**
  String get interfaceAuto;

  /// No description provided for @interfaceIpaddr.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get interfaceIpaddr;

  /// No description provided for @interfaceNetmask.
  ///
  /// In en, this message translates to:
  /// **'Netmask'**
  String get interfaceNetmask;

  /// No description provided for @interfaceGateway.
  ///
  /// In en, this message translates to:
  /// **'Gateway'**
  String get interfaceGateway;

  /// No description provided for @interfaceDns.
  ///
  /// In en, this message translates to:
  /// **'DNS servers'**
  String get interfaceDns;

  /// No description provided for @interfaceDnsHint.
  ///
  /// In en, this message translates to:
  /// **'Separate multiple addresses with spaces'**
  String get interfaceDnsHint;

  /// No description provided for @interfaceIp6addr.
  ///
  /// In en, this message translates to:
  /// **'IPv6 address'**
  String get interfaceIp6addr;

  /// No description provided for @interfaceIp6Hint.
  ///
  /// In en, this message translates to:
  /// **'May be left blank'**
  String get interfaceIp6Hint;

  /// No description provided for @interfaceIp6assign.
  ///
  /// In en, this message translates to:
  /// **'IPv6 prefix size'**
  String get interfaceIp6assign;

  /// No description provided for @interfaceUsername.
  ///
  /// In en, this message translates to:
  /// **'PPPoE username'**
  String get interfaceUsername;

  /// No description provided for @interfacePassword.
  ///
  /// In en, this message translates to:
  /// **'PPPoE password'**
  String get interfacePassword;

  /// No description provided for @interfaceStatic.
  ///
  /// In en, this message translates to:
  /// **'Static address'**
  String get interfaceStatic;

  /// No description provided for @interfaceDhcpClient.
  ///
  /// In en, this message translates to:
  /// **'DHCP client'**
  String get interfaceDhcpClient;

  /// No description provided for @interfaceNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get interfaceNone;

  /// No description provided for @interfacePppoe.
  ///
  /// In en, this message translates to:
  /// **'PPPoE'**
  String get interfacePppoe;

  /// No description provided for @wirelessEmpty.
  ///
  /// In en, this message translates to:
  /// **'No wireless radios detected (or wireless is disabled).'**
  String get wirelessEmpty;

  /// No description provided for @wirelessIface.
  ///
  /// In en, this message translates to:
  /// **'Wireless interface'**
  String get wirelessIface;

  /// No description provided for @wirelessDevice.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get wirelessDevice;

  /// No description provided for @wirelessMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get wirelessMode;

  /// No description provided for @wirelessEncryption.
  ///
  /// In en, this message translates to:
  /// **'Encryption'**
  String get wirelessEncryption;

  /// No description provided for @wirelessBand.
  ///
  /// In en, this message translates to:
  /// **'Band'**
  String get wirelessBand;

  /// No description provided for @wirelessChannel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get wirelessChannel;

  /// No description provided for @wirelessSsid.
  ///
  /// In en, this message translates to:
  /// **'SSID'**
  String get wirelessSsid;

  /// No description provided for @wirelessKey.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get wirelessKey;

  /// No description provided for @wirelessNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get wirelessNetwork;

  /// No description provided for @wirelessHidden.
  ///
  /// In en, this message translates to:
  /// **'Hide SSID'**
  String get wirelessHidden;

  /// No description provided for @wirelessIsolate.
  ///
  /// In en, this message translates to:
  /// **'Client isolation'**
  String get wirelessIsolate;

  /// No description provided for @wirelessWmm.
  ///
  /// In en, this message translates to:
  /// **'WMM'**
  String get wirelessWmm;

  /// No description provided for @wirelessHtmode.
  ///
  /// In en, this message translates to:
  /// **'HT mode'**
  String get wirelessHtmode;

  /// No description provided for @wirelessTxpower.
  ///
  /// In en, this message translates to:
  /// **'TX power (dBm)'**
  String get wirelessTxpower;

  /// No description provided for @wirelessCountry.
  ///
  /// In en, this message translates to:
  /// **'Country code'**
  String get wirelessCountry;

  /// No description provided for @wirelessCellDensity.
  ///
  /// In en, this message translates to:
  /// **'Cell density'**
  String get wirelessCellDensity;

  /// No description provided for @wirelessDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance (m)'**
  String get wirelessDistance;

  /// No description provided for @dhcpEmpty.
  ///
  /// In en, this message translates to:
  /// **'No DHCP configuration found.'**
  String get dhcpEmpty;

  /// No description provided for @dhcpDnsmasq.
  ///
  /// In en, this message translates to:
  /// **'DNS & DHCP (dnsmasq)'**
  String get dhcpDnsmasq;

  /// No description provided for @dhcpServer.
  ///
  /// In en, this message translates to:
  /// **'DHCP server'**
  String get dhcpServer;

  /// No description provided for @dhcpServerHint.
  ///
  /// In en, this message translates to:
  /// **'Address pool and leases'**
  String get dhcpServerHint;

  /// No description provided for @dhcpDomain.
  ///
  /// In en, this message translates to:
  /// **'Domain'**
  String get dhcpDomain;

  /// No description provided for @dhcpLocal.
  ///
  /// In en, this message translates to:
  /// **'Local domain'**
  String get dhcpLocal;

  /// No description provided for @dhcpDomainNeeded.
  ///
  /// In en, this message translates to:
  /// **'Domain required'**
  String get dhcpDomainNeeded;

  /// No description provided for @dhcpBogusPriv.
  ///
  /// In en, this message translates to:
  /// **'Filter private domains'**
  String get dhcpBogusPriv;

  /// No description provided for @dhcpAuthoritative.
  ///
  /// In en, this message translates to:
  /// **'Authoritative'**
  String get dhcpAuthoritative;

  /// No description provided for @dhcpLocalService.
  ///
  /// In en, this message translates to:
  /// **'Local service only'**
  String get dhcpLocalService;

  /// No description provided for @dhcpRebindProtection.
  ///
  /// In en, this message translates to:
  /// **'Rebind protection'**
  String get dhcpRebindProtection;

  /// No description provided for @dhcpExpandHosts.
  ///
  /// In en, this message translates to:
  /// **'Expand hosts'**
  String get dhcpExpandHosts;

  /// No description provided for @dhcpCacheSize.
  ///
  /// In en, this message translates to:
  /// **'Cache size'**
  String get dhcpCacheSize;

  /// No description provided for @dhcpLogQueries.
  ///
  /// In en, this message translates to:
  /// **'Log queries'**
  String get dhcpLogQueries;

  /// No description provided for @dhcpStart.
  ///
  /// In en, this message translates to:
  /// **'Start address (last octet)'**
  String get dhcpStart;

  /// No description provided for @dhcpLimit.
  ///
  /// In en, this message translates to:
  /// **'Pool size'**
  String get dhcpLimit;

  /// No description provided for @dhcpLeasetime.
  ///
  /// In en, this message translates to:
  /// **'Lease time'**
  String get dhcpLeasetime;

  /// No description provided for @dhcpIgnore.
  ///
  /// In en, this message translates to:
  /// **'Disable DHCP'**
  String get dhcpIgnore;

  /// No description provided for @dhcpDynamicDhcp.
  ///
  /// In en, this message translates to:
  /// **'Dynamic DHCP'**
  String get dhcpDynamicDhcp;

  /// No description provided for @dhcpForce.
  ///
  /// In en, this message translates to:
  /// **'Force'**
  String get dhcpForce;

  /// No description provided for @dhcpRa.
  ///
  /// In en, this message translates to:
  /// **'IPv6 RA'**
  String get dhcpRa;

  /// No description provided for @dhcpRaManagement.
  ///
  /// In en, this message translates to:
  /// **'RA management'**
  String get dhcpRaManagement;

  /// No description provided for @dhcpDhcpv6.
  ///
  /// In en, this message translates to:
  /// **'DHCPv6'**
  String get dhcpDhcpv6;

  /// No description provided for @dhcpMaster.
  ///
  /// In en, this message translates to:
  /// **'Master'**
  String get dhcpMaster;

  /// No description provided for @dhcpDnsService.
  ///
  /// In en, this message translates to:
  /// **'Advertise DNS'**
  String get dhcpDnsService;

  /// No description provided for @dhcpStaticLeases.
  ///
  /// In en, this message translates to:
  /// **'Static leases'**
  String get dhcpStaticLeases;

  /// No description provided for @dhcpAddLease.
  ///
  /// In en, this message translates to:
  /// **'Add static lease'**
  String get dhcpAddLease;

  /// No description provided for @dhcpLeaseName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get dhcpLeaseName;

  /// No description provided for @dhcpLeaseMac.
  ///
  /// In en, this message translates to:
  /// **'MAC address'**
  String get dhcpLeaseMac;

  /// No description provided for @dhcpLeaseIp.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get dhcpLeaseIp;

  /// No description provided for @dhcpNoLeases.
  ///
  /// In en, this message translates to:
  /// **'No static leases'**
  String get dhcpNoLeases;

  /// No description provided for @dhcpDeleteLease.
  ///
  /// In en, this message translates to:
  /// **'Delete static lease'**
  String get dhcpDeleteLease;

  /// No description provided for @dhcpDeleteLeaseBody.
  ///
  /// In en, this message translates to:
  /// **'After deletion, DHCP will assign a dynamic address.'**
  String get dhcpDeleteLeaseBody;

  /// No description provided for @dhcpLeaseHint.
  ///
  /// In en, this message translates to:
  /// **'Name/static IP may be left blank; MAC is required.'**
  String get dhcpLeaseHint;

  /// No description provided for @dhcpLeaseInvalidMac.
  ///
  /// In en, this message translates to:
  /// **'Invalid MAC address'**
  String get dhcpLeaseInvalidMac;

  /// No description provided for @routesStatic.
  ///
  /// In en, this message translates to:
  /// **'Static routes'**
  String get routesStatic;

  /// No description provided for @routesRules.
  ///
  /// In en, this message translates to:
  /// **'Routing rules'**
  String get routesRules;

  /// No description provided for @routesAddRoute.
  ///
  /// In en, this message translates to:
  /// **'Add static route'**
  String get routesAddRoute;

  /// No description provided for @routesAddRule.
  ///
  /// In en, this message translates to:
  /// **'Add routing rule'**
  String get routesAddRule;

  /// No description provided for @routesTarget.
  ///
  /// In en, this message translates to:
  /// **'Target network'**
  String get routesTarget;

  /// No description provided for @routesNetmask.
  ///
  /// In en, this message translates to:
  /// **'Netmask'**
  String get routesNetmask;

  /// No description provided for @routesGateway.
  ///
  /// In en, this message translates to:
  /// **'Gateway'**
  String get routesGateway;

  /// No description provided for @routesInterface.
  ///
  /// In en, this message translates to:
  /// **'Interface'**
  String get routesInterface;

  /// No description provided for @routesMetric.
  ///
  /// In en, this message translates to:
  /// **'Metric'**
  String get routesMetric;

  /// No description provided for @routesRuleIn.
  ///
  /// In en, this message translates to:
  /// **'In interface'**
  String get routesRuleIn;

  /// No description provided for @routesRuleSrc.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get routesRuleSrc;

  /// No description provided for @routesRuleDest.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get routesRuleDest;

  /// No description provided for @routesRuleLookup.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get routesRuleLookup;

  /// No description provided for @routesRulePriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get routesRulePriority;

  /// No description provided for @routesNone.
  ///
  /// In en, this message translates to:
  /// **'No entries'**
  String get routesNone;

  /// No description provided for @routesDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get routesDelete;

  /// No description provided for @routesDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Takes effect immediately; you can roll back from the 90s confirmation bar.'**
  String get routesDeleteBody;

  /// No description provided for @routesHint.
  ///
  /// In en, this message translates to:
  /// **'Static routes/rules apply immediately; use the 90s confirmation bar to roll back.'**
  String get routesHint;

  /// No description provided for @routesRequiredField.
  ///
  /// In en, this message translates to:
  /// **'{field} is required'**
  String routesRequiredField(String field);

  /// No description provided for @serviceDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get serviceDisabled;

  /// No description provided for @rsrpExcellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get rsrpExcellent;

  /// No description provided for @rsrpGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get rsrpGood;

  /// No description provided for @rsrpFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get rsrpFair;

  /// No description provided for @rsrpWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get rsrpWeak;

  /// No description provided for @rsrpPoor.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get rsrpPoor;

  /// No description provided for @rsrpNoSignal.
  ///
  /// In en, this message translates to:
  /// **'No signal'**
  String get rsrpNoSignal;

  /// No description provided for @cellularRebooting.
  ///
  /// In en, this message translates to:
  /// **'Rebooting modem; waiting for USB re-enumeration (about 45 seconds)…'**
  String get cellularRebooting;

  /// No description provided for @cellularRebootingHard.
  ///
  /// In en, this message translates to:
  /// **'Rebooting modem; waiting for recovery (about 1 minute)…'**
  String get cellularRebootingHard;

  /// No description provided for @cellularRebootRecovered.
  ///
  /// In en, this message translates to:
  /// **'Modem recovered'**
  String get cellularRebootRecovered;

  /// No description provided for @cellularRebootTimeout.
  ///
  /// In en, this message translates to:
  /// **'Timed out waiting for the modem; check its state.'**
  String get cellularRebootTimeout;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @appUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'App Update'**
  String get appUpdateTitle;

  /// No description provided for @appUpdateVersionTitle.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get appUpdateVersionTitle;

  /// No description provided for @appUpdateCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current version'**
  String get appUpdateCurrent;

  /// No description provided for @appUpdateLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest version'**
  String get appUpdateLatest;

  /// No description provided for @appUpdatePublished.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get appUpdatePublished;

  /// No description provided for @appUpdateSize.
  ///
  /// In en, this message translates to:
  /// **'APK size'**
  String get appUpdateSize;

  /// No description provided for @appUpdateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get appUpdateCheck;

  /// No description provided for @appUpdateOpenGithub.
  ///
  /// In en, this message translates to:
  /// **'Open on GitHub'**
  String get appUpdateOpenGithub;

  /// No description provided for @appUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'New version'**
  String get appUpdateAvailable;

  /// No description provided for @appUpdateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get appUpdateUpToDate;

  /// No description provided for @appUpdateAheadShort.
  ///
  /// In en, this message translates to:
  /// **'Local build is newer'**
  String get appUpdateAheadShort;

  /// No description provided for @appUpdateAheadBody.
  ///
  /// In en, this message translates to:
  /// **'The installed build is newer than the latest GitHub Release (development or prerelease build).'**
  String get appUpdateAheadBody;

  /// No description provided for @appUpdateCachedTitle.
  ///
  /// In en, this message translates to:
  /// **'Cached result'**
  String get appUpdateCachedTitle;

  /// No description provided for @appUpdateCachedBody.
  ///
  /// In en, this message translates to:
  /// **'GitHub is unreachable; showing the last cached check.'**
  String get appUpdateCachedBody;

  /// No description provided for @appUpdateNotes.
  ///
  /// In en, this message translates to:
  /// **'Release notes'**
  String get appUpdateNotes;

  /// No description provided for @appUpdateNoAssetTitle.
  ///
  /// In en, this message translates to:
  /// **'No APK for this device'**
  String get appUpdateNoAssetTitle;

  /// No description provided for @appUpdatePermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow installing unknown apps'**
  String get appUpdatePermissionTitle;

  /// No description provided for @appUpdatePermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Android requires permission for QuartzWrt to install the update APK. Enable it in system settings, then try again.'**
  String get appUpdatePermissionBody;

  /// No description provided for @appUpdateOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open system settings'**
  String get appUpdateOpenSettings;

  /// No description provided for @appUpdateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download and install'**
  String get appUpdateDownload;

  /// No description provided for @appUpdateInstallAgain.
  ///
  /// In en, this message translates to:
  /// **'Install downloaded update'**
  String get appUpdateInstallAgain;

  /// No description provided for @appUpdateDownloadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading update'**
  String get appUpdateDownloadingTitle;

  /// No description provided for @appUpdateInstalling.
  ///
  /// In en, this message translates to:
  /// **'Opening the system installer…'**
  String get appUpdateInstalling;

  /// No description provided for @appUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get appUpdateFailed;

  /// No description provided for @appUpdateAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced settings'**
  String get appUpdateAdvanced;

  /// No description provided for @appUpdateAdvancedHint.
  ///
  /// In en, this message translates to:
  /// **'GitHub\'s unauthenticated API is rate-limited; check results are cached for 6 hours. A mirror prefix can be used in restricted networks.'**
  String get appUpdateAdvancedHint;

  /// No description provided for @appUpdateApiBase.
  ///
  /// In en, this message translates to:
  /// **'GitHub API base'**
  String get appUpdateApiBase;

  /// No description provided for @appUpdateMirror.
  ///
  /// In en, this message translates to:
  /// **'Download mirror prefix (optional)'**
  String get appUpdateMirror;

  /// No description provided for @appUpdateSave.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get appUpdateSave;

  /// No description provided for @appUpdateSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved.'**
  String get appUpdateSaved;

  /// No description provided for @appUpdateSubtitleUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get appUpdateSubtitleUpToDate;

  /// No description provided for @appUpdateSubtitleAvailable.
  ///
  /// In en, this message translates to:
  /// **'New version {version}'**
  String appUpdateSubtitleAvailable(String version);

  /// No description provided for @appUpdateSubtitleChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get appUpdateSubtitleChecking;

  /// No description provided for @appUpdateSubtitleFailed.
  ///
  /// In en, this message translates to:
  /// **'Check failed'**
  String get appUpdateSubtitleFailed;

  /// No description provided for @updateErrRateLimited.
  ///
  /// In en, this message translates to:
  /// **'GitHub API rate limit reached. Try again later or configure a mirror.'**
  String get updateErrRateLimited;

  /// No description provided for @updateErrNetwork.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach GitHub. Check the network or configure a mirror.'**
  String get updateErrNetwork;

  /// No description provided for @updateErrNotFound.
  ///
  /// In en, this message translates to:
  /// **'No release was found on GitHub.'**
  String get updateErrNotFound;

  /// No description provided for @updateErrNoAsset.
  ///
  /// In en, this message translates to:
  /// **'This release has no APK for the device architecture.'**
  String get updateErrNoAsset;

  /// No description provided for @updateErrSha.
  ///
  /// In en, this message translates to:
  /// **'The downloaded APK failed the SHA-256 check.'**
  String get updateErrSha;

  /// No description provided for @updateErrSignature.
  ///
  /// In en, this message translates to:
  /// **'The downloaded APK signature does not match the installed app. Installation refused.'**
  String get updateErrSignature;

  /// No description provided for @updateErrDownload.
  ///
  /// In en, this message translates to:
  /// **'Download failed. Check the network and try again.'**
  String get updateErrDownload;

  /// No description provided for @updateErrCancelled.
  ///
  /// In en, this message translates to:
  /// **'Download cancelled.'**
  String get updateErrCancelled;

  /// No description provided for @updateErrInstall.
  ///
  /// In en, this message translates to:
  /// **'Unable to open the system installer.'**
  String get updateErrInstall;

  /// No description provided for @fwUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Firmware update'**
  String get fwUpdateTitle;

  /// No description provided for @fwUpdateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check firmware update'**
  String get fwUpdateCheck;

  /// No description provided for @fwUpdateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get fwUpdateChecking;

  /// No description provided for @fwUpdateCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current firmware'**
  String get fwUpdateCurrent;

  /// No description provided for @fwUpdateLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest firmware'**
  String get fwUpdateLatest;

  /// No description provided for @fwUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Firmware update available'**
  String get fwUpdateAvailable;

  /// No description provided for @fwUpdateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get fwUpdateUpToDate;

  /// No description provided for @fwUpdateAheadShort.
  ///
  /// In en, this message translates to:
  /// **'Local firmware is newer'**
  String get fwUpdateAheadShort;

  /// No description provided for @fwUpdateDevShort.
  ///
  /// In en, this message translates to:
  /// **'Development build'**
  String get fwUpdateDevShort;

  /// No description provided for @fwUpdateOpenLuci.
  ///
  /// In en, this message translates to:
  /// **'Open router update page'**
  String get fwUpdateOpenLuci;

  /// No description provided for @fwUpdateGuide.
  ///
  /// In en, this message translates to:
  /// **'Firmware upgrades run in LuCI → System → QuartzWrt Update, using the signed OTA source.'**
  String get fwUpdateGuide;

  /// No description provided for @fwUpdateHint.
  ///
  /// In en, this message translates to:
  /// **'Check GitHub for the latest QuartzWrt firmware release.'**
  String get fwUpdateHint;

  /// No description provided for @fwUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Firmware update check failed'**
  String get fwUpdateFailed;

  /// No description provided for @fwUpdateUrlCopied.
  ///
  /// In en, this message translates to:
  /// **'URL copied.'**
  String get fwUpdateUrlCopied;

  /// No description provided for @wifiSummaryCount.
  ///
  /// In en, this message translates to:
  /// **'{radios} radios · {ssids} networks'**
  String wifiSummaryCount(int radios, int ssids);

  /// No description provided for @wifiSummaryHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a radio to view or edit it. Changes are reviewed first and can be rolled back within 90 seconds after applying.'**
  String get wifiSummaryHint;

  /// No description provided for @wifiRadiosSection.
  ///
  /// In en, this message translates to:
  /// **'Radios'**
  String get wifiRadiosSection;

  /// No description provided for @wifiConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Channel conflict detected'**
  String get wifiConflictTitle;

  /// No description provided for @wifiConflictBody.
  ///
  /// In en, this message translates to:
  /// **'Two radios on the same band use the same channel ({detail}), which may interfere with each other. Pick a different channel or Auto.'**
  String wifiConflictBody(String detail);

  /// No description provided for @wifiConflictWith.
  ///
  /// In en, this message translates to:
  /// **'Same channel as {other}'**
  String wifiConflictWith(String other);

  /// No description provided for @wifiDisabledTag.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get wifiDisabledTag;

  /// No description provided for @wifiNoIfaces.
  ///
  /// In en, this message translates to:
  /// **'No network on this radio yet.'**
  String get wifiNoIfaces;

  /// No description provided for @wifiChannelAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get wifiChannelAuto;

  /// No description provided for @wifiWidthTitle.
  ///
  /// In en, this message translates to:
  /// **'Channel width'**
  String get wifiWidthTitle;

  /// No description provided for @wifiWidthValue.
  ///
  /// In en, this message translates to:
  /// **'{mhz} MHz'**
  String wifiWidthValue(String mhz);

  /// No description provided for @wifiDfsNote.
  ///
  /// In en, this message translates to:
  /// **'DFS channel (52–144): radar detection may force a channel switch and cause a brief wait.'**
  String get wifiDfsNote;

  /// No description provided for @wifiRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get wifiRecommended;

  /// No description provided for @wifiAdvancedOptions.
  ///
  /// In en, this message translates to:
  /// **'Advanced options'**
  String get wifiAdvancedOptions;

  /// No description provided for @wifiAdvancedHint.
  ///
  /// In en, this message translates to:
  /// **'TX power, country/region, cell density and distance'**
  String get wifiAdvancedHint;

  /// No description provided for @wifiTxPower.
  ///
  /// In en, this message translates to:
  /// **'TX power'**
  String get wifiTxPower;

  /// No description provided for @wifiTxPowerAuto.
  ///
  /// In en, this message translates to:
  /// **'Not set (driver default)'**
  String get wifiTxPowerAuto;

  /// No description provided for @wifiTxPowerDbm.
  ///
  /// In en, this message translates to:
  /// **'{v} dBm'**
  String wifiTxPowerDbm(int v);

  /// No description provided for @wifiCountry.
  ///
  /// In en, this message translates to:
  /// **'Country / region'**
  String get wifiCountry;

  /// No description provided for @wifiCountryCN.
  ///
  /// In en, this message translates to:
  /// **'China (CN)'**
  String get wifiCountryCN;

  /// No description provided for @wifiCountryUS.
  ///
  /// In en, this message translates to:
  /// **'United States (US)'**
  String get wifiCountryUS;

  /// No description provided for @wifiCountryDE.
  ///
  /// In en, this message translates to:
  /// **'Germany (DE)'**
  String get wifiCountryDE;

  /// No description provided for @wifiCountryJP.
  ///
  /// In en, this message translates to:
  /// **'Japan (JP)'**
  String get wifiCountryJP;

  /// No description provided for @wifiCountryAU.
  ///
  /// In en, this message translates to:
  /// **'Australia (AU)'**
  String get wifiCountryAU;

  /// No description provided for @wifiCountryGB.
  ///
  /// In en, this message translates to:
  /// **'United Kingdom (GB)'**
  String get wifiCountryGB;

  /// No description provided for @wifiCellDensity.
  ///
  /// In en, this message translates to:
  /// **'Cell density'**
  String get wifiCellDensity;

  /// No description provided for @wifiDensityDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get wifiDensityDefault;

  /// No description provided for @wifiDensityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get wifiDensityLow;

  /// No description provided for @wifiDensityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get wifiDensityMedium;

  /// No description provided for @wifiDensityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get wifiDensityHigh;

  /// No description provided for @wifiDensityVeryHigh.
  ///
  /// In en, this message translates to:
  /// **'Very high'**
  String get wifiDensityVeryHigh;

  /// No description provided for @wifiDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance (m)'**
  String get wifiDistance;

  /// No description provided for @wifiDistanceHint.
  ///
  /// In en, this message translates to:
  /// **'Optional; only for long-range point-to-point links'**
  String get wifiDistanceHint;

  /// No description provided for @wifiDistanceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Distance must be an integer between 0 and 100000.'**
  String get wifiDistanceInvalid;

  /// No description provided for @wifiSaveCount.
  ///
  /// In en, this message translates to:
  /// **'Review {n} changes'**
  String wifiSaveCount(int n);

  /// No description provided for @wifiDisableWarning.
  ///
  /// In en, this message translates to:
  /// **'Turning this radio off disconnects every network on it. Changes roll back automatically unless confirmed within 90 seconds.'**
  String get wifiDisableWarning;

  /// No description provided for @wifiBasicSection.
  ///
  /// In en, this message translates to:
  /// **'Basic settings'**
  String get wifiBasicSection;

  /// No description provided for @wifiRadioEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enable this radio'**
  String get wifiRadioEnabled;

  /// No description provided for @wifiSsidSection.
  ///
  /// In en, this message translates to:
  /// **'Networks (SSID)'**
  String get wifiSsidSection;

  /// No description provided for @wifiSsidEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit network'**
  String get wifiSsidEditTitle;

  /// No description provided for @wifiSsidNameHint.
  ///
  /// In en, this message translates to:
  /// **'1–32 bytes; Chinese supported; no control characters'**
  String get wifiSsidNameHint;

  /// No description provided for @wifiSsidEmptyError.
  ///
  /// In en, this message translates to:
  /// **'Enter a network name.'**
  String get wifiSsidEmptyError;

  /// No description provided for @wifiSsidTooLongError.
  ///
  /// In en, this message translates to:
  /// **'Network name is too long (max 32 bytes in UTF-8; about 10 Chinese characters).'**
  String get wifiSsidTooLongError;

  /// No description provided for @wifiSsidControlError.
  ///
  /// In en, this message translates to:
  /// **'Network name cannot contain control characters.'**
  String get wifiSsidControlError;

  /// No description provided for @wifiSsidEdgeError.
  ///
  /// In en, this message translates to:
  /// **'Network name cannot start or end with spaces.'**
  String get wifiSsidEdgeError;

  /// No description provided for @wifiSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get wifiSecurity;

  /// No description provided for @wifiSecurityOpen.
  ///
  /// In en, this message translates to:
  /// **'Open (no encryption)'**
  String get wifiSecurityOpen;

  /// No description provided for @wifiSecurityPsk2.
  ///
  /// In en, this message translates to:
  /// **'WPA2 Personal (recommended)'**
  String get wifiSecurityPsk2;

  /// No description provided for @wifiSecuritySae.
  ///
  /// In en, this message translates to:
  /// **'WPA3 Personal (SAE)'**
  String get wifiSecuritySae;

  /// No description provided for @wifiSecuritySaeMixed.
  ///
  /// In en, this message translates to:
  /// **'WPA2/WPA3 Personal (recommended)'**
  String get wifiSecuritySaeMixed;

  /// No description provided for @wifiSecurityPskMixed.
  ///
  /// In en, this message translates to:
  /// **'WPA/WPA2 Mixed (legacy)'**
  String get wifiSecurityPskMixed;

  /// No description provided for @wifiSecurityPsk.
  ///
  /// In en, this message translates to:
  /// **'WPA Personal (legacy)'**
  String get wifiSecurityPsk;

  /// No description provided for @wifiOpenShort.
  ///
  /// In en, this message translates to:
  /// **'Unencrypted; anyone nearby can connect.'**
  String get wifiOpenShort;

  /// No description provided for @wifiKeyNewHint.
  ///
  /// In en, this message translates to:
  /// **'8–63 characters'**
  String get wifiKeyNewHint;

  /// No description provided for @wifiKeyRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Enter a password.'**
  String get wifiKeyRequiredError;

  /// No description provided for @wifiKeyLengthError.
  ///
  /// In en, this message translates to:
  /// **'Password must be 8–63 characters.'**
  String get wifiKeyLengthError;

  /// No description provided for @wifiOpenWarning.
  ///
  /// In en, this message translates to:
  /// **'An open network is unencrypted and anyone nearby can connect. Changes roll back automatically unless confirmed within 90 seconds.'**
  String get wifiOpenWarning;

  /// No description provided for @wifiIfaceDisabledWarning.
  ///
  /// In en, this message translates to:
  /// **'Disabling this network disconnects its clients. Changes roll back automatically unless confirmed within 90 seconds.'**
  String get wifiIfaceDisabledWarning;

  /// No description provided for @wifiSsidEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enable this network'**
  String get wifiSsidEnabled;

  /// No description provided for @wifiModeAp.
  ///
  /// In en, this message translates to:
  /// **'Access point (AP)'**
  String get wifiModeAp;

  /// No description provided for @wifiModeReadonlyHint.
  ///
  /// In en, this message translates to:
  /// **'Only regular access point mode is available here; use the web UI for STA/Mesh modes.'**
  String get wifiModeReadonlyHint;

  /// No description provided for @wifiSsidNotSet.
  ///
  /// In en, this message translates to:
  /// **'Unnamed network'**
  String get wifiSsidNotSet;

  /// No description provided for @pkgSafetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Safe updates'**
  String get pkgSafetyTitle;

  /// No description provided for @pkgSafeCount.
  ///
  /// In en, this message translates to:
  /// **'{n} apps and tools can be updated safely'**
  String pkgSafeCount(int n);

  /// No description provided for @pkgSystemHint.
  ///
  /// In en, this message translates to:
  /// **'{n} system components are best updated with firmware'**
  String pkgSystemHint(int n);

  /// No description provided for @pkgSafeMeta.
  ///
  /// In en, this message translates to:
  /// **'About {size} to download · {drivers} drivers/firmware confirmed separately · no system components'**
  String pkgSafeMeta(String size, int drivers);

  /// No description provided for @pkgUpgradeSafe.
  ///
  /// In en, this message translates to:
  /// **'Upgrade safe updates ({n})'**
  String pkgUpgradeSafe(int n);

  /// No description provided for @pkgUpgrading.
  ///
  /// In en, this message translates to:
  /// **'Upgrading…'**
  String get pkgUpgrading;

  /// No description provided for @pkgViewSystem.
  ///
  /// In en, this message translates to:
  /// **'View system components ({n})'**
  String pkgViewSystem(int n);

  /// No description provided for @pkgGroupApps.
  ///
  /// In en, this message translates to:
  /// **'Apps & tools ({n})'**
  String pkgGroupApps(int n);

  /// No description provided for @pkgGroupDrivers.
  ///
  /// In en, this message translates to:
  /// **'Drivers & firmware ({n})'**
  String pkgGroupDrivers(int n);

  /// No description provided for @pkgGroupSystem.
  ///
  /// In en, this message translates to:
  /// **'System components'**
  String get pkgGroupSystem;

  /// No description provided for @pkgSystemReadonlyBody.
  ///
  /// In en, this message translates to:
  /// **'{n} system components are tied to the current firmware. Online upgrades may disconnect the router; update them through firmware instead.'**
  String pkgSystemReadonlyBody(int n);

  /// No description provided for @pkgSystemSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'System components (read-only)'**
  String get pkgSystemSheetTitle;

  /// No description provided for @pkgSystemSheetHint.
  ///
  /// In en, this message translates to:
  /// **'System components are excluded from safe updates. Use firmware upgrade to update them.'**
  String get pkgSystemSheetHint;

  /// No description provided for @pkgGoFirmware.
  ///
  /// In en, this message translates to:
  /// **'Go to firmware upgrade'**
  String get pkgGoFirmware;

  /// No description provided for @pkgDriverWarning.
  ///
  /// In en, this message translates to:
  /// **'Driver and firmware updates may restart Wi-Fi or networking; confirm each one.'**
  String get pkgDriverWarning;

  /// No description provided for @pkgUpgradeDrivers.
  ///
  /// In en, this message translates to:
  /// **'Upgrade drivers & firmware ({n})'**
  String pkgUpgradeDrivers(int n);

  /// No description provided for @pkgDriverConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Upgrades {n} driver/firmware packages one by one. Wi-Fi or networking may briefly drop; do not power off.'**
  String pkgDriverConfirmBody(int n);

  /// No description provided for @pkgSafeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Upgrade safe updates?'**
  String get pkgSafeConfirmTitle;

  /// No description provided for @pkgSafeConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Upgrades {n} apps and tools one by one (about {size}); system components and drivers are excluded. The network may briefly drop; failed items can be retried. Do not power off.'**
  String pkgSafeConfirmBody(int n, String size);

  /// No description provided for @pkgJobTitle.
  ///
  /// In en, this message translates to:
  /// **'Upgrade task'**
  String get pkgJobTitle;

  /// No description provided for @pkgJobCurrent.
  ///
  /// In en, this message translates to:
  /// **'Updating {done}/{total} · {name}'**
  String pkgJobCurrent(int done, int total, String name);

  /// No description provided for @pkgJobDone.
  ///
  /// In en, this message translates to:
  /// **'Upgrade finished: {ok} succeeded · {fail} failed'**
  String pkgJobDone(int ok, int fail);

  /// No description provided for @pkgJobRetryFailed.
  ///
  /// In en, this message translates to:
  /// **'Retry failed items'**
  String get pkgJobRetryFailed;

  /// No description provided for @pkgJobClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get pkgJobClose;

  /// No description provided for @pkgDetailVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get pkgDetailVersion;

  /// No description provided for @pkgDetailRawVersion.
  ///
  /// In en, this message translates to:
  /// **'Full version string'**
  String get pkgDetailRawVersion;

  /// No description provided for @pkgDetailSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get pkgDetailSize;

  /// No description provided for @pkgDetailLicense.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get pkgDetailLicense;

  /// No description provided for @pkgDetailArch.
  ///
  /// In en, this message translates to:
  /// **'Architecture'**
  String get pkgDetailArch;

  /// No description provided for @pkgDetailOrigin.
  ///
  /// In en, this message translates to:
  /// **'Origin'**
  String get pkgDetailOrigin;

  /// No description provided for @pkgDetailDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get pkgDetailDescription;

  /// No description provided for @pkgDetailInstallNote.
  ///
  /// In en, this message translates to:
  /// **'Installing new packages is not available in this version; use the router web UI for now (upgrade/remove only here).'**
  String get pkgDetailInstallNote;

  /// No description provided for @cellularUsageTitle.
  ///
  /// In en, this message translates to:
  /// **'Data usage'**
  String get cellularUsageTitle;

  /// No description provided for @cellularUsageSetPlan.
  ///
  /// In en, this message translates to:
  /// **'Set plan'**
  String get cellularUsageSetPlan;

  /// No description provided for @cellularUsageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This modem does not report traffic statistics; no placeholder values are shown.'**
  String get cellularUsageUnavailable;

  /// No description provided for @cellularUsageNoPlan.
  ///
  /// In en, this message translates to:
  /// **'No plan limit set'**
  String get cellularUsageNoPlan;

  /// No description provided for @cellularUsageRemaining.
  ///
  /// In en, this message translates to:
  /// **'Estimated remaining {size} (calendar month)'**
  String cellularUsageRemaining(String size);

  /// No description provided for @cellularUsageAlert.
  ///
  /// In en, this message translates to:
  /// **'Reached the {pct}% reminder threshold'**
  String cellularUsageAlert(int pct);

  /// No description provided for @cellularUsageOver.
  ///
  /// In en, this message translates to:
  /// **'Plan limit exceeded (local estimate only)'**
  String get cellularUsageOver;

  /// No description provided for @cellularUsageNote.
  ///
  /// In en, this message translates to:
  /// **'Three ledgers: router/modem counter (not the carrier bill) · plan estimate (local, calendar month) · carrier bill (not synced).'**
  String get cellularUsageNote;

  /// No description provided for @cellularUsagePlanSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set data plan limit'**
  String get cellularUsagePlanSheetTitle;

  /// No description provided for @cellularUsagePlanDesc.
  ///
  /// In en, this message translates to:
  /// **'Stored on this phone only for local estimates and reminders; it does not replace the carrier bill.'**
  String get cellularUsagePlanDesc;

  /// No description provided for @cellularUsagePlanNone.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get cellularUsagePlanNone;

  /// No description provided for @cellularUsagePlanGB.
  ///
  /// In en, this message translates to:
  /// **'{gb} GB'**
  String cellularUsagePlanGB(int gb);

  /// No description provided for @cellularConnectedBands.
  ///
  /// In en, this message translates to:
  /// **'Connected bands'**
  String get cellularConnectedBands;

  /// No description provided for @cellularPinPukTitle.
  ///
  /// In en, this message translates to:
  /// **'PIN / PUK safety'**
  String get cellularPinPukTitle;

  /// No description provided for @cellularPinPukBody.
  ///
  /// In en, this message translates to:
  /// **'3 wrong PIN attempts require the PUK; 10 wrong PUK attempts permanently lock the SIM. The app never retries automatically — get the PUK from your carrier.'**
  String get cellularPinPukBody;

  /// No description provided for @cellularSmsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'SMS is handled locally; notifications hide message content; OTP detection does not persist messages.'**
  String get cellularSmsPrivacy;

  /// No description provided for @deviceFanMinInterlock.
  ///
  /// In en, this message translates to:
  /// **'Minimum speed interlock: start and max speed cannot be below 30 (prevents stall and overheating).'**
  String get deviceFanMinInterlock;

  /// No description provided for @deviceReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply device settings?'**
  String get deviceReviewTitle;

  /// No description provided for @deviceReadbackFailed.
  ///
  /// In en, this message translates to:
  /// **'Read-back did not match after writing; previous settings were restored.'**
  String get deviceReadbackFailed;

  /// No description provided for @diagnosticsCheckup.
  ///
  /// In en, this message translates to:
  /// **'Checkup'**
  String get diagnosticsCheckup;

  /// No description provided for @diagnosticsHealthResult.
  ///
  /// In en, this message translates to:
  /// **'Checkup results'**
  String get diagnosticsHealthResult;

  /// No description provided for @diagnosticsHealthRunning.
  ///
  /// In en, this message translates to:
  /// **'Running checkup…'**
  String get diagnosticsHealthRunning;

  /// No description provided for @diagnosticsHealthStart.
  ///
  /// In en, this message translates to:
  /// **'Start checkup'**
  String get diagnosticsHealthStart;

  /// No description provided for @diagnosticsHealthRerun.
  ///
  /// In en, this message translates to:
  /// **'Run again'**
  String get diagnosticsHealthRerun;

  /// No description provided for @diagnosticsHealthHint.
  ///
  /// In en, this message translates to:
  /// **'Checks gateway, DNS, IPv4/IPv6, Wi-Fi channel and system state; one failed item does not stop the rest.'**
  String get diagnosticsHealthHint;

  /// No description provided for @diagnosticsHealthOk.
  ///
  /// In en, this message translates to:
  /// **'Network looks good'**
  String get diagnosticsHealthOk;

  /// No description provided for @diagnosticsHealthAttention.
  ///
  /// In en, this message translates to:
  /// **'Network available · {n} item(s) need attention'**
  String diagnosticsHealthAttention(int n);

  /// No description provided for @diagnosticsCheckGateway.
  ///
  /// In en, this message translates to:
  /// **'LAN gateway'**
  String get diagnosticsCheckGateway;

  /// No description provided for @diagnosticsCheckDns.
  ///
  /// In en, this message translates to:
  /// **'DNS resolution'**
  String get diagnosticsCheckDns;

  /// No description provided for @diagnosticsCheckV4.
  ///
  /// In en, this message translates to:
  /// **'Internet IPv4'**
  String get diagnosticsCheckV4;

  /// No description provided for @diagnosticsCheckV6.
  ///
  /// In en, this message translates to:
  /// **'Internet IPv6'**
  String get diagnosticsCheckV6;

  /// No description provided for @diagnosticsCheckWifi.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi channels'**
  String get diagnosticsCheckWifi;

  /// No description provided for @diagnosticsCheckSystem.
  ///
  /// In en, this message translates to:
  /// **'System state'**
  String get diagnosticsCheckSystem;

  /// No description provided for @diagnosticsCheckTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get diagnosticsCheckTools;

  /// No description provided for @diagnosticsStatusOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get diagnosticsStatusOk;

  /// No description provided for @diagnosticsStatusWarn.
  ///
  /// In en, this message translates to:
  /// **'Notice'**
  String get diagnosticsStatusWarn;

  /// No description provided for @diagnosticsStatusErr.
  ///
  /// In en, this message translates to:
  /// **'Issue'**
  String get diagnosticsStatusErr;

  /// No description provided for @diagnosticsPingDetail.
  ///
  /// In en, this message translates to:
  /// **'{host} · avg {avg} ms · loss {loss}%'**
  String diagnosticsPingDetail(String host, String avg, String loss);

  /// No description provided for @diagnosticsDnsOk.
  ///
  /// In en, this message translates to:
  /// **'Resolved · {ms} ms'**
  String diagnosticsDnsOk(String ms);

  /// No description provided for @diagnosticsDnsFailed.
  ///
  /// In en, this message translates to:
  /// **'Resolution failed; see raw output'**
  String get diagnosticsDnsFailed;

  /// No description provided for @diagnosticsV6Unreachable.
  ///
  /// In en, this message translates to:
  /// **'Unreachable or no global IPv6 address'**
  String get diagnosticsV6Unreachable;

  /// No description provided for @diagnosticsWifiConflictDetail.
  ///
  /// In en, this message translates to:
  /// **'Channel conflict: {detail}'**
  String diagnosticsWifiConflictDetail(String detail);

  /// No description provided for @diagnosticsWifiOk.
  ///
  /// In en, this message translates to:
  /// **'{n} radio(s) · no same-channel conflict'**
  String diagnosticsWifiOk(int n);

  /// No description provided for @diagnosticsWifiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Wireless config unavailable (skipped)'**
  String get diagnosticsWifiUnavailable;

  /// No description provided for @diagnosticsSystemDetail.
  ///
  /// In en, this message translates to:
  /// **'Load {load} · memory {mem}% · temp {temp} · storage {storage}'**
  String diagnosticsSystemDetail(
    String load,
    String mem,
    String temp,
    String storage,
  );

  /// No description provided for @diagnosticsSystemUnavailable.
  ///
  /// In en, this message translates to:
  /// **'System snapshot unavailable'**
  String get diagnosticsSystemUnavailable;

  /// No description provided for @diagnosticsCopyReport.
  ///
  /// In en, this message translates to:
  /// **'Copy report'**
  String get diagnosticsCopyReport;

  /// No description provided for @diagnosticsReportCopied.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics report copied.'**
  String get diagnosticsReportCopied;

  /// No description provided for @diagnosticsRawOutput.
  ///
  /// In en, this message translates to:
  /// **'View raw output'**
  String get diagnosticsRawOutput;

  /// No description provided for @diagnosticsNoRaw.
  ///
  /// In en, this message translates to:
  /// **'No raw output yet.'**
  String get diagnosticsNoRaw;

  /// No description provided for @discoverWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect your QuartzWrt router'**
  String get discoverWelcomeTitle;

  /// No description provided for @discoverWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'No account needed. The first connection verifies and remembers the router\'s identity.'**
  String get discoverWelcomeBody;

  /// No description provided for @discoverPrepTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get discoverPrepTitle;

  /// No description provided for @discoverPrepRouter.
  ///
  /// In en, this message translates to:
  /// **'Router is powered on and its LED is steady'**
  String get discoverPrepRouter;

  /// No description provided for @discoverPrepNetwork.
  ///
  /// In en, this message translates to:
  /// **'Phone is on the home Wi-Fi or the same network as the router'**
  String get discoverPrepNetwork;

  /// No description provided for @discoverPrepBattery.
  ///
  /// In en, this message translates to:
  /// **'Turn off battery saver so discovery is not interrupted'**
  String get discoverPrepBattery;

  /// No description provided for @pairTrustTitle.
  ///
  /// In en, this message translates to:
  /// **'First connection: trust this router?'**
  String get pairTrustTitle;

  /// No description provided for @pairTrustBody.
  ///
  /// In en, this message translates to:
  /// **'After confirming, this phone remembers the device certificate; if the fingerprint changes later, the app blocks the connection and asks you to pair again.'**
  String get pairTrustBody;

  /// No description provided for @pairFingerprintPending.
  ///
  /// In en, this message translates to:
  /// **'First connection · remembered after pairing'**
  String get pairFingerprintPending;

  /// No description provided for @pairShowFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Show full fingerprint'**
  String get pairShowFingerprint;

  /// No description provided for @pairHideFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Hide full fingerprint'**
  String get pairHideFingerprint;

  /// No description provided for @pairFirstTime.
  ///
  /// In en, this message translates to:
  /// **'First connection'**
  String get pairFirstTime;

  /// No description provided for @pairDeviceLabel.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get pairDeviceLabel;

  /// No description provided for @pairAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get pairAddressLabel;

  /// No description provided for @pkgInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get pkgInstall;

  /// No description provided for @pkgInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed {name}'**
  String pkgInstalled(String name);

  /// No description provided for @pkgInstallConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Install {name}?'**
  String pkgInstallConfirmTitle(String name);

  /// No description provided for @pkgInstallConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Installs {name} (about {size}) from the configured package source, including dependencies. The router needs network access; do not power off.'**
  String pkgInstallConfirmBody(String name, String size);

  /// No description provided for @pkgInstallDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Installation finished'**
  String get pkgInstallDoneTitle;

  /// No description provided for @fwOtaHint.
  ///
  /// In en, this message translates to:
  /// **'Checks updates from the router\'s signed OTA manifest (same source as the updater; no GitHub API rate limit).'**
  String get fwOtaHint;

  /// No description provided for @fwOtaChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking signed manifest…'**
  String get fwOtaChecking;

  /// No description provided for @fwOtaLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest version'**
  String get fwOtaLatest;

  /// No description provided for @fwOtaCurrentVersion.
  ///
  /// In en, this message translates to:
  /// **'Local version'**
  String get fwOtaCurrentVersion;

  /// No description provided for @fwOtaSigned.
  ///
  /// In en, this message translates to:
  /// **'Signature verified'**
  String get fwOtaSigned;

  /// No description provided for @fwOtaSignature.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get fwOtaSignature;

  /// No description provided for @fwOtaSignatureLine.
  ///
  /// In en, this message translates to:
  /// **'usign manifest signature + image SHA-256'**
  String get fwOtaSignatureLine;

  /// No description provided for @fwOtaTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get fwOtaTarget;

  /// No description provided for @fwOtaDevice.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get fwOtaDevice;

  /// No description provided for @fwOtaImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get fwOtaImage;

  /// No description provided for @fwOtaSize.
  ///
  /// In en, this message translates to:
  /// **'Image size'**
  String get fwOtaSize;

  /// No description provided for @fwOtaManifestUrl.
  ///
  /// In en, this message translates to:
  /// **'Manifest URL'**
  String get fwOtaManifestUrl;

  /// No description provided for @fwOtaCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Check failed'**
  String get fwOtaCheckFailed;

  /// No description provided for @fwOtaCheckFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Could not get a result from the signed OTA manifest; this is not shown as up to date. Check the router\'s network and retry.'**
  String get fwOtaCheckFailedBody;

  /// No description provided for @fwOtaUnsupportedBody.
  ///
  /// In en, this message translates to:
  /// **'Update quartz-app-api on the router (r34+), or check from the router\'s update page.'**
  String get fwOtaUnsupportedBody;

  /// No description provided for @fwOtaUpToDateBody.
  ///
  /// In en, this message translates to:
  /// **'Signed manifest verified; this firmware is up to date.'**
  String get fwOtaUpToDateBody;

  /// No description provided for @fwOtaAvailableBody.
  ///
  /// In en, this message translates to:
  /// **'Signed manifest verified; confirm and start the upgrade on the router update page (keep-config optional).'**
  String get fwOtaAvailableBody;

  /// No description provided for @fwOtaCachedResult.
  ///
  /// In en, this message translates to:
  /// **'Last successful check: {summary}'**
  String fwOtaCachedResult(String summary);

  /// No description provided for @fwOtaShowLog.
  ///
  /// In en, this message translates to:
  /// **'View check output'**
  String get fwOtaShowLog;

  /// No description provided for @fwOtaLogTitle.
  ///
  /// In en, this message translates to:
  /// **'OTA check output'**
  String get fwOtaLogTitle;

  /// No description provided for @fwRegressionTitle.
  ///
  /// In en, this message translates to:
  /// **'Post-upgrade checks'**
  String get fwRegressionTitle;

  /// No description provided for @fwRegressionBody.
  ///
  /// In en, this message translates to:
  /// **'After upgrading and rebooting, come back to the app and verify: firmware version, WAN/cellular connectivity, Wi-Fi SSID count, preserved configuration, and unchanged device certificate fingerprint. Use Diagnostics if anything looks wrong.'**
  String get fwRegressionBody;

  /// No description provided for @wifiLiveSummary.
  ///
  /// In en, this message translates to:
  /// **'Live: {ifaces} interfaces · {clients} clients online'**
  String wifiLiveSummary(int ifaces, int clients);

  /// No description provided for @wifiLiveUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Live wireless status unavailable (showing configuration only)'**
  String get wifiLiveUnavailable;

  /// No description provided for @wifiClients.
  ///
  /// In en, this message translates to:
  /// **'{n} clients'**
  String wifiClients(int n);

  /// No description provided for @wifiLiveSection.
  ///
  /// In en, this message translates to:
  /// **'Live status'**
  String get wifiLiveSection;

  /// No description provided for @wifiLiveChannelWidth.
  ///
  /// In en, this message translates to:
  /// **'Channel / width'**
  String get wifiLiveChannelWidth;

  /// No description provided for @wifiLiveTxPower.
  ///
  /// In en, this message translates to:
  /// **'TX power'**
  String get wifiLiveTxPower;

  /// No description provided for @wifiLiveHardware.
  ///
  /// In en, this message translates to:
  /// **'Hardware'**
  String get wifiLiveHardware;

  /// No description provided for @wifiLiveClients.
  ///
  /// In en, this message translates to:
  /// **'Connected clients'**
  String get wifiLiveClients;

  /// No description provided for @wifiLiveNotFound.
  ///
  /// In en, this message translates to:
  /// **'No live interface found for this radio (disabled or not started).'**
  String get wifiLiveNotFound;

  /// No description provided for @lockGuardTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm lock changes'**
  String get lockGuardTitle;

  /// No description provided for @lockGuardBody.
  ///
  /// In en, this message translates to:
  /// **'Changes are applied. They roll back automatically unless confirmed within {seconds}s, or if the cellular health check fails.'**
  String lockGuardBody(int seconds);

  /// No description provided for @lockGuardCountdown.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s until automatic rollback'**
  String lockGuardCountdown(int seconds);

  /// No description provided for @lockGuardHealthOk.
  ///
  /// In en, this message translates to:
  /// **'Modem registered · data connection healthy'**
  String get lockGuardHealthOk;

  /// No description provided for @lockGuardHealthBad.
  ///
  /// In en, this message translates to:
  /// **'Modem not registered or data connection failed; health check will roll back'**
  String get lockGuardHealthBad;

  /// No description provided for @lockGuardChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking cellular health…'**
  String get lockGuardChecking;

  /// No description provided for @lockGuardKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep changes'**
  String get lockGuardKeep;

  /// No description provided for @lockGuardRollback.
  ///
  /// In en, this message translates to:
  /// **'Roll back now'**
  String get lockGuardRollback;

  /// No description provided for @lockGuardRollbackHealth.
  ///
  /// In en, this message translates to:
  /// **'Cellular health check failed; previous settings restored'**
  String get lockGuardRollbackHealth;

  /// No description provided for @lockGuardRollbackTimeout.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed in time; previous settings restored'**
  String get lockGuardRollbackTimeout;

  /// No description provided for @lockGuardRolledBack.
  ///
  /// In en, this message translates to:
  /// **'Changes rolled back'**
  String get lockGuardRolledBack;

  /// No description provided for @lockGuardKept.
  ///
  /// In en, this message translates to:
  /// **'Changes kept'**
  String get lockGuardKept;

  /// No description provided for @lockPreflightTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply lock settings?'**
  String get lockPreflightTitle;

  /// No description provided for @lockPreflightWarning.
  ///
  /// In en, this message translates to:
  /// **'Locking triggers a modem re-scan and may briefly interrupt data. Make sure you can still reach the router over LAN/Wi-Fi.'**
  String get lockPreflightWarning;

  /// No description provided for @lockPreflightCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get lockPreflightCurrent;

  /// No description provided for @lockPreflightTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get lockPreflightTarget;

  /// No description provided for @lockUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Unlocked (auto)'**
  String get lockUnlocked;

  /// No description provided for @lockReadbackFailed.
  ///
  /// In en, this message translates to:
  /// **'Read-back did not match; previous settings restored.'**
  String get lockReadbackFailed;

  /// No description provided for @cellularLockbandManage.
  ///
  /// In en, this message translates to:
  /// **'Choose bands…'**
  String get cellularLockbandManage;

  /// No description provided for @cellularLockbandLock.
  ///
  /// In en, this message translates to:
  /// **'Lock selected bands'**
  String get cellularLockbandLock;

  /// No description provided for @cellularLockbandSelectClass.
  ///
  /// In en, this message translates to:
  /// **'Band group'**
  String get cellularLockbandSelectClass;

  /// No description provided for @cellularLockbandAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available bands'**
  String get cellularLockbandAvailable;

  /// No description provided for @cellularLockbandNoneSelected.
  ///
  /// In en, this message translates to:
  /// **'No bands selected'**
  String get cellularLockbandNoneSelected;

  /// No description provided for @cellularLockbandAfterLock.
  ///
  /// In en, this message translates to:
  /// **'Result: lock to {bands}'**
  String cellularLockbandAfterLock(String bands);

  /// No description provided for @cellularLockbandNotSupported.
  ///
  /// In en, this message translates to:
  /// **'This modem did not report available bands for band locking.'**
  String get cellularLockbandNotSupported;

  /// No description provided for @cellularCellLockAction.
  ///
  /// In en, this message translates to:
  /// **'Lock this cell'**
  String get cellularCellLockAction;

  /// No description provided for @cellularCellLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Cell lock'**
  String get cellularCellLockTitle;

  /// No description provided for @cellularCellLockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock cell'**
  String get cellularCellLockUnlock;

  /// No description provided for @cellularCellLockCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current lock'**
  String get cellularCellLockCurrent;

  /// No description provided for @cellularCellLockTarget.
  ///
  /// In en, this message translates to:
  /// **'Target cell'**
  String get cellularCellLockTarget;

  /// No description provided for @cellularCellLockReadbackFailed.
  ///
  /// In en, this message translates to:
  /// **'Read-back did not match; previous cell lock restored.'**
  String get cellularCellLockReadbackFailed;

  /// No description provided for @cellularCellLockNeedsReboot.
  ///
  /// In en, this message translates to:
  /// **'Cell lock recorded. This modem (FM350) only applies it after a modem reset.'**
  String get cellularCellLockNeedsReboot;

  /// No description provided for @cellularCellLockRebootNow.
  ///
  /// In en, this message translates to:
  /// **'Reset modem now'**
  String get cellularCellLockRebootNow;

  /// No description provided for @cellularCellLockRebootLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get cellularCellLockRebootLater;

  /// No description provided for @cellularCellLockPendingReboot.
  ///
  /// In en, this message translates to:
  /// **'Pending modem reset to take effect'**
  String get cellularCellLockPendingReboot;

  /// No description provided for @cellularNeighborLockHint.
  ///
  /// In en, this message translates to:
  /// **'Lock/unlock uses preflight → snapshot → read-back → 90s confirm / health-check rollback.'**
  String get cellularNeighborLockHint;

  /// No description provided for @cellularCellLockNoArfcn.
  ///
  /// In en, this message translates to:
  /// **'This cell has no ARFCN/PCI and cannot be locked.'**
  String get cellularCellLockNoArfcn;

  /// No description provided for @cellularLockReadbackFailed.
  ///
  /// In en, this message translates to:
  /// **'Read-back failed after applying the lock; previous settings restored.'**
  String get cellularLockReadbackFailed;

  /// No description provided for @cellularLockApplied.
  ///
  /// In en, this message translates to:
  /// **'Lock settings applied'**
  String get cellularLockApplied;

  /// No description provided for @cellularSmsOtpDetected.
  ///
  /// In en, this message translates to:
  /// **'Verification code {code} (detected locally)'**
  String cellularSmsOtpDetected(String code);

  /// No description provided for @cellularSmsCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get cellularSmsCopyCode;

  /// No description provided for @cellularSmsCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied.'**
  String get cellularSmsCodeCopied;

  /// No description provided for @pkgSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get pkgSourceLabel;

  /// No description provided for @pkgTrustLabel.
  ///
  /// In en, this message translates to:
  /// **'Signature / trust'**
  String get pkgTrustLabel;

  /// No description provided for @pkgSourceOfficial.
  ///
  /// In en, this message translates to:
  /// **'Official OpenWrt/ImmortalWrt feed'**
  String get pkgSourceOfficial;

  /// No description provided for @pkgSourceQuartz.
  ///
  /// In en, this message translates to:
  /// **'Quartz feed'**
  String get pkgSourceQuartz;

  /// No description provided for @pkgSourceThirdparty.
  ///
  /// In en, this message translates to:
  /// **'Third-party feed'**
  String get pkgSourceThirdparty;

  /// No description provided for @pkgSourceLocal.
  ///
  /// In en, this message translates to:
  /// **'Local / custom feed'**
  String get pkgSourceLocal;

  /// No description provided for @pkgSourceUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown source'**
  String get pkgSourceUnknown;

  /// No description provided for @pkgTrustOfficial.
  ///
  /// In en, this message translates to:
  /// **'Verified by signed feed index (apk)'**
  String get pkgTrustOfficial;

  /// No description provided for @pkgTrustThirdparty.
  ///
  /// In en, this message translates to:
  /// **'Unverified source; install only if you trust the author'**
  String get pkgTrustThirdparty;

  /// No description provided for @pkgTrustUnknown.
  ///
  /// In en, this message translates to:
  /// **'No source/signature data available'**
  String get pkgTrustUnknown;

  /// No description provided for @pkgDirectoryOpen.
  ///
  /// In en, this message translates to:
  /// **'App directory'**
  String get pkgDirectoryOpen;

  /// No description provided for @pkgDirectoryTitle.
  ///
  /// In en, this message translates to:
  /// **'App directory'**
  String get pkgDirectoryTitle;

  /// No description provided for @pkgDirectoryIntro.
  ///
  /// In en, this message translates to:
  /// **'Pick apps by purpose; raw package names stay in advanced views.'**
  String get pkgDirectoryIntro;

  /// No description provided for @pkgDirectorySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search app name or purpose (e.g. adblock / remote)'**
  String get pkgDirectorySearchHint;

  /// No description provided for @pkgDirectoryBack.
  ///
  /// In en, this message translates to:
  /// **'Back to packages'**
  String get pkgDirectoryBack;

  /// No description provided for @pkgDirectoryCatAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get pkgDirectoryCatAll;

  /// No description provided for @pkgDirectoryCatPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Ad blocking & privacy'**
  String get pkgDirectoryCatPrivacy;

  /// No description provided for @pkgDirectoryCatRemote.
  ///
  /// In en, this message translates to:
  /// **'Remote access & VPN'**
  String get pkgDirectoryCatRemote;

  /// No description provided for @pkgDirectoryCatNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network tools'**
  String get pkgDirectoryCatNetwork;

  /// No description provided for @pkgDirectoryCatStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage & sharing'**
  String get pkgDirectoryCatStorage;

  /// No description provided for @pkgDirectoryCatTools.
  ///
  /// In en, this message translates to:
  /// **'Monitoring & tools'**
  String get pkgDirectoryCatTools;

  /// No description provided for @pkgDirectoryInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get pkgDirectoryInstalled;

  /// No description provided for @pkgDirectoryAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get pkgDirectoryAvailable;

  /// No description provided for @pkgDirectoryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not in feed'**
  String get pkgDirectoryUnavailable;

  /// No description provided for @pkgDirectoryLoading.
  ///
  /// In en, this message translates to:
  /// **'Querying package feeds…'**
  String get pkgDirectoryLoading;

  /// No description provided for @pkgDirectoryNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Package not found'**
  String get pkgDirectoryNotFoundTitle;

  /// No description provided for @pkgDirectoryNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'No package matching {pkg} was found in the configured feeds. Refresh package lists or search in All packages.'**
  String pkgDirectoryNotFoundBody(String pkg);

  /// No description provided for @pkgDirectoryOpenDetail.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get pkgDirectoryOpenDetail;

  /// No description provided for @wanQualityTitle.
  ///
  /// In en, this message translates to:
  /// **'WAN / 5G quality'**
  String get wanQualityTitle;

  /// No description provided for @wanQualityUplink.
  ///
  /// In en, this message translates to:
  /// **'Current uplink'**
  String get wanQualityUplink;

  /// No description provided for @wanQualityRun.
  ///
  /// In en, this message translates to:
  /// **'Run check'**
  String get wanQualityRun;

  /// No description provided for @wanQualityRunning.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get wanQualityRunning;

  /// No description provided for @wanQualityLast.
  ///
  /// In en, this message translates to:
  /// **'Latest sample'**
  String get wanQualityLast;

  /// No description provided for @wanQualityLatency.
  ///
  /// In en, this message translates to:
  /// **'Latency'**
  String get wanQualityLatency;

  /// No description provided for @wanQualityJitter.
  ///
  /// In en, this message translates to:
  /// **'Jitter'**
  String get wanQualityJitter;

  /// No description provided for @wanQualityLoss.
  ///
  /// In en, this message translates to:
  /// **'Packet loss'**
  String get wanQualityLoss;

  /// No description provided for @wanQualityGateway.
  ///
  /// In en, this message translates to:
  /// **'Gateway latency'**
  String get wanQualityGateway;

  /// No description provided for @wanQualityBarTitle.
  ///
  /// In en, this message translates to:
  /// **'24-hour quality'**
  String get wanQualityBarTitle;

  /// No description provided for @wanQualityBarHint.
  ///
  /// In en, this message translates to:
  /// **'One cell per hour, colored by latency/loss; local samples only.'**
  String get wanQualityBarHint;

  /// No description provided for @wanQualityNoSamples.
  ///
  /// In en, this message translates to:
  /// **'No samples yet. Tap Run check.'**
  String get wanQualityNoSamples;

  /// No description provided for @wanQualityEvents.
  ///
  /// In en, this message translates to:
  /// **'Anomalies'**
  String get wanQualityEvents;

  /// No description provided for @wanQualityNoEvents.
  ///
  /// In en, this message translates to:
  /// **'No anomaly detected.'**
  String get wanQualityNoEvents;

  /// No description provided for @wanQualityLevelGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get wanQualityLevelGood;

  /// No description provided for @wanQualityLevelFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get wanQualityLevelFair;

  /// No description provided for @wanQualityLevelPoor.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get wanQualityLevelPoor;

  /// No description provided for @wanQualityLevelOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get wanQualityLevelOffline;

  /// No description provided for @wanQualityLevelNoData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get wanQualityLevelNoData;

  /// No description provided for @wanQualityEventHighLatency.
  ///
  /// In en, this message translates to:
  /// **'High latency {ms} ms'**
  String wanQualityEventHighLatency(String ms);

  /// No description provided for @wanQualityEventLoss.
  ///
  /// In en, this message translates to:
  /// **'Packet loss {pct}%'**
  String wanQualityEventLoss(String pct);

  /// No description provided for @wanQualityEventOffline.
  ///
  /// In en, this message translates to:
  /// **'Check failed / offline'**
  String get wanQualityEventOffline;

  /// No description provided for @wanQualityClear.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get wanQualityClear;

  /// No description provided for @wanQualityCleared.
  ///
  /// In en, this message translates to:
  /// **'History cleared.'**
  String get wanQualityCleared;

  /// No description provided for @wanQualityNote.
  ///
  /// In en, this message translates to:
  /// **'Latency/loss come from local probes on the router; run the separate load test below for bufferbloat/SQM grading.'**
  String get wanQualityNote;

  /// No description provided for @wanQualityResult.
  ///
  /// In en, this message translates to:
  /// **'{latency} ms · loss {loss}%'**
  String wanQualityResult(String latency, String loss);

  /// No description provided for @fwRegressionRun.
  ///
  /// In en, this message translates to:
  /// **'Run post-upgrade checks'**
  String get fwRegressionRun;

  /// No description provided for @fwRegressionRunning.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get fwRegressionRunning;

  /// No description provided for @fwRegressionPass.
  ///
  /// In en, this message translates to:
  /// **'All checks passed'**
  String get fwRegressionPass;

  /// No description provided for @fwRegressionIssues.
  ///
  /// In en, this message translates to:
  /// **'{n} item(s) need attention'**
  String fwRegressionIssues(int n);

  /// No description provided for @fwRegressionCheckVersion.
  ///
  /// In en, this message translates to:
  /// **'Firmware version'**
  String get fwRegressionCheckVersion;

  /// No description provided for @fwRegressionCheckUplink.
  ///
  /// In en, this message translates to:
  /// **'WAN / cellular connectivity'**
  String get fwRegressionCheckUplink;

  /// No description provided for @fwRegressionCheckWifi.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi SSID count'**
  String get fwRegressionCheckWifi;

  /// No description provided for @fwRegressionCheckConfig.
  ///
  /// In en, this message translates to:
  /// **'Configuration readable'**
  String get fwRegressionCheckConfig;

  /// No description provided for @fwRegressionCheckIdentity.
  ///
  /// In en, this message translates to:
  /// **'Device identity'**
  String get fwRegressionCheckIdentity;

  /// No description provided for @fwRegressionVersionDetail.
  ///
  /// In en, this message translates to:
  /// **'Current {current} · recorded before upgrade {baseline}'**
  String fwRegressionVersionDetail(String current, String baseline);

  /// No description provided for @fwRegressionVersionNoBaseline.
  ///
  /// In en, this message translates to:
  /// **'Current {current} (no pre-upgrade baseline)'**
  String fwRegressionVersionNoBaseline(String current);

  /// No description provided for @fwRegressionUplinkOk.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get fwRegressionUplinkOk;

  /// No description provided for @fwRegressionUplinkOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get fwRegressionUplinkOffline;

  /// No description provided for @fwRegressionWifiDetail.
  ///
  /// In en, this message translates to:
  /// **'Now {now} enabled networks · before upgrade {before}'**
  String fwRegressionWifiDetail(int now, int before);

  /// No description provided for @fwRegressionWifiDetailNoBaseline.
  ///
  /// In en, this message translates to:
  /// **'Now {now} enabled networks'**
  String fwRegressionWifiDetailNoBaseline(int now);

  /// No description provided for @fwRegressionConfigOk.
  ///
  /// In en, this message translates to:
  /// **'Wireless configuration read successfully'**
  String get fwRegressionConfigOk;

  /// No description provided for @fwRegressionConfigFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read wireless configuration'**
  String get fwRegressionConfigFailed;

  /// No description provided for @fwRegressionIdentityOk.
  ///
  /// In en, this message translates to:
  /// **'Certificate pin matches paired record'**
  String get fwRegressionIdentityOk;

  /// No description provided for @fwRegressionWifiDropped.
  ///
  /// In en, this message translates to:
  /// **'SSID count dropped compared with pre-upgrade baseline'**
  String get fwRegressionWifiDropped;

  /// No description provided for @pkgDetailInstalledSize.
  ///
  /// In en, this message translates to:
  /// **'Installed size'**
  String get pkgDetailInstalledSize;

  /// No description provided for @bbTitle.
  ///
  /// In en, this message translates to:
  /// **'Bufferbloat / SQM'**
  String get bbTitle;

  /// No description provided for @bbRun.
  ///
  /// In en, this message translates to:
  /// **'Run bufferbloat test'**
  String get bbRun;

  /// No description provided for @bbRunning.
  ///
  /// In en, this message translates to:
  /// **'Measuring loaded latency…'**
  String get bbRunning;

  /// No description provided for @bbIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle latency'**
  String get bbIdle;

  /// No description provided for @bbDownload.
  ///
  /// In en, this message translates to:
  /// **'Download under load'**
  String get bbDownload;

  /// No description provided for @bbUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload under load'**
  String get bbUpload;

  /// No description provided for @bbWorst.
  ///
  /// In en, this message translates to:
  /// **'Overall grade'**
  String get bbWorst;

  /// No description provided for @bbLatencyDetail.
  ///
  /// In en, this message translates to:
  /// **'Loaded {loaded} ms · delta {delta} ms · {mbps} Mbps'**
  String bbLatencyDetail(String loaded, String delta, String mbps);

  /// No description provided for @bbSuggestTitle.
  ///
  /// In en, this message translates to:
  /// **'SQM recommended'**
  String get bbSuggestTitle;

  /// No description provided for @bbSuggestSqm.
  ///
  /// In en, this message translates to:
  /// **'Significant bufferbloat detected. Enable SQM/QoS on the router (LuCI → Network → SQM QoS) to reduce latency under load.'**
  String get bbSuggestSqm;

  /// No description provided for @bbNoSqm.
  ///
  /// In en, this message translates to:
  /// **'Bufferbloat is well controlled; no SQM change needed.'**
  String get bbNoSqm;

  /// No description provided for @bbOpenSqm.
  ///
  /// In en, this message translates to:
  /// **'Open SQM settings'**
  String get bbOpenSqm;

  /// No description provided for @bbNote.
  ///
  /// In en, this message translates to:
  /// **'The test downloads ~10 MB and uploads ~2 MB through the router (uses 5G data and briefly loads the router CPU) and measures latency increase under load; grades A+–F (lower is better).'**
  String get bbNote;

  /// No description provided for @bbError.
  ///
  /// In en, this message translates to:
  /// **'Bufferbloat test failed'**
  String get bbError;

  /// No description provided for @fanPresetLabel.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get fanPresetLabel;

  /// No description provided for @fanPresetQuiet.
  ///
  /// In en, this message translates to:
  /// **'Quiet'**
  String get fanPresetQuiet;

  /// No description provided for @fanPresetBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get fanPresetBalanced;

  /// No description provided for @fanPresetPerformance.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get fanPresetPerformance;

  /// No description provided for @fanPresetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get fanPresetCustom;

  /// No description provided for @fanPresetQuietDesc.
  ///
  /// In en, this message translates to:
  /// **'Lower speeds and later ramp; quiet-first with slightly higher temperatures under load.'**
  String get fanPresetQuietDesc;

  /// No description provided for @fanPresetBalancedDesc.
  ///
  /// In en, this message translates to:
  /// **'Everyday balance between noise and cooling.'**
  String get fanPresetBalancedDesc;

  /// No description provided for @fanPresetPerformanceDesc.
  ///
  /// In en, this message translates to:
  /// **'Earlier ramp and higher speeds for hot environments or heavy loads.'**
  String get fanPresetPerformanceDesc;

  /// No description provided for @fanPresetCustomDesc.
  ///
  /// In en, this message translates to:
  /// **'Custom curve: manually tune start/full temperatures and speeds.'**
  String get fanPresetCustomDesc;

  /// No description provided for @fanCurvePreview.
  ///
  /// In en, this message translates to:
  /// **'Curve preview'**
  String get fanCurvePreview;

  /// No description provided for @fanCurrentStatus.
  ///
  /// In en, this message translates to:
  /// **'Current {temp}°C · PWM {pwm}/{max}'**
  String fanCurrentStatus(Object max, Object pwm, Object temp);

  /// No description provided for @fanTempNow.
  ///
  /// In en, this message translates to:
  /// **'Now {temp}°C'**
  String fanTempNow(Object temp);

  /// No description provided for @remoteReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Remote readiness'**
  String get remoteReadyTitle;

  /// No description provided for @remoteReadyInstalled.
  ///
  /// In en, this message translates to:
  /// **'Router Tailscale installed'**
  String get remoteReadyInstalled;

  /// No description provided for @remoteReadyEnabled.
  ///
  /// In en, this message translates to:
  /// **'Router Tailscale enabled'**
  String get remoteReadyEnabled;

  /// No description provided for @remoteReadyLoggedIn.
  ///
  /// In en, this message translates to:
  /// **'Router signed in to tailnet'**
  String get remoteReadyLoggedIn;

  /// No description provided for @remoteReadyPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone connected to the same tailnet'**
  String get remoteReadyPhone;

  /// No description provided for @remoteReadyDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get remoteReadyDone;

  /// No description provided for @remoteReadyPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get remoteReadyPending;

  /// No description provided for @remoteReadyRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh status'**
  String get remoteReadyRefresh;

  /// No description provided for @remoteReadyEnableAction.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get remoteReadyEnableAction;

  /// No description provided for @remoteReadyLoginAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get remoteReadyLoginAction;

  /// No description provided for @remoteReadyApplyAction.
  ///
  /// In en, this message translates to:
  /// **'Apply config'**
  String get remoteReadyApplyAction;

  /// No description provided for @remoteReadyDevicesAction.
  ///
  /// In en, this message translates to:
  /// **'Open device selector'**
  String get remoteReadyDevicesAction;

  /// No description provided for @remoteReadyTest.
  ///
  /// In en, this message translates to:
  /// **'Test remote connection'**
  String get remoteReadyTest;

  /// No description provided for @remoteReadyTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get remoteReadyTesting;

  /// No description provided for @remoteReadyTestOk.
  ///
  /// In en, this message translates to:
  /// **'Remote connection OK · {ms} ms · {route}'**
  String remoteReadyTestOk(Object ms, Object route);

  /// No description provided for @remoteReadyTestFail.
  ///
  /// In en, this message translates to:
  /// **'Remote connection failed: {detail}'**
  String remoteReadyTestFail(Object detail);

  /// No description provided for @remoteReadyNoRemote.
  ///
  /// In en, this message translates to:
  /// **'No remote address yet; add one below first.'**
  String get remoteReadyNoRemote;

  /// No description provided for @remoteReadyRouteProxy.
  ///
  /// In en, this message translates to:
  /// **'embedded Tailscale proxy'**
  String get remoteReadyRouteProxy;

  /// No description provided for @remoteReadyRouteDirect.
  ///
  /// In en, this message translates to:
  /// **'direct'**
  String get remoteReadyRouteDirect;

  /// No description provided for @remoteReadyLeaveHint.
  ///
  /// In en, this message translates to:
  /// **'Away from home Wi-Fi the app uses remote automatically; local use is unaffected.'**
  String get remoteReadyLeaveHint;

  /// No description provided for @remoteCheck4.
  ///
  /// In en, this message translates to:
  /// **'Phone enabled embedded direct and signed in to the same tailnet'**
  String get remoteCheck4;

  /// No description provided for @localRoutersTitle.
  ///
  /// In en, this message translates to:
  /// **'Paired routers in this app'**
  String get localRoutersTitle;

  /// No description provided for @localRouterManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get localRouterManage;

  /// No description provided for @localRouterRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename device'**
  String get localRouterRenameTitle;

  /// No description provided for @localRouterNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get localRouterNameLabel;

  /// No description provided for @localRouterSaveName.
  ///
  /// In en, this message translates to:
  /// **'Save name'**
  String get localRouterSaveName;

  /// No description provided for @localRouterNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name cannot be empty'**
  String get localRouterNameRequired;

  /// No description provided for @localRouterForgot.
  ///
  /// In en, this message translates to:
  /// **'Router forgotten'**
  String get localRouterForgot;

  /// No description provided for @localRouterRenameOk.
  ///
  /// In en, this message translates to:
  /// **'Name updated'**
  String get localRouterRenameOk;

  /// No description provided for @localRouterPairedAt.
  ///
  /// In en, this message translates to:
  /// **'Paired at'**
  String get localRouterPairedAt;

  /// No description provided for @localRouterRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get localRouterRoute;

  /// No description provided for @localRouterRouteLan.
  ///
  /// In en, this message translates to:
  /// **'LAN'**
  String get localRouterRouteLan;

  /// No description provided for @localRouterRouteRemote.
  ///
  /// In en, this message translates to:
  /// **'Remote (Tailscale)'**
  String get localRouterRouteRemote;

  /// No description provided for @localRouterFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Certificate fingerprint'**
  String get localRouterFingerprint;

  /// No description provided for @localRouterIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity & trust'**
  String get localRouterIdentity;

  /// No description provided for @localRouterForget.
  ///
  /// In en, this message translates to:
  /// **'Forget this router'**
  String get localRouterForget;

  /// No description provided for @localRouterForgetConfirm.
  ///
  /// In en, this message translates to:
  /// **'You will need the router password to pair again; local tokens will be cleared.'**
  String get localRouterForgetConfirm;

  /// No description provided for @localRouterSwitch.
  ///
  /// In en, this message translates to:
  /// **'Set as current'**
  String get localRouterSwitch;

  /// No description provided for @localRouterCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current device'**
  String get localRouterCurrent;

  /// No description provided for @identitySheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection & trust'**
  String get identitySheetTitle;

  /// No description provided for @identityRoute.
  ///
  /// In en, this message translates to:
  /// **'Current route'**
  String get identityRoute;

  /// No description provided for @identityEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get identityEndpoint;

  /// No description provided for @identityDeviceId.
  ///
  /// In en, this message translates to:
  /// **'Device ID'**
  String get identityDeviceId;

  /// No description provided for @identityReauth.
  ///
  /// In en, this message translates to:
  /// **'Check config session'**
  String get identityReauth;

  /// No description provided for @identityForget.
  ///
  /// In en, this message translates to:
  /// **'Forget router'**
  String get identityForget;

  /// No description provided for @devicesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sign-in sessions on the router yet'**
  String get devicesEmpty;

  /// No description provided for @fanRestoreDefault.
  ///
  /// In en, this message translates to:
  /// **'Restore defaults'**
  String get fanRestoreDefault;

  /// No description provided for @fanReviewImpact.
  ///
  /// In en, this message translates to:
  /// **'Impact: an overly low curve may cause overheating/throttling; failures automatically fall back to max PWM.'**
  String get fanReviewImpact;

  /// No description provided for @bbPlainDownload.
  ///
  /// In en, this message translates to:
  /// **'Idle {idle} ms → download load {loaded} ms (delta {delta} ms)'**
  String bbPlainDownload(Object delta, Object idle, Object loaded);

  /// No description provided for @bbPlainUpload.
  ///
  /// In en, this message translates to:
  /// **'Idle {idle} ms → upload load {loaded} ms (delta {delta} ms)'**
  String bbPlainUpload(Object delta, Object idle, Object loaded);

  /// No description provided for @bbImpactGood.
  ///
  /// In en, this message translates to:
  /// **'Video calls and gaming should be largely unaffected.'**
  String get bbImpactGood;

  /// No description provided for @bbImpactFair.
  ///
  /// In en, this message translates to:
  /// **'You may notice lag under full load.'**
  String get bbImpactFair;

  /// No description provided for @bbImpactPoor.
  ///
  /// In en, this message translates to:
  /// **'Video calls and gaming may lag noticeably under full load.'**
  String get bbImpactPoor;

  /// No description provided for @bbSuggestSqmDetail.
  ///
  /// In en, this message translates to:
  /// **'Measured ~{down} Mbps down / {up} Mbps up; set SQM limits to 85–90% of measured bandwidth (~{downLimit} / {upLimit} Mbps), apply in LuCI, then re-test.'**
  String bbSuggestSqmDetail(
    Object down,
    Object downLimit,
    Object up,
    Object upLimit,
  );

  /// No description provided for @cellularCellLockRebootHint.
  ///
  /// In en, this message translates to:
  /// **'On this modem (FM350), a cell lock or unlock takes effect only after rebooting the modem.'**
  String get cellularCellLockRebootHint;

  /// No description provided for @cellularCellLockNone.
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get cellularCellLockNone;
}

class _AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const _AppL10nDelegate();

  @override
  Future<AppL10n> load(Locale locale) {
    return SynchronousFuture<AppL10n>(lookupAppL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppL10nDelegate old) => false;
}

AppL10n lookupAppL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppL10nEn();
    case 'zh':
      return AppL10nZh();
  }

  throw FlutterError(
    'AppL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
