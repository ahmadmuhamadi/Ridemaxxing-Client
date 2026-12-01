import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/ride.dart';

/// Signature of a ride search, so screens can take a fake in tests.
typedef RideSearch =
    Future<List<Ride>> Function({
      required String from,
      required String to,
      required TimeOfDay time,
      required int seats,
    });

/// How far before and after the requested time a departure still counts.
const _earliest = Duration(hours: 1);
const _latest = Duration(hours: 3);

/// Lowercased, whitespace-collapsed form used for `toKey` / `fromKey`.
String placeKey(String place) =>
    place.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Rides in the Firestore `rides` collection heading to [to], leaving today
/// within [_earliest]/[_latest] of [time], with at least [seats] free.
///
/// Each ride document looks like:
/// ```
/// rides/{id}
///   from, to            String  display names
///   fromKey, toKey      String  placeKey(from) / placeKey(to)
///   pickup, dropoff     String
///   departureAt         Timestamp
///   arrivalAt           Timestamp
///   driverName          String
///   rating              number
///   car                 String
///   seatsLeft           int
///   price               int
///   instantBook, petsOk, womanDriver   bool (optional)
/// ```
///
/// Only `toKey` is queried server side so no composite index is needed; the
/// time window, origin and seat checks run on the client.
Future<List<Ride>> searchRides({
  required String from,
  required String to,
  required TimeOfDay time,
  required int seats,
  FirebaseFirestore? firestore,
}) async {
  try {
    final db = firestore ?? FirebaseFirestore.instance;
    final snap = await db
        .collection('rides')
        .where('toKey', isEqualTo: placeKey(to))
        .get();

    final now = DateTime.now();
    final target = DateTime(
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    final start = target.subtract(_earliest);
    final end = target.add(_latest);
    final fromKey = placeKey(from);
    final anyOrigin = fromKey.isEmpty || fromKey == 'current location';

    final rides = <Ride>[];
    for (final doc in snap.docs) {
      final data = doc.data();
      final ride = _rideFromDoc(doc.id, data);
      if (ride == null) continue;
      final dep = (data['departureAt'] as Timestamp).toDate();
      if (dep.isBefore(start) || dep.isAfter(end)) continue;
      if (ride.seatsLeft < seats) continue;
      if (!anyOrigin && data['fromKey'] != fromKey) continue;
      rides.add(ride);
    }
    return rides;
  } catch (e) {
    debugPrint('[RideMaxxing] Searching rides failed: $e');
    rethrow;
  }
}
//chage
/// Maps a ride document, or returns null (and logs) if it's malformed so one
/// bad document doesn't blank the whole list.
Ride? _rideFromDoc(String id, Map<String, dynamic> d) {
  try {
    TimeOfDay clockOf(String key) =>
        TimeOfDay.fromDateTime((d[key] as Timestamp).toDate());
    return Ride(
      id: id,
      departure: clockOf('departureAt'),
      arrival: clockOf('arrivalAt'),
      pickup: d['pickup'] as String,
      dropoff: d['dropoff'] as String,
      driverName: d['driverName'] as String,
      rating: (d['rating'] as num).toDouble(),
      car: d['car'] as String,
      seatsLeft: (d['seatsLeft'] as num).toInt(),
      price: (d['price'] as num).toInt(),
      instantBook: d['instantBook'] as bool? ?? false,
      petsOk: d['petsOk'] as bool? ?? false,
      womanDriver: d['womanDriver'] as bool? ?? false,
    );
  } catch (e) {
    debugPrint('[RideMaxxing] Skipping malformed ride $id: $e');
    return null;
  }
}
