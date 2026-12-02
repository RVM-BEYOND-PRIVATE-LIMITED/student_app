import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../widgets/photo_block.dart';

/// A video from `GET /v1/public/videos` (a student story, a placement story
/// or a course video): its poster with the play mark, then the title and
/// the caption the server sent. The whole card is one button.
class PublicVideoCard extends StatelessWidget {
  const PublicVideoCard({
    super.key,
    required this.video,
    required this.onTap,
    this.width,
    this.photoHeight = 124,
  });

  final PublicVideo video;
  final VoidCallback onTap;
  final double? width;
  final double photoHeight;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final caption = video.caption?.trim();
    final poster = video.posterUrl?.trim();
    return SizedBox(
      width: width,
      child: StudentPressable(
        onTap: onTap,
        semanticLabel: video.title,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StudentPhotoBlock(
              height: photoHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (poster != null && poster.isNotEmpty)
                    Image.network(
                      poster,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  const Center(child: StudentPlayMark()),
                ],
              ),
            ),
            const SizedBox(height: RvmSpacing.sm),
            Text(video.title, style: text.titleSmall),
            if (caption != null && caption.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(caption, style: text.labelSmall),
            ],
          ],
        ),
      ),
    );
  }
}
