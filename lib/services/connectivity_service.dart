import 'package:connectivity_plus/connectivity_plus.dart';

enum NetworkStatus { connected, disconnected, unknown }

class ConnectivityService {
  final Connectivity _connectivity;

  ConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  NetworkStatus getNetworkStatus(List<ConnectivityResult> results) {
    if (results.isEmpty) {
      return NetworkStatus.unknown;
    }

    final hasConnection = results.any(
      (result) => result != ConnectivityResult.none,
    );

    return hasConnection ? NetworkStatus.connected : NetworkStatus.disconnected;
  }

  Future<NetworkStatus> checkConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();

      return getNetworkStatus(results);
    } catch (_) {
      return NetworkStatus.unknown;
    }
  }

  Stream<NetworkStatus> get onConnectivityChanged {
    return _connectivity.onConnectivityChanged.map(getNetworkStatus).distinct();
  }
}
