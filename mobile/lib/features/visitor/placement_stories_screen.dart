import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../home/home_copy.dart';
import '../home/home_parts.dart';
import 'public_video_card.dart';
import 'visitor_actions.dart';

/// N06 "See all": every placement story the public videos endpoint sent,
/// in the website's order. A card opens the video where it plays (YouTube
/// or Instagram).
class PlacementStoriesScreen extends StatelessWidget {
  const PlacementStoriesScreen({super.key, required this.videos});

  final List<PublicVideo> videos;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(HomeCopy.placementStories(context))),
      body: ListView.separated(
        padding: const EdgeInsets.all(HomeLayout.side),
        itemCount: videos.length,
        separatorBuilder: (_, _) =>
            const SizedBox(height: RvmSpacing.md),
        itemBuilder: (context, index) {
          final video = videos[index];
          return PublicVideoCard(
            video: video,
            photoHeight: 190,
            onTap: () => openPublicVideo(video),
          );
        },
      ),
    );
  }
}
