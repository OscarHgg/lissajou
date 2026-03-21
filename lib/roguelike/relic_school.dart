import 'package:flutter/painting.dart';

enum RelicSchool { wave, steel, ghost, nature, legendary }

class SchoolMeta {
  final String name;
  final Color color;
  final String twoSyncDesc;
  final String threeSyncDesc;

  const SchoolMeta({
    required this.name,
    required this.color,
    required this.twoSyncDesc,
    required this.threeSyncDesc,
  });
}

const Map<RelicSchool, SchoolMeta> schoolMeta = {
  RelicSchool.wave: SchoolMeta(
    name: 'Wave',
    color: Color(0xFF6688FF),
    twoSyncDesc: 'Wave ripples push nearby enemies',
    threeSyncDesc: 'Tap: shockwave stuns all enemies 2s',
  ),
  RelicSchool.steel: SchoolMeta(
    name: 'Steel',
    color: Color(0xFFCC6644),
    twoSyncDesc: 'Wall bounces damage nearby enemies',
    threeSyncDesc: 'Tap: charge attack — marble becomes projectile 2s',
  ),
  RelicSchool.ghost: SchoolMeta(
    name: 'Ghost',
    color: Color(0xFF44CC66),
    twoSyncDesc: 'After hit, enemies lose tracking 1.5s',
    threeSyncDesc: 'Tap: phase through walls & enemies 3s',
  ),
  RelicSchool.nature: SchoolMeta(
    name: 'Nature',
    color: Color(0xFFCCCC44),
    twoSyncDesc: 'Tiles you cross slow enemies 2s',
    threeSyncDesc: 'Tap: grow vine walls blocking enemies 5s',
  ),
  RelicSchool.legendary: SchoolMeta(
    name: 'Legendary',
    color: Color(0xFFDD88FF),
    twoSyncDesc: '',
    threeSyncDesc: '',
  ),
};
