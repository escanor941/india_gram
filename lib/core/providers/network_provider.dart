import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final networkProvider =
    StreamProvider<ConnectivityResult>((ref) {
  return Connectivity().onConnectivityChanged
      .where((results) => results.isNotEmpty)
      .map((results) => results.first);
});
