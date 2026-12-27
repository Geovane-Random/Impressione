# Privacy Policy — Impressione

Last updated: December 26, 2026

## Controller and contact

The controller responsible for the Impressione app is Geovane-Random. For privacy questions or requests, contact geovanesousadasilva05@gmail.com.

## Summary

Impressione primarily operates on your local network. It does not require an account, show ads, or use analytics or tracking tools. The developer does not operate servers that receive files, device data, or app usage logs.

## Data handled on your device

- **Network identity:** the alias you choose or one generated from the device's local hostname, operating system, protocol version, port, and a stable fingerprint derived from the hostname, operating system, and creation time. These are used to announce and identify devices on the local network. IP addresses are used to discover and connect to devices.
- **Printers:** printer names and the default printer may be read from the operating system and shared with other Impressione devices that request information from the local server.
- **Files and printing:** when you select, share, send, or receive a file, the app processes its contents and required metadata such as file name, size, and type. Print options may accompany a transfer. Files shared with Impressione are copied to the app's private storage.
- **Settings:** preferences such as device alias, selected printer, and print options are stored in a private local app file.
- **Activity logs:** the app keeps up to 500 log entries in memory and also writes them to the system's local debug output. They may include file names and paths, aliases, IP addresses, and errors. They are not sent to the developer; in-memory entries are discarded when the app process ends or when logs are cleared, while retention of debug output depends on the operating system. If you copy logs, they are also placed on the system clipboard.

The app does not request location, contacts, camera, or microphone access. File and image access is used to select content that you choose to print or send.

## Local network and sharing

Discovery uses UDP multicast announcements and probes devices on the local subnet while the service is active. Discovered devices may exchange aliases, operating system, version, fingerprint, port, and printer information.

Files are sent directly to the destination device you select or received by Impressione's local server. This communication uses HTTP on the local network, without end-to-end TLS encryption. Use trusted networks and share only with known devices. The recipient controls the copy it receives.

When printing, the file is handed to the print service configured in the operating system and, depending on your settings, to the printer or print provider. Those components may have their own privacy practices.

## Google Play purchases

The optional gold icon is a one-time purchase processed by Google Play Billing. Google processes the transaction and payment data; Impressione receives the purchase result to unlock the icon and does not receive card details. The purchase can be restored using the Google Play account used for the transaction. See Google's privacy policy as well: https://policies.google.com/privacy.

## Storage and deletion

Settings and files imported through Android's “Share with” feature remain in the app's private storage until app data is cleared or the app is uninstalled. Received files are kept in the app's private temporary directory; the delete-after-print option controls automatic removal after a successful handoff to the print queue. The operating system may also clear temporary files.

Impressione does not maintain accounts or remote copies to delete. To remove local data, delete files available on the device or clear app data/uninstall the app in Android settings. Copies already sent to other devices or print services must be deleted with those recipients/providers.

## Security and changes

The app restricts files and settings to the system's private app storage, but local network communication is not encrypted. This policy may be updated when the app's behavior changes. The current version is included in the app and published in the Impressione repository.

