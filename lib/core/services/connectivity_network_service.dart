import 'package:connectivity_plus/connectivity_plus.dart';
import '../services/sync_service.dart';

class ConnectivityNetworkService implements NetworkService {
  final Connectivity _connectivity = Connectivity();

  @override
  Future<bool> isConnected() async {
    final result = await _connectivity.checkConnectivity();
    // Reurn true if any connection type is available (Wifi, Mobile, etc.)
    return !result.contains(ConnectivityResult.none);
  }
}
