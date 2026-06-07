import 'package:dental_ai_mobile/domain/segmentation_result.dart';
import 'package:flutter/material.dart';

class ImagePanel extends StatelessWidget {
  const ImagePanel({super.key, required this.result});

  final SegmentationResult? result;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final result = this.result;

    return AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colorScheme.outlineVariant),
          color: colorScheme.surfaceContainerHighest,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: result == null
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.add_photo_alternate_outlined, size: 44),
                      SizedBox(height: 8),
                      Text('No image selected'),
                    ],
                  ),
                )
              : Image.memory(
                  result.overlayPngBytes,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
        ),
      ),
    );
  }
}
