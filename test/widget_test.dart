import 'package:flutter_test/flutter_test.dart';
import 'package:rail_pulse/models/railway_models.dart';
import 'package:rail_pulse/services/rail_api_service.dart';

void main() {
  test('RailApiService computes live trains including suburban locals', () {
    final api = RailApiService();
    final trains = api.computeLiveTrains(elapsedSeconds: 10);

    expect(trains.length, greaterThanOrEqualTo(25));
    expect(trains.any((t) => t.template.number == '12301'), isTrue);
    expect(
      trains.where((t) => t.template.category == TrainCategory.suburban).length,
      greaterThanOrEqualTo(10),
    );

    final sdahBoard = api.getStationBoard(
      trains: trains,
      stationCode: 'SDAH',
      windowHours: 8,
      includePassing: true,
    );
    expect(sdahBoard.any((e) => e.train.template.number == '31411'), isTrue);

    final csmtBoard = api.getStationBoard(
      trains: trains,
      stationCode: 'CSMT',
      windowHours: 8,
      includePassing: true,
    );
    expect(csmtBoard.any((e) => e.train.template.number == '95709'), isTrue);

    final hwhToNdls = api.findTrainsBetween(
      trains: trains,
      fromCode: 'HWH',
      toCode: 'NDLS',
    );
    expect(hwhToNdls.any((t) => t.template.number == '12301'), isTrue);
  });
}
