import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import '../../impact/impact_models.dart';
import '../leaderboard_service.dart';

/// Presentation shared by the podium, the rows and their spoken labels.
class LeaderboardStanding {
  const LeaderboardStanding._({
    required this.rank,
    required this.name,
    required this.score,
    required this.isDemo,
    this.district,
    this.personalLabel,
    this.community,
  });

  factory LeaderboardStanding.community(
    CommunityImpactStats place,
    String? myId,
  ) {
    final match = _districtPrefix.firstMatch(place.communityName);
    return LeaderboardStanding._(
      rank: place.currentRank,
      name: match?.group(2) ?? place.communityName,
      district: match?.group(1),
      score: formatKg(place.kgPer100, decimals: 1),
      personalLabel: place.id == myId ? 'Komunitas saya' : null,
      isDemo: place.isDemo,
      community: place,
    );
  }

  factory LeaderboardStanding.resident(LeaderboardEntry entry, int rank) =>
      LeaderboardStanding._(
        rank: rank,
        name: entry.userName,
        score: formatPoints(entry.points),
        personalLabel: entry.isCurrentUser ? 'Kamu' : null,
        isDemo: entry.isDemo,
      );

  static final _districtPrefix = RegExp(
    r'^(RT\s*\d+\s+RW\s*\d+)\s+(.+)$',
    caseSensitive: false,
  );
  final int rank;
  final String name, score;
  final String? district, personalLabel;
  final bool isDemo;
  final CommunityImpactStats? community;
}

class StandingTarget extends StatelessWidget {
  const StandingTarget({
    super.key,
    required this.standing,
    required this.markDemo,
    required this.child,
    this.onOpen,
    this.onDark = false,
  });

  final LeaderboardStanding standing;
  final bool markDemo, onDark;
  final VoidCallback? onOpen;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final place = standing.community;
    final spoken = [
      'Peringkat ${standing.rank}',
      place?.communityName ?? standing.name,
      place == null ? standing.score : '${standing.score} per 100 warga',
      ?standing.personalLabel,
      if (markDemo && standing.isDemo) 'Data simulasi',
    ].join(', ');
    return Semantics(
      container: true,
      button: onOpen == null ? null : true,
      label: spoken,
      hint: onOpen == null ? null : 'Lihat rincian komunitas',
      child: onOpen == null
          ? ExcludeSemantics(child: child)
          : InkWell(
              onTap: onOpen,
              focusColor: onDark ? Colors.white24 : null,
              hoverColor: onDark ? Colors.white10 : null,
              child: ExcludeSemantics(child: child),
            ),
    );
  }
}

TextStyle standingsSerif(BuildContext context, double size, {Color? color}) =>
    Theme.of(context).textTheme.headlineMedium!.copyWith(
      fontFamily: 'DM Serif Text',
      fontSize: size,
      fontWeight: FontWeight.w400,
      letterSpacing: -.5,
      height: 1.12,
      color: color,
    );
