import '../models/ride_history.dart';

class RideHistoryData {
  const RideHistoryData({
    this.passengerRides = const [],
    this.driverRides = const [],
  });

  final List<PassengerRide> passengerRides;
  final List<DriverRide> driverRides;
}

/// Server boundary for the signed-in user's passenger and driver history.
///
/// There is no history endpoint in the client configuration yet. Returning an
/// empty response keeps the UI honest and ready for the real request without
/// shipping sample rides in production. Replace this body with the server call
/// and response mapping when that contract is available.
Future<RideHistoryData> fetchRideHistory() async {
  await Future<void>.value();
  return const RideHistoryData();
}
