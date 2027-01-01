import 'package:material_ui/material_ui.dart';
import '../components/weapons/sword_catalog.dart';

/// Modal displayed after defeating a boss, comparing the player's current sword
/// with the newly unlocked boss sword. Switching requires a permanent one-way
/// confirmation.
class SwordRewardModal extends StatefulWidget {
  const SwordRewardModal({
    super.key,
    required this.currentSword,
    required this.newSword,
    required this.onKeepCurrent,
    required this.onSwitchPermanent,
  });

  final SwordDefinition currentSword;
  final SwordDefinition newSword;
  final VoidCallback onKeepCurrent;
  final VoidCallback onSwitchPermanent;

  @override
  State<SwordRewardModal> createState() => _SwordRewardModalState();
}

class _SwordRewardModalState extends State<SwordRewardModal> {
  bool _confirmingSwitch = false;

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
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xEE0C1D24),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: widget.newSword.accent.withValues(alpha: 0.75),
                  width: 1.5,
                ),
              ),
              child: _confirmingSwitch ? _buildConfirmView() : _buildCompareView(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompareView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'BOSS SWORD UNLOCKED',
          style: TextStyle(
            color: Color(0xFFFFD54F),
            fontSize: 15,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _SwordStatsCard(
                label: 'CURRENT SWORD',
                sword: widget.currentSword,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SwordStatsCard(
                label: 'NEW BOSS SWORD',
                sword: widget.newSword,
                highlighted: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton(
              onPressed: widget.onKeepCurrent,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB2DFDB),
                side: const BorderSide(color: Color(0xFF4DB6AC)),
              ),
              child: const Text(
                'KEEP CURRENT',
                style: TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: () => setState(() => _confirmingSwitch = true),
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.newSword.accent,
                foregroundColor: const Color(0xFF071317),
              ),
              child: const Text(
                'SWITCH SWORD',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildConfirmView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'PERMANENT ONE-WAY SWITCH',
          style: TextStyle(
            color: Color(0xFFFF8A65),
            fontSize: 15,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Switching from ${widget.currentSword.name} to ${widget.newSword.name} is PERMANENT and one-way. You cannot switch back to ${widget.currentSword.name}.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFE0F2F1),
            fontSize: 12,
            height: 1.4,
            fontFamily: 'monospace',
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton(
              onPressed: () => setState(() => _confirmingSwitch = false),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB2DFDB),
                side: const BorderSide(color: Color(0xFF4DB6AC)),
              ),
              child: const Text(
                'CANCEL',
                style: TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: widget.onSwitchPermanent,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF7043),
                foregroundColor: Colors.black,
              ),
              child: const Text(
                'CONFIRM PERMANENT SWITCH',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SwordStatsCard extends StatelessWidget {
  const _SwordStatsCard({
    required this.label,
    required this.sword,
    this.highlighted = false,
  });

  final String label;
  final SwordDefinition sword;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0x99071317),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlighted ? sword.accent : const Color(0x554DB6AC),
          width: highlighted ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: highlighted ? sword.accent : const Color(0xFF80CBC4),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            sword.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'DMG: ${sword.damage.toInt()}\n'
            'REACH: ${sword.sliceDistanceTiles.toStringAsFixed(2)} tiles\n'
            'CD: ${sword.cooldown.toStringAsFixed(2)}s\n'
            'POWER: ${sword.powerLabel}',
            style: const TextStyle(
              color: Color(0xFFB2DFDB),
              fontSize: 11,
              height: 1.35,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            sword.powerDescription,
            style: const TextStyle(
              color: Color(0xFF80CBC4),
              fontSize: 10,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}
