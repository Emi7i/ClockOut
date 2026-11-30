import 'package:flutter_test/flutter_test.dart';
import 'package:clock_app/data/dtos/user_settings_dto.dart';
import 'package:clock_app/data/mappers/settings_mapper.dart';
import 'package:clock_app/domain/entities/app_theme_mode.dart';
import 'package:clock_app/domain/entities/user_settings.dart';

void main() {
  group('SettingsMapper', () {
    test('toEntity should map correctly', () {
      const dto = UserSettingsDto(
        id: 1,
        accentColor: '0xFFC8F000',
        clockFormat: '12h',
        timeDelay: 15,
      );

      final entity = SettingsMapper.toEntity(dto);

      expect(entity.accentColorHex, 0xFFC8F000);
      expect(entity.is12HourFormat, true);
      expect(entity.alarmDelayMinutes, 15);
    });

    test('toDto should map correctly', () {
      const entity = UserSettings(
        accentColorHex: 0xFFC8F000,
        is12HourFormat: false,
        alarmDelayMinutes: 30,
      );

      final dto = SettingsMapper.toDto(entity, id: 1);

      expect(dto.id, 1);
      expect(dto.accentColor, '0xFFC8F000');
      expect(dto.clockFormat, '24h');
      expect(dto.timeDelay, 30);
    });

    test('the weekly remote days round-trip, and default to 1', () {
      const entity = UserSettings(
        accentColorHex: 0xFFC8F000,
        is12HourFormat: false,
        alarmDelayMinutes: 30,
        remoteDaysPerWeek: 3,
      );
      final dto = SettingsMapper.toDto(entity);
      expect(dto.remoteDaysPerWeek, 3);
      expect(dto.toMap()['remote_days_per_week'], 3);
      expect(SettingsMapper.toEntity(dto).remoteDaysPerWeek, 3);

      // Zero is a real value (no remote days), not "missing".
      final none = SettingsMapper.toDto(entity.copyWith(remoteDaysPerWeek: 0));
      expect(SettingsMapper.toEntity(none).remoteDaysPerWeek, 0);

      final bare = UserSettingsDto.fromMap(
          {'accent_color': '0xFFC8F000', 'time_delay': 30});
      expect(SettingsMapper.toEntity(bare).remoteDaysPerWeek, 1);
    });

    test('the yearly vacation days round-trip, and default to 22', () {
      const entity = UserSettings(
        accentColorHex: 0xFFC8F000,
        is12HourFormat: false,
        alarmDelayMinutes: 30,
        annualVacationDays: 27,
      );
      final dto = SettingsMapper.toDto(entity);
      expect(dto.annualVacationDays, 27);
      expect(dto.toMap()['annual_vacation_days'], 27);
      expect(SettingsMapper.toEntity(dto).annualVacationDays, 27);

      // A row without the value (it is read as the default).
      final bare = UserSettingsDto.fromMap(
          {'accent_color': '0xFFC8F000', 'time_delay': 30});
      expect(SettingsMapper.toEntity(bare).annualVacationDays, 22);
    });

    test('the theme round-trips, and is dark when missing or unknown', () {
      const entity = UserSettings(
        accentColorHex: 0xFFC8F000,
        is12HourFormat: false,
        alarmDelayMinutes: 30,
        themeMode: AppThemeMode.light,
      );
      final dto = SettingsMapper.toDto(entity);
      expect(dto.themeMode, 'light');
      expect(dto.toMap()['theme_mode'], 'light');
      expect(SettingsMapper.toEntity(dto).themeMode, AppThemeMode.light);

      // A row without the value, or with one nobody wrote, is dark.
      final bare = UserSettingsDto.fromMap(
          {'accent_color': '0xFFC8F000', 'time_delay': 30});
      expect(SettingsMapper.toEntity(bare).themeMode, AppThemeMode.dark);
      final odd = UserSettingsDto.fromMap({
        'accent_color': '0xFFC8F000',
        'time_delay': 30,
        'theme_mode': 'sepia',
      });
      expect(SettingsMapper.toEntity(odd).themeMode, AppThemeMode.dark);
    });

    test('toEntity defaults recentAccentColors to empty when column is null', () {
      const dto = UserSettingsDto(accentColor: '0xFFC8F000', timeDelay: 30);

      expect(SettingsMapper.toEntity(dto).recentAccentColors, isEmpty);
    });

    test('recentAccentColors round-trips through toDto/toEntity', () {
      const entity = UserSettings(
        accentColorHex: 0xFFC8F000,
        is12HourFormat: false,
        alarmDelayMinutes: 30,
        recentAccentColors: [0xFFAABBCC, 0xFF112233],
      );

      final dto = SettingsMapper.toDto(entity);
      final roundTripped = SettingsMapper.toEntity(dto);

      expect(roundTripped.recentAccentColors, [0xFFAABBCC, 0xFF112233]);
    });
  });
}
