import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/dio_provider.dart';

final trackingServiceProvider = Provider<TrackingService>(
  (ref) => TrackingService(ref.watch(dioProvider)),
);

class TrackingService {
  TrackingService(this._dio);
  final Dio _dio;

  Future<void> track({
    required String event,
    required String category,
    required String surface,
    Map<String, Object> metadata = const {},
  }) async {
    try {
      await _dio.post('/tracking/events', data: {
        'event': event,
        'category': category,
        'surface': surface,
        'metadata': metadata,
      });
    } catch (_) {
      // Tracking must never interrupt a user action.
    }
  }
}
