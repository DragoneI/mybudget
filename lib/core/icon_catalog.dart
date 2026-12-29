import 'package:flutter/material.dart';

class IconSection {
  const IconSection({required this.titleKey, required this.icons});

  final String titleKey;
  final List<IconData> icons;
}

const List<IconSection> kIconCatalog = [
  IconSection(
    titleKey: 'icon_group_transport',
    icons: [
      Icons.directions_car_rounded,
      Icons.local_taxi_rounded,
      Icons.directions_bus_rounded,
      Icons.train_rounded,
      Icons.subway_rounded,
      Icons.tram_rounded,
      Icons.two_wheeler_rounded,
      Icons.electric_scooter_rounded,
      Icons.directions_bike_rounded,
      Icons.flight_rounded,
      Icons.directions_boat_rounded,
      Icons.local_shipping_rounded,
      Icons.rv_hookup_rounded,
      Icons.local_gas_station_rounded,
      Icons.ev_station_rounded,
      Icons.local_parking_rounded,
      Icons.car_repair_rounded,
      Icons.commute_rounded,
    ],
  ),
  IconSection(
    titleKey: 'icon_group_shopping',
    icons: [
      Icons.shopping_cart_rounded,
      Icons.shopping_bag_rounded,
      Icons.storefront_rounded,
      Icons.checkroom_rounded,
      Icons.diamond_rounded,
      Icons.sell_rounded,
      Icons.card_giftcard_rounded,
      Icons.smartphone_rounded,
      Icons.laptop_mac_rounded,
      Icons.camera_alt_rounded,
      Icons.watch_rounded,
      Icons.headphones_rounded,
      Icons.inventory_2_rounded,
      Icons.local_laundry_service_rounded,
      Icons.cleaning_services_rounded,
      Icons.chair_rounded,
      Icons.hardware_rounded,
      Icons.sports_esports_rounded,
    ],
  ),
  IconSection(
    titleKey: 'icon_group_finance',
    icons: [
      Icons.savings_rounded,
      Icons.trending_up_rounded,
      Icons.pie_chart_rounded,
      Icons.request_quote_rounded,
      Icons.receipt_long_rounded,
      Icons.payments_rounded,
      Icons.currency_exchange_rounded,
      Icons.percent_rounded,
    ],
  ),
  IconSection(
    titleKey: 'icon_group_accounts',
    icons: [
      Icons.account_balance_rounded,
      Icons.account_balance_wallet_rounded,
      Icons.credit_card_rounded,
      Icons.swap_horiz_rounded,
      Icons.qr_code_2_rounded,
      Icons.lock_rounded,
    ],
  ),
  IconSection(
    titleKey: 'icon_group_sports',
    icons: [
      Icons.fitness_center_rounded,
      Icons.sports_soccer_rounded,
      Icons.sports_basketball_rounded,
      Icons.sports_tennis_rounded,
      Icons.pool_rounded,
      Icons.directions_run_rounded,
      Icons.hiking_rounded,
      Icons.sports_martial_arts_rounded,
    ],
  ),
  IconSection(
    titleKey: 'icon_group_relax',
    icons: [
      Icons.spa_rounded,
      Icons.self_improvement_rounded,
      Icons.hot_tub_rounded,
      Icons.weekend_rounded,
      Icons.bedtime_rounded,
      Icons.beach_access_rounded,
    ],
  ),
  IconSection(
    titleKey: 'icon_group_education',
    icons: [
      Icons.school_rounded,
      Icons.menu_book_rounded,
      Icons.auto_stories_rounded,
      Icons.science_rounded,
      Icons.calculate_rounded,
      Icons.workspace_premium_rounded,
      Icons.translate_rounded,
      Icons.computer_rounded,
    ],
  ),
  IconSection(
    titleKey: 'icon_group_family',
    icons: [
      Icons.family_restroom_rounded,
      Icons.child_care_rounded,
      Icons.stroller_rounded,
      Icons.elderly_rounded,
      Icons.favorite_rounded,
      Icons.diversity_3_rounded,
    ],
  ),
  IconSection(
    titleKey: 'icon_group_agriculture',
    icons: [
      Icons.agriculture_rounded,
      Icons.grass_rounded,
      Icons.eco_rounded,
      Icons.water_rounded,
      Icons.wb_sunny_rounded,
      Icons.warehouse_rounded,
      Icons.pets_rounded,
    ],
  ),
  IconSection(
    titleKey: 'icon_group_home',
    icons: [
      Icons.home_rounded,
      Icons.key_rounded,
      Icons.bolt_rounded,
      Icons.water_drop_rounded,
      Icons.wifi_rounded,
      Icons.ac_unit_rounded,
      Icons.bed_rounded,
      Icons.kitchen_rounded,
      Icons.yard_rounded,
      Icons.shield_rounded,
    ],
  ),
  IconSection(
    titleKey: 'icon_group_food',
    icons: [
      Icons.restaurant_rounded,
      Icons.local_cafe_rounded,
      Icons.local_grocery_store_rounded,
      Icons.bakery_dining_rounded,
      Icons.fastfood_rounded,
      Icons.icecream_rounded,
      Icons.wine_bar_rounded,
      Icons.set_meal_rounded,
    ],
  ),
  IconSection(
    titleKey: 'icon_group_other',
    icons: [
      Icons.confirmation_number_rounded,
      Icons.movie_rounded,
      Icons.music_note_rounded,
      Icons.palette_rounded,
      Icons.build_rounded,
      Icons.public_rounded,
      Icons.volunteer_activism_rounded,
      Icons.notifications_rounded,
      Icons.bookmark_rounded,
      Icons.category_rounded,
    ],
  ),
];

class IconCatalogSheet extends StatefulWidget {
  const IconCatalogSheet({
    super.key,
    required this.selected,
    required this.accentColor,
    required this.titleBuilder,
  });

  final IconData selected;
  final Color accentColor;
  final String Function(String key) titleBuilder;

  @override
  State<IconCatalogSheet> createState() => _IconCatalogSheetState();
}

class _IconCatalogSheetState extends State<IconCatalogSheet> {
  late IconData _picked = widget.selected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    widget.titleBuilder('icon_catalog'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
              itemCount: kIconCatalog.length,
              itemBuilder: (context, sectionIndex) {
                final section = kIconCatalog[sectionIndex];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 14, bottom: 10),
                      child: Text(
                        widget.titleBuilder(section.titleKey),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: section.icons.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                      ),
                      itemBuilder: (context, i) {
                        final icon = section.icons[i];
                        final isSelected = icon.codePoint == _picked.codePoint &&
                            icon.fontFamily == _picked.fontFamily;
                        return GestureDetector(
                          onTap: () => setState(() => _picked = icon),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? widget.accentColor
                                  : widget.accentColor.withValues(alpha: .16),
                              border: isSelected
                                  ? Border.all(color: Colors.white, width: 2)
                                  : null,
                            ),
                            child: Icon(
                              icon,
                              color: isSelected ? Colors.white : widget.accentColor,
                              size: 26,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(_picked),
                child: Text(widget.titleBuilder('select')),
              ),
            ),
          ),
        ],
      ),
    );
  }
}