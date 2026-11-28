import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Contacts permission. Reach it as `grant.contacts`.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class ContactsPermission extends RequestablePermission {
  const ContactsPermission._() : super('contacts');

  @override
  PermissionBackend createBackend() => createContactsPermissionBackend();
}

/// Adds [contacts] to [grant].
extension GrantContacts on Grant {
  /// Contacts permission.
  ContactsPermission get contacts => const ContactsPermission._();
}
