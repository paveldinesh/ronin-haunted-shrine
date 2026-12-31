import 'package:material_ui/material_ui.dart';

enum WeaponUpgrade {
  m4Scope,
  m4Suppressor,
  extendedMag,
  damageBoost,
  katanaSliceDistance,
}

class UpgradeOption {
  const UpgradeOption({
    required this.upgrade,
    required this.title,
    required this.description,
    required this.iconPath,
    required this.accent,
  });

  final WeaponUpgrade upgrade;
  final String title;
  final String description;
  final String iconPath;
  final Color accent;
}

const List<UpgradeOption> allUpgradeOptions = [
  UpgradeOption(
    upgrade: WeaponUpgrade.m4Scope,
    title: 'M4 SCOPE',
    description: '+70 px bullet range',
    iconPath: 'assets/weapons/m4_scope.png',
    accent: Color(0xFF4DD0E1),
  ),
  UpgradeOption(
    upgrade: WeaponUpgrade.m4Suppressor,
    title: 'SUPPRESSOR',
    description: '+60 bullet speed & +5 dmg',
    iconPath: 'assets/weapons/m4_suppressor.png',
    accent: Color(0xFF80CBC4),
  ),
  UpgradeOption(
    upgrade: WeaponUpgrade.extendedMag,
    title: 'EXTENDED MAG',
    description: '+10 mag capacity & ammo',
    iconPath: 'assets/weapons/m4_extended_mag.png',
    accent: Color(0xFFFFB74D),
  ),
  UpgradeOption(
    upgrade: WeaponUpgrade.damageBoost,
    title: 'DAMAGE BOOST',
    description: '+20% M4 & Katana damage',
    iconPath: 'assets/weapons/m4.png',
    accent: Color(0xFFFF7043),
  ),
  UpgradeOption(
    upgrade: WeaponUpgrade.katanaSliceDistance,
    title: 'KATANA REACH',
    description: '+1 tile crescent slice range',
    iconPath: 'assets/weapons/katana.png',
    accent: Color(0xFFA5D6A7),
  ),
];

/// Level-up modal allowing the player to choose a weapon customization.
class LevelUpMenu extends StatelessWidget {
  const LevelUpMenu({
    super.key,
    required this.level,
    required this.choices,
    required this.onSelect,
  });

  final int level;
  final List<UpgradeOption> choices;
  final ValueChanged<WeaponUpgrade> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xCC071317),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 560),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                image: const DecorationImage(
                  image: AssetImage('assets/panels/level_up_panel.png'),
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.none,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'LEVEL $level — WEAPON CUSTOMIZATION',
                style: const TextStyle(
                  color: Color(0xFFE0F2F1),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: choices.map((opt) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: InkWell(
                        onTap: () => onSelect(opt.upgrade),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            image: const DecorationImage(
                              image: AssetImage('assets/panels/level_up_card_normal.png'),
                              fit: BoxFit.fill,
                              filterQuality: FilterQuality.none,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                opt.iconPath,
                                width: 32,
                                height: 32,
                                filterQuality: FilterQuality.none,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                opt.title,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: opt.accent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'monospace',
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                opt.description,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    ),
    ),
    );
  }
}
