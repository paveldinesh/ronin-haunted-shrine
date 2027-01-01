import 'dart:ui';

import '../../config/game_config.dart';
import '../enemies/boss_catalog.dart';

enum SwordPower {
  none,
  fireBurn,
  frostSlow,
  venomDot,
  lightningStun,
  crimsonLifesteal,
  heavyCleave,
  spiritSwift,
}

class SwordDefinition {
  const SwordDefinition({
    required this.id,
    required this.name,
    required this.damage,
    required this.sliceDistanceTiles,
    required this.cooldown,
    required this.power,
    required this.powerDescription,
    required this.accent,
    this.bossRank = 0,
  });

  final String id;
  final String name;
  final double damage;
  final double sliceDistanceTiles;
  final double cooldown;
  final SwordPower power;
  final String powerDescription;
  final Color accent;
  final int bossRank;

  String get powerLabel => switch (power) {
        SwordPower.none => 'Balanced Steel',
        SwordPower.fireBurn => 'Fire Burn (DoT)',
        SwordPower.frostSlow => 'Frost Slow (45%)',
        SwordPower.venomDot => 'Venom Poison (DoT)',
        SwordPower.lightningStun => 'Storm Shockwave',
        SwordPower.crimsonLifesteal => 'Crimson Drain (+4 HP/kill)',
        SwordPower.heavyCleave => 'Heavy Cleave',
        SwordPower.spiritSwift => 'Spirit Swiftness',
      };
}

class SwordCatalog {
  SwordCatalog._();

  static const SwordDefinition startingSword = SwordDefinition(
    id: 'shrine_starter_katana',
    name: 'Ronin Katana',
    damage: GameConfig.katanaSliceDamage,
    sliceDistanceTiles: GameConfig.katanaSliceDistanceTiles,
    cooldown: GameConfig.katanaCooldown,
    power: SwordPower.none,
    powerDescription: 'Reliable steel blade found after the ambush.',
    accent: Color(0xFF4DD0E1),
    bossRank: 0,
  );

  static SwordDefinition forBoss(BossDefinition boss) {
    final rankBonus = (boss.rank - 1) * 3.5;
    final power = _powerForElement(boss.element);
    final reach = switch (power) {
      SwordPower.spiritSwift => GameConfig.katanaSliceDistanceTiles + 0.8,
      SwordPower.lightningStun => GameConfig.katanaSliceDistanceTiles + 0.5,
      _ => GameConfig.katanaSliceDistanceTiles + (boss.rank >= 10 ? 0.5 : 0.25),
    };
    final cd = switch (power) {
      SwordPower.spiritSwift => (GameConfig.katanaCooldown - 0.30).clamp(0.8, 2.0),
      SwordPower.heavyCleave => GameConfig.katanaCooldown + 0.10,
      _ => GameConfig.katanaCooldown,
    };
    final dmg = switch (power) {
      SwordPower.heavyCleave => GameConfig.katanaSliceDamage + 22.0 + rankBonus,
      _ => GameConfig.katanaSliceDamage + 10.0 + rankBonus,
    };

    return SwordDefinition(
      id: 'boss_sword_${boss.rank}',
      name: boss.droppedKatana,
      damage: dmg.roundToDouble(),
      sliceDistanceTiles: reach,
      cooldown: cd,
      power: power,
      powerDescription: _descForPower(power),
      accent: _accentForPower(power),
      bossRank: boss.rank,
    );
  }

  static SwordPower _powerForElement(String element) => switch (element) {
        'fire' || 'vermilion_seal' || 'hollow_gold' => SwordPower.fireBurn,
        'snow_frost' => SwordPower.frostSlow,
        'venom' || 'nature_wind' => SwordPower.venomDot,
        'lightning' || 'shockwave' || 'sonic_brass' => SwordPower.lightningStun,
        'crimson_blood' || 'demonic_rage' => SwordPower.crimsonLifesteal,
        'moss_iron' || 'heavy_steel' || 'holy_iron' => SwordPower.heavyCleave,
        _ => SwordPower.spiritSwift,
      };

  static String _descForPower(SwordPower p) => switch (p) {
        SwordPower.none => 'Balanced steel blade.',
        SwordPower.fireBurn => 'Ignites enemies for 18 burn damage over 3s.',
        SwordPower.frostSlow => 'Chills enemies, slowing movement by 45% for 3s.',
        SwordPower.venomDot => 'Poisons enemies for 15 venom damage over 3s.',
        SwordPower.lightningStun => 'Stuns enemies briefly and extends slice reach.',
        SwordPower.crimsonLifesteal => 'Restores +4 HP on each katana kill.',
        SwordPower.heavyCleave => 'Crushes foes with high base cleave damage.',
        SwordPower.spiritSwift => 'Faster swing cooldown and extended reach.',
      };

  static Color _accentForPower(SwordPower p) => switch (p) {
        SwordPower.none => const Color(0xFF4DD0E1),
        SwordPower.fireBurn => const Color(0xFFFF7043),
        SwordPower.frostSlow => const Color(0xFF81D4FA),
        SwordPower.venomDot => const Color(0xFF8BC34A),
        SwordPower.lightningStun => const Color(0xFFFFEE58),
        SwordPower.crimsonLifesteal => const Color(0xFFEF5350),
        SwordPower.heavyCleave => const Color(0xFFB0BEC5),
        SwordPower.spiritSwift => const Color(0xFFCE93D8),
      };
}
