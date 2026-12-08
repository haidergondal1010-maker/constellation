class NetworkStatus {
  final bool? isConnected;
  final bool? hasInternet;
  final String? localIpAddress;
  final DateTime? checkedAt;

  const NetworkStatus({
    this.isConnected,
    this.hasInternet,
    this.localIpAddress,
    this.checkedAt,
  });
}
