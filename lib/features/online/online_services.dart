import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../backend/backend_contracts.dart';

/// The gateways online play needs, whichever provider implements them.
class OnlineServices {
  const OnlineServices({
    required this.auth,
    required this.rooms,
    required this.safety,
  });
  final AuthenticationGateway auth;
  final MultiplayerGateway rooms;
  final UserSafetyGateway safety;
}

typedef OnlineServicesLoader = Future<OnlineServices> Function();

/// Remembers which room to return to after the app restarts.
abstract interface class OnlineSessionStore {
  Future<String?> lastRoomId();
  Future<void> setLastRoomId(String? roomId);
}

class PreferencesOnlineSessionStore implements OnlineSessionStore {
  PreferencesOnlineSessionStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  static const _key = 'online_last_room_v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> lastRoomId() => _preferences.getString(_key);

  @override
  Future<void> setLastRoomId(String? roomId) => roomId == null
      ? _preferences.remove(_key)
      : _preferences.setString(_key, roomId);
}

/// Makes online play available below it. When [loader] is null this build has
/// no backend, and screens must not offer online play at all.
class OnlineScope extends InheritedWidget {
  const OnlineScope({required this.loader, required super.child, super.key});
  final OnlineServicesLoader? loader;

  static OnlineServicesLoader? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OnlineScope>()?.loader;

  @override
  bool updateShouldNotify(OnlineScope oldWidget) => loader != oldWidget.loader;
}
