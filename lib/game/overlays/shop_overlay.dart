import 'package:flutter/material.dart';

import '../jump_game.dart';

class ShopOverlay extends StatelessWidget {
  const ShopOverlay({super.key, required this.game});

  final JumpGame game;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.60),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Card(
              color: const Color(0xFF0F172A),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Shop',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Text(
                          'Bank: ${game.bankCoins} coins',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          onPressed: () => game.closeShop(),
                          icon: const Icon(Icons.close, color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Skins',
                      style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _ShopItem(
                          title: 'Classic',
                          subtitle: 'Default',
                          itemId: 'skin:classic',
                          cost: 0,
                        ),
                        _ShopItem(
                          title: 'Neon',
                          subtitle: 'Cyan glow',
                          itemId: 'skin:neon',
                          cost: 120,
                        ),
                        _ShopItem(
                          title: 'Sunset',
                          subtitle: 'Warm tint',
                          itemId: 'skin:sunset',
                          cost: 180,
                        ),
                        _ShopItem(
                          title: 'Shadow',
                          subtitle: 'Purple tint',
                          itemId: 'skin:shadow',
                          cost: 220,
                        ),
                      ].map((w) => w.withGame(game)).toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Trails',
                      style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _ShopItem(
                          title: 'None',
                          subtitle: 'Off',
                          itemId: 'trail:none',
                          cost: 0,
                        ),
                        _ShopItem(
                          title: 'Neon',
                          subtitle: 'Cyan',
                          itemId: 'trail:neon',
                          cost: 140,
                        ),
                        _ShopItem(
                          title: 'Gold',
                          subtitle: 'Golden',
                          itemId: 'trail:gold',
                          cost: 200,
                        ),
                        _ShopItem(
                          title: 'Purple',
                          subtitle: 'Arcane',
                          itemId: 'trail:purple',
                          cost: 160,
                        ),
                      ].map((w) => w.withGame(game)).toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Ground Theme',
                      style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _ShopItem(
                          title: 'Green',
                          subtitle: 'Default',
                          itemId: 'ground:green',
                          cost: 0,
                        ),
                        _ShopItem(
                          title: 'Desert',
                          subtitle: 'Sandy',
                          itemId: 'ground:desert',
                          cost: 180,
                        ),
                        _ShopItem(
                          title: 'Night',
                          subtitle: 'Cool',
                          itemId: 'ground:night',
                          cost: 180,
                        ),
                      ].map((w) => w.withGame(game)).toList(),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () => game.closeShop(),
                      child: const Text('Back'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShopItem extends StatelessWidget {
  const _ShopItem({
    required this.title,
    required this.subtitle,
    required this.itemId,
    required this.cost,
    this.game,
  });

  final String title;
  final String subtitle;
  final String itemId;
  final int cost;
  final JumpGame? game;

  _ShopItem withGame(JumpGame g) => _ShopItem(
        title: title,
        subtitle: subtitle,
        itemId: itemId,
        cost: cost,
        game: g,
      );

  @override
  Widget build(BuildContext context) {
    final g = game!;

    final owned = cost == 0 ? true : g.isOwned(itemId);
    final canBuy = owned || g.bankCoins >= cost;

    final equipped = itemId == 'skin:${g.playerSkin}' ||
        itemId == 'trail:${g.trailStyle}' ||
        itemId == 'ground:${g.groundTheme}';

    return SizedBox(
      width: 210,
      child: Material(
        color: equipped
            ? const Color(0xFF1D4ED8).withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: canBuy
              ? () {
                  g.buyOrEquip(itemId: itemId, cost: cost);
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (equipped)
                      const Icon(Icons.check_circle, color: Colors.lightBlueAccent, size: 18),
                  ],
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      owned ? 'Owned' : '$cost coins',
                      style: TextStyle(
                        color: canBuy ? Colors.white70 : Colors.white38,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (!owned)
                      Icon(
                        canBuy ? Icons.shopping_cart : Icons.lock,
                        color: canBuy ? Colors.white70 : Colors.white38,
                        size: 18,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
