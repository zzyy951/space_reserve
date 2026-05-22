import 'package:flutter_test/flutter_test.dart';
import 'package:space_reserve/src/data.dart';

void main() {
  test('refresh interval presets cover requested options', () {
    expect(RefreshIntervalPreset.presets.length, 10);
    expect(
      RefreshIntervalPreset.presets.map((item) => item.label).toList(),
      const [
        '1分钟',
        '5分钟',
        '10分钟',
        '30分钟',
        '1小时',
        '2小时',
        '3小时',
        '5小时',
        '12小时',
        '24小时',
      ],
    );
  });
}
