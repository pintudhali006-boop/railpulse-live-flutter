import 'package:flutter_test/flutter_test.dart';
import 'package:rail_pulse/services/rail_api_service.dart';

void main() {
  test('RailApiService computes live trains and station board entries', () {
    final api = RailApiService();
    final trains = api.computeLiveTrains(elapsedSeconds: 10);

    expect(trains.length, greaterThanOrEqualTo(10));
    expect(trains.any((t) => t.template.number == '12301'), isTrue);

    final ndlsBoard = api.getStationBoard(
      trains: trains,
      stationCode: 'NDLS',
      windowHours: 8,
      includePassing: true,
    );
    expect(ndlsBoard, isNotEmpty);

    final hwhToNdls = api.findTrainsBetween(
      trains: trains,
      fromCode: 'HWH',
      toCode: 'NDLS',
    );
    expect(hwhToNdls.any((t) => t.template.number == '12301'), isTrue);
  });
}
