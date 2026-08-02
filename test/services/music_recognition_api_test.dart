import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:mudoo/services/music_recognition_api.dart';
import 'package:mudoo/models/audio_fingerprint.dart';

class MockConnectivity implements Connectivity {
  final List<ConnectivityResult> results;
  MockConnectivity(this.results);

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => results;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      Stream.value(results);
}

class MockClient extends http.BaseClient {
  final Future<http.Response> Function(http.BaseRequest request) requestHandler;
  MockClient(this.requestHandler);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await requestHandler(request);
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }
}

void main() {
  group('AcoustIdApi Security & Functionality Tests', () {
    const testApiKey = 'test_acoustid_key_123';
    final sampleFingerprint = AudioFingerprint(
      id: 'track_1',
      fingerprintData: [1, 2, 3, 4, 5],
      sampleDuration: 120.0,
      capturedAt: DateTime.now(),
    );

    test('should initialize and fallback to environment variable if empty', () {
      final apiDefault = AcoustIdApi();
      // Should not be available unless environment variable was provided
      expect(apiDefault, isNotNull);

      final apiWithKey = AcoustIdApi(apiKey: testApiKey);
      expect(apiWithKey, isNotNull);
    });

    test(
      'isAvailable() should handle network connectivity correctly',
      () async {
        final apiNoKey = AcoustIdApi();
        expect(await apiNoKey.isAvailable(), isFalse);

        final apiWithKey = AcoustIdApi(
          apiKey: testApiKey,
          connectivity: MockConnectivity([ConnectivityResult.none]),
        );
        expect(await apiWithKey.isAvailable(), isFalse);

        final apiOnline = AcoustIdApi(
          apiKey: testApiKey,
          connectivity: MockConnectivity([ConnectivityResult.wifi]),
        );
        expect(await apiOnline.isAvailable(), isTrue);
      },
    );

    test('recognize() should return null if not available', () async {
      final apiOffline = AcoustIdApi(
        apiKey: testApiKey,
        connectivity: MockConnectivity([ConnectivityResult.none]),
      );
      final result = await apiOffline.recognize(sampleFingerprint);
      expect(result, isNull);
    });

    test(
      'recognize() should perform secure POST request with parameters in body',
      () async {
        String? requestMethod;
        String? requestContentType;
        String? requestBody;

        final mockClient = MockClient((request) async {
          requestMethod = request.method;
          requestContentType = request.headers['Content-Type'];

          if (request is http.Request) {
            requestBody = request.body;
          }

          final successPayload = {
            'status': 'ok',
            'results': [
              {
                'score': 0.95,
                'id': 'acoustid_track_id',
                'recordings': [
                  {
                    'id': 'mb_recording_id',
                    'title': 'Lower Your Eyelids',
                    'artists': [
                      {'name': 'M83'},
                    ],
                    'releasegroups': [
                      {'title': 'Before the Dawn Heals Us', 'year': 2005},
                    ],
                  },
                ],
              },
            ],
          };

          return http.Response(jsonEncode(successPayload), 200);
        });

        final api = AcoustIdApi(
          apiKey: testApiKey,
          client: mockClient,
          connectivity: MockConnectivity([ConnectivityResult.wifi]),
        );

        final result = await api.recognize(sampleFingerprint);

        // Verify HTTP Method and Headers for POST security
        expect(requestMethod, equals('POST'));
        expect(requestContentType, equals('application/x-www-form-urlencoded'));

        // Verify Body parameters are form url encoded instead of query parameters
        expect(requestBody, contains('client=test_acoustid_key_123'));
        expect(requestBody, contains('format=json'));
        expect(requestBody, contains('duration=120'));
        expect(
          requestBody,
          contains('meta=recordings%2Breleasegroups%2Bcompress'),
        );

        // Verify parsed output is correct
        expect(result, isNotNull);
        expect(result!.title, equals('Lower Your Eyelids'));
        expect(result.artist, equals('M83'));
        expect(result.album, equals('Before the Dawn Heals Us'));
        expect(result.year, equals(2005));
        expect(result.confidence, equals(0.95));
      },
    );

    test(
      'recognize() should handle non-200 responses and errors gracefully',
      () async {
        final mockClient = MockClient((request) async {
          return http.Response('Server Error', 500);
        });

        final api = AcoustIdApi(
          apiKey: testApiKey,
          client: mockClient,
          connectivity: MockConnectivity([ConnectivityResult.wifi]),
        );

        final result = await api.recognize(sampleFingerprint);
        expect(result, isNull);
      },
    );

    test('recognize() should handle API error status gracefully', () async {
      final mockClient = MockClient((request) async {
        final errorPayload = {
          'status': 'error',
          'error': {'code': 1, 'message': 'Missing parameter client'},
        };
        return http.Response(jsonEncode(errorPayload), 200);
      });

      final api = AcoustIdApi(
        apiKey: testApiKey,
        client: mockClient,
        connectivity: MockConnectivity([ConnectivityResult.wifi]),
      );

      final result = await api.recognize(sampleFingerprint);
      expect(result, isNull);
    });
  });
}
