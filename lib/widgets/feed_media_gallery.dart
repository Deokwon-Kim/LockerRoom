import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:lockerroom/page/feed/fullscreen_image_viewer.dart';
import 'package:lockerroom/page/feed/fullscreen_video_player.dart';
import 'package:lockerroom/utils/media_utils.dart';
import 'package:lockerroom/widgets/network_video_player.dart';

/// 피드 이미지·동영상을 원본 비율에 맞춰(레터박스 여백 없이) 렌더링하는 공용 갤러리.
/// - 단일 사진: 이미지 자체 비율에 맞춰 너비·높이를 결정하며, 세로 사진도 좌우 여백 없이 둥근 모서리로 표시
/// - 다중 사진: Threads 스타일 가로 스크롤에서 각 사진 비율에 맞는 카드 너비로 나란히 표시
class FeedMediaGallery extends StatefulWidget {
  final PostModel post;
  final Color accentColor;
  final double maxSingleHeight;
  final double multiItemHeight;
  final double borderRadius;

  const FeedMediaGallery({
    super.key,
    required this.post,
    required this.accentColor,
    this.maxSingleHeight = 460,
    this.multiItemHeight = 250,
    this.borderRadius = 16,
  });

  @override
  State<FeedMediaGallery> createState() => _FeedMediaGalleryState();
}

class _FeedMediaGalleryState extends State<FeedMediaGallery> {
  static final Map<String, double> _ratioCache = {};
  static final Set<String> _loadedUrls = {};
  final Set<String> _resolving = {};

  @override
  void initState() {
    super.initState();
    _prefetchRatios();
  }

  @override
  void didUpdateWidget(covariant FeedMediaGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post.mediaUrls != widget.post.mediaUrls) {
      _prefetchRatios();
    }
  }

  void _prefetchRatios() {
    for (int i = 0; i < widget.post.mediaUrls.length; i++) {
      if (MediaUtils.isVideoFromPost(widget.post, i)) continue;
      final url = widget.post.mediaUrls[i];
      if (_ratioCache.containsKey(url) || _resolving.contains(url)) continue;

      _resolving.add(url);
      final stream = CachedNetworkImageProvider(url).resolve(
        ImageConfiguration.empty,
      );
      late ImageStreamListener listener;
      listener = ImageStreamListener(
        (ImageInfo info, bool _) {
          final w = info.image.width.toDouble();
          final h = info.image.height.toDouble();
          if (w > 0 && h > 0) {
            _ratioCache[url] = w / h;
          }
          _loadedUrls.add(url);
          _resolving.remove(url);
          stream.removeListener(listener);
          if (mounted) setState(() {});
        },
        onError: (_, _) {
          _resolving.remove(url);
          stream.removeListener(listener);
        },
      );
      stream.addListener(listener);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.post.mediaUrls.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final double availableWidth = constraints.maxWidth;
        final bool isSingle = widget.post.mediaUrls.length == 1;

        if (isSingle) {
          return _buildSingleMedia(context, availableWidth);
        }
        return _buildMultiMediaStrip(context, availableWidth);
      },
    );
  }

  void _cacheVideoRatio(String url, double ratio) {
    if (ratio <= 0 || !ratio.isFinite) return;
    final prev = _ratioCache[url];
    if (prev != null && (prev - ratio).abs() < 0.01) return;
    _ratioCache[url] = ratio;
    if (mounted) setState(() {});
  }

  Widget _buildSingleMedia(BuildContext context, double availableWidth) {
    final url = widget.post.mediaUrls[0];
    final isVideo = MediaUtils.isVideoFromPost(widget.post, 0);

    if (isVideo) {
      final rawRatio = _ratioCache[url] ?? (4 / 3);
      final clampedRatio = rawRatio.clamp(0.55, 2.0);
      double targetWidth = availableWidth;
      double targetHeight = targetWidth / clampedRatio;

      if (targetHeight > widget.maxSingleHeight) {
        targetHeight = widget.maxSingleHeight;
        targetWidth = targetHeight * clampedRatio;
      }

      return Align(
        alignment: Alignment.centerLeft,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: GestureDetector(
            onTap: () => _openVideo(context, url),
            child: NetworkVideoPlayer(
              videoUrl: url,
              width: targetWidth,
              height: targetHeight,
              fit: BoxFit.cover,
              autoPlay: true,
              muted: true,
              showControls: false,
              onAspectRatioResolved: (ratio) => _cacheVideoRatio(url, ratio),
            ),
          ),
        ),
      );
    }

    final rawRatio = _ratioCache[url] ?? (4 / 3);
    final isTallStrip = rawRatio < 0.55;
    final clampedRatio = rawRatio.clamp(0.24, 2.0);
    double targetWidth = availableWidth;
    double targetHeight = targetWidth / clampedRatio;

    if (targetHeight > widget.maxSingleHeight) {
      targetHeight = widget.maxSingleHeight;
      targetWidth = targetHeight * clampedRatio;
    }

    return Align(
      alignment: isTallStrip ? Alignment.center : Alignment.centerLeft,
      child: GestureDetector(
        onTap: () => _openImageViewer(context, 0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: CachedNetworkImage(
            imageUrl: url,
            width: targetWidth,
            height: targetHeight,
            fit: isTallStrip ? BoxFit.contain : BoxFit.cover,
            fadeInDuration: Duration.zero,
            fadeOutDuration: Duration.zero,
            useOldImageOnUrlChange: true,
            placeholder: (context, _) {
              if (_loadedUrls.contains(url)) {
                return Container(
                  width: targetWidth,
                  height: targetHeight,
                  color: context.surfaceAltColor,
                );
              }
              return Container(
                width: targetWidth,
                height: targetHeight.clamp(160.0, 260.0),
                color: context.surfaceAltColor,
                child: Center(
                  child: CircularProgressIndicator(color: widget.accentColor),
                ),
              );
            },
            errorWidget: (context, _, _) {
              return Container(
                width: targetWidth,
                height: 200,
                color: context.surfaceAltColor,
                child: Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: context.textMuted,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMultiMediaStrip(BuildContext context, double availableWidth) {
    final double itemHeight = widget.multiItemHeight.clamp(200.0, 300.0);

    return SizedBox(
      height: itemHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        cacheExtent: 1200,
        itemCount: widget.post.mediaUrls.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final url = widget.post.mediaUrls[index];
          final isVideo = MediaUtils.isVideoFromPost(widget.post, index);

          if (isVideo) {
            final rawRatio = _ratioCache[url] ?? 0.8;
            final clampedRatio = rawRatio.clamp(0.58, 1.65);
            final videoWidth = (itemHeight * clampedRatio).clamp(
              145.0,
              availableWidth * 0.86,
            );
            return GestureDetector(
              onTap: () => _openVideo(context, url),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(widget.borderRadius - 2),
                child: NetworkVideoPlayer(
                  videoUrl: url,
                  width: videoWidth,
                  height: itemHeight,
                  fit: BoxFit.cover,
                  autoPlay: true,
                  muted: true,
                  showControls: false,
                  onAspectRatioResolved: (ratio) =>
                      _cacheVideoRatio(url, ratio),
                ),
              ),
            );
          }

          final rawRatio = _ratioCache[url] ?? 0.8;
          final clampedRatio = rawRatio.clamp(0.58, 1.65);
          final double itemWidth = (itemHeight * clampedRatio).clamp(
            145.0,
            availableWidth * 0.86,
          );

          return GestureDetector(
            onTap: () => _openImageViewer(context, index),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.borderRadius - 2),
              child: CachedNetworkImage(
                imageUrl: url,
                width: itemWidth,
                height: itemHeight,
                fit: BoxFit.cover,
                fadeInDuration: Duration.zero,
                fadeOutDuration: Duration.zero,
                useOldImageOnUrlChange: true,
                placeholder: (context, _) {
                  if (_loadedUrls.contains(url)) {
                    return Container(
                      width: itemWidth,
                      height: itemHeight,
                      color: context.surfaceAltColor,
                    );
                  }
                  return Container(
                    width: itemWidth,
                    height: itemHeight,
                    color: context.surfaceAltColor,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: widget.accentColor,
                      ),
                    ),
                  );
                },
                errorWidget: (context, _, _) {
                  return Container(
                    width: itemWidth,
                    height: itemHeight,
                    color: context.surfaceAltColor,
                    child: Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: context.textMuted,
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  void _openImageViewer(BuildContext context, int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '이미지_뷰어'),
        builder: (_) => FullscreenImageViewer(
          imageUrls: widget.post.mediaUrls,
          initialIndex: index,
        ),
      ),
    );
  }

  void _openVideo(BuildContext context, String url) {
    Navigator.push(
      context,
      MaterialPageRoute(settings: const RouteSettings(name: '비디오_플레이어'), builder: (_) => FullscreenVideoPlayer(videoUrl: url)),
    );
  }
}
