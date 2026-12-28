import 'package:connectivity_plus/connectivity_plus.dart' as plus;

import '../domain/connectivity.dart';

class DeviceConnectivity implements Connectivity {
  final _plugin = plus.Connectivity();

  @override
  Future<bool> hasNetwork() async {
    try {
      return _hasNetwork(await _plugin.checkConnectivity());
    } catch (_) {
      // Dans le doute, on essaie : la connexion dira ce qu'il en est.
      return true;
    }
  }

  @override
  Stream<bool> get changes =>
      _plugin.onConnectivityChanged.map(_hasNetwork).distinct();

  static bool _hasNetwork(List<plus.ConnectivityResult> results) =>
      results.any((result) => result != plus.ConnectivityResult.none);
}
