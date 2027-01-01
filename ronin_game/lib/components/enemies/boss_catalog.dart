enum BossWeakPointKind {
  katanaBreak, // Helm, Mask, Back plate, Armour, Shield
  flankRear,   // Abdomen, Tail tips, Wings, Core node
  openWindow,  // Bell, Drum, Lantern flame, Scroll seal, Crown
  elemental,   // Veil core, Lantern heart, Heart core, Prayer beads
}

/// Metadata for all 20 bosses (Ranks 1–18 plus 2 Finale bosses).
class BossDefinition {
  const BossDefinition({
    required this.rank,
    required this.name,
    required this.weakPoint,
    required this.weakPointKind,
    required this.droppedKatana,
    required this.element,
    required this.sheetPath,
    this.frameSize = 128.0,
    this.isFinale = false,
  });

  final int rank;
  final String name;
  final String weakPoint;
  final BossWeakPointKind weakPointKind;
  final String droppedKatana;
  final String element;
  final String sheetPath;
  final double frameSize;
  final bool isFinale;
}

class BossCatalog {
  BossCatalog._();

  static const List<BossDefinition> all = [
    BossDefinition(rank: 1, name: 'Cursed Knight', weakPoint: 'Helm', weakPointKind: BossWeakPointKind.katanaBreak, droppedKatana: 'Cursed Iron Tachi', element: 'moss_iron', sheetPath: 'characters/bosses/boss_01_cursed_knight_96px.png', frameSize: 96.0),
    BossDefinition(rank: 2, name: 'Hollow Shield Warden', weakPoint: 'Lantern core', weakPointKind: BossWeakPointKind.katanaBreak, droppedKatana: 'Warden Bronze Blade', element: 'lantern_light', sheetPath: 'characters/bosses/boss_02_hollow_shield_warden_128px.png'),
    BossDefinition(rank: 3, name: 'Bell Ghost', weakPoint: 'Bell', weakPointKind: BossWeakPointKind.openWindow, droppedKatana: 'Bell Resonant Katana', element: 'sonic_brass', sheetPath: 'characters/bosses/boss_03_bell_ghost_128px.png'),
    BossDefinition(rank: 4, name: 'Stone Lantern Oni', weakPoint: 'Lantern flame', weakPointKind: BossWeakPointKind.openWindow, droppedKatana: 'Oni Magma Blade', element: 'fire', sheetPath: 'characters/bosses/boss_04_stone_lantern_oni_128px.png'),
    BossDefinition(rank: 5, name: 'Stilt Spider Yokai', weakPoint: 'Abdomen', weakPointKind: BossWeakPointKind.flankRear, droppedKatana: 'Arachnid Venom Fang', element: 'venom', sheetPath: 'characters/bosses/boss_05_stilt_spider_yokai_128px.png'),
    BossDefinition(rank: 6, name: 'Lacquer Mask Samurai', weakPoint: 'Mask crack', weakPointKind: BossWeakPointKind.katanaBreak, droppedKatana: 'Lacquer Crimson Tachi', element: 'crimson_blood', sheetPath: 'characters/bosses/boss_06_lacquer_mask_samurai_128px.png'),
    BossDefinition(rank: 7, name: 'Bronze Gong Brute', weakPoint: 'Gong face', weakPointKind: BossWeakPointKind.openWindow, droppedKatana: 'Gong Thunder Odachi', element: 'shockwave', sheetPath: 'characters/bosses/boss_07_bronze_gong_brute_128px.png'),
    BossDefinition(rank: 8, name: 'Fox Shrine Spirit', weakPoint: 'Tail tips', weakPointKind: BossWeakPointKind.flankRear, droppedKatana: 'Kitsune Foxfire Blade', element: 'fire', sheetPath: 'characters/bosses/boss_08_fox_shrine_spirit_128px.png'),
    BossDefinition(rank: 9, name: 'Bamboo Wraith', weakPoint: 'Core node', weakPointKind: BossWeakPointKind.flankRear, droppedKatana: 'Bamboo Jade Spearblade', element: 'nature_wind', sheetPath: 'characters/bosses/boss_09_bamboo_wraith_128px.png'),
    BossDefinition(rank: 10, name: 'Paper Doll Queen', weakPoint: 'Crown', weakPointKind: BossWeakPointKind.openWindow, droppedKatana: 'Shikigami Paper Blade', element: 'spirit_seal', sheetPath: 'characters/bosses/boss_10_paper_doll_queen_128px.png'),
    BossDefinition(rank: 11, name: 'Iron Monk', weakPoint: 'Prayer beads', weakPointKind: BossWeakPointKind.elemental, droppedKatana: 'Iron Monk Shakujo', element: 'holy_iron', sheetPath: 'characters/bosses/boss_11_iron_monk_128px.png'),
    BossDefinition(rank: 12, name: 'Tengu Sentinel', weakPoint: 'Wings', weakPointKind: BossWeakPointKind.flankRear, droppedKatana: 'Tengu Gale Katana', element: 'wind_feather', sheetPath: 'characters/bosses/boss_12_tengu_sentinel_128px.png'),
    BossDefinition(rank: 13, name: 'Armour Colossus', weakPoint: 'Back plate', weakPointKind: BossWeakPointKind.flankRear, droppedKatana: 'Colossus Steel Cleaver', element: 'heavy_steel', sheetPath: 'characters/bosses/boss_13_armour_colossus_128px.png'),
    BossDefinition(rank: 14, name: 'Mourning Veil Spirit', weakPoint: 'Veil core', weakPointKind: BossWeakPointKind.elemental, droppedKatana: 'Mourning Frost Katana', element: 'snow_frost', sheetPath: 'characters/bosses/boss_14_mourning_veil_spirit_128px.png'),
    BossDefinition(rank: 15, name: 'Thunder Drum Oni', weakPoint: 'Drum', weakPointKind: BossWeakPointKind.openWindow, droppedKatana: 'Raijin Lightning Blade', element: 'lightning', sheetPath: 'characters/bosses/boss_15_thunder_drum_oni_128px.png'),
    BossDefinition(rank: 16, name: 'Shrine Maiden Revenant', weakPoint: 'Scroll seal', weakPointKind: BossWeakPointKind.openWindow, droppedKatana: 'Miko Ofuda Katana', element: 'vermilion_seal', sheetPath: 'characters/bosses/boss_16_shrine_maiden_revenant_128px.png'),
    BossDefinition(rank: 17, name: 'Blackout Wraith', weakPoint: 'Lantern heart', weakPointKind: BossWeakPointKind.elemental, droppedKatana: 'Blackout Eclipse Blade', element: 'shadow_void', sheetPath: 'characters/bosses/boss_17_blackout_wraith_128px.png'),
    BossDefinition(rank: 18, name: 'Hannya Spirit', weakPoint: 'Mask joints', weakPointKind: BossWeakPointKind.katanaBreak, droppedKatana: 'Hannya Demon Katana', element: 'demonic_rage', sheetPath: 'characters/bosses/boss_18_hannya_spirit_128px.png'),
    BossDefinition(rank: 19, name: 'Shogun of Hollow Armour', weakPoint: 'Helmet', weakPointKind: BossWeakPointKind.katanaBreak, droppedKatana: 'Shogun Hollow Odachi', element: 'hollow_gold', sheetPath: 'characters/bosses/boss_19_shogun_hollow_armour_128px.png', isFinale: true),
    BossDefinition(rank: 20, name: 'Shrine Heart', weakPoint: 'Heart core', weakPointKind: BossWeakPointKind.elemental, droppedKatana: 'Shrine Heart Blade', element: 'shrine_light', sheetPath: 'characters/bosses/boss_20_shrine_heart_128px.png', isFinale: true),
  ];

  /// Returns all non-finale bosses whose rank <= [currentRank].
  static List<BossDefinition> eligibleForRank(int currentRank) {
    final clamped = currentRank.clamp(1, 18);
    return all
        .where((b) => !b.isFinale && b.rank <= clamped)
        .toList(growable: false);
  }

  /// Returns the boss definition for [rank] (1..20).
  static BossDefinition forRank(int rank) {
    final idx = (rank - 1).clamp(0, all.length - 1);
    return all[idx];
  }
}
