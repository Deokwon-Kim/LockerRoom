import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lockerroom/provider/upload_provider.dart';
import 'package:video_player/video_player.dart';

class UploadPreviewItem {
  final File file;
  final bool isVideo;
  final bool isCamera;
  final Uint8List? thumbnail;

  const UploadPreviewItem({
    required this.file,
    required this.isVideo,
    this.isCamera = false,
    this.thumbnail,
  });

  String get badgeLabel => isVideo ? 'VIDEO' : (isCamera ? 'CAM' : 'PHOTO');
}

class UploadMediaPreviewPage extends StatefulWidget {
  final List<UploadPreviewItem> initialItems;
  final int initialIndex;
  final UploadProvider provider;

  const UploadMediaPreviewPage({
    super.key,
    required this.initialItems,
    required this.initialIndex,
    required this.provider,
  });

  static Future<void> open(
    BuildContext context, {
    required UploadProvider provider,
    required int initialIndex,
  }) {
    final items = <UploadPreviewItem>[
      for (final img in provider.images)
        UploadPreviewItem(file: img, isVideo: false),
      if (provider.video != null)
        UploadPreviewItem(
          file: provider.video!,
          isVideo: true,
          thumbnail: provider.videoThumbnail,
        ),
      if (provider.camera != null)
        UploadPreviewItem(
          file: provider.camera!,
          isVideo: false,
          isCamera: true,
        ),
    ];
    if (items.isEmpty) return Future.value();
    final safeIndex = initialIndex.clamp(0, items.length - 1);
    return Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        settings: const RouteSettings(name: '업로드_미디어_미리보기'),
        builder: (_) => UploadMediaPreviewPage(
          initialItems: items,
          initialIndex: safeIndex,
          provider: provider,
        ),
      ),
    );
  }

  @override
  State<UploadMediaPreviewPage> createState() => _UploadMediaPreviewPageState();
}

class _UploadMediaPreviewPageState extends State<UploadMediaPreviewPage> {
  static const Color _bg = Color(0xFF0B1120);
  static const Color _surface = Color(0xFF162138);
  static const Color _border = Color(0xFF2A3A5C);

  late List<UploadPreviewItem> _items;
  late PageController _pageController;
  late int _currentIndex;

  final Map<String, VideoPlayerController> _videoControllers = {};
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _items = List<UploadPreviewItem>.from(widget.initialItems);
    _currentIndex = widget.initialIndex.clamp(0, _items.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
    _ensureVideoController(_items[_currentIndex]);
  }

  @override
  void dispose() {
    for (final c in _videoControllers.values) {
      c.dispose();
    }
    _videoControllers.clear();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _ensureVideoController(UploadPreviewItem item) async {
    if (!item.isVideo) return;
    final key = item.file.path;
    if (_videoControllers.containsKey(key)) return;
    final controller = VideoPlayerController.file(item.file);
    _videoControllers[key] = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(_isMuted ? 0.0 : 1.0);
      controller.addListener(_onVideoTick);
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() {});
    }
  }

  void _onVideoTick() {
    if (mounted) setState(() {});
  }

  void _pauseAllVideos() {
    for (final c in _videoControllers.values) {
      if (c.value.isInitialized && c.value.isPlaying) {
        c.pause();
      }
    }
  }

  void _onPageChanged(int index) {
    _pauseAllVideos();
    setState(() => _currentIndex = index);
    _ensureVideoController(_items[index]);
  }

  void _togglePlay(UploadPreviewItem item) {
    final c = _videoControllers[item.file.path];
    if (c == null || !c.value.isInitialized) return;
    if (c.value.isPlaying) {
      c.pause();
    } else {
      c.play();
    }
    setState(() {});
  }

  void _toggleMute(UploadPreviewItem item) {
    _isMuted = !_isMuted;
    final c = _videoControllers[item.file.path];
    if (c != null && c.value.isInitialized) {
      c.setVolume(_isMuted ? 0.0 : 1.0);
    }
    setState(() {});
  }

  void _deleteCurrent() {
    if (_items.isEmpty) return;
    final item = _items[_currentIndex];
    _pauseAllVideos();

    if (item.isVideo) {
      widget.provider.setVideo(null);
      final c = _videoControllers.remove(item.file.path);
      c?.removeListener(_onVideoTick);
      c?.dispose();
    } else if (item.isCamera) {
      widget.provider.setCamera(null);
    } else {
      final updated = List<File>.from(widget.provider.images)
        ..removeWhere((f) => f.path == item.file.path);
      widget.provider.setImages(updated);
    }

    setState(() {
      _items.removeAt(_currentIndex);
      if (_items.isEmpty) {
        Navigator.of(context).pop();
        return;
      }
      if (_currentIndex >= _items.length) {
        _currentIndex = _items.length - 1;
      }
      _pageController.jumpToPage(_currentIndex);
      _ensureVideoController(_items[_currentIndex]);
    });
  }

  String _fmtDuration(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();
    final current = _items[_currentIndex];
    final currentController = current.isVideo
        ? _videoControllers[current.file.path]
        : null;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            // 상단 바
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFF1E293B))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Material(
                    color: _surface,
                    shape: const CircleBorder(
                      side: BorderSide(color: Color(0xFF334155)),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        '${_currentIndex + 1} / ${_items.length}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          current.badgeLabel,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: Color(0xFF0D1526),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Material(
                    color: _surface,
                    shape: const CircleBorder(
                      side: BorderSide(color: Color(0xFF7F1D1D)),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _deleteCurrent,
                      child: const SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFF87171),
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // 중앙 PageView
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _items.length,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) {
                  final item = _items[index];
                  if (item.isVideo) {
                    return _buildVideoStage(item);
                  }
                  return Center(
                    child: InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 3.5,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.file(
                            item.file,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            // 동영상 컨트롤 바
            if (current.isVideo &&
                currentController != null &&
                currentController.value.isInitialized)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _togglePlay(current),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          currentController.value.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: const Color(0xFF0D1526),
                          size: 19,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: VideoProgressIndicator(
                        currentController,
                        allowScrubbing: true,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        colors: const VideoProgressColors(
                          playedColor: Colors.white,
                          bufferedColor: Color(0xFF475569),
                          backgroundColor: Color(0xFF334155),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${_fmtDuration(currentController.value.position)} / ${_fmtDuration(currentController.value.duration)}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFCBD5E1),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _toggleMute(current),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: _bg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF334155)),
                        ),
                        child: Icon(
                          _isMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // 하단 썸네일 스트립
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFF1E293B))),
              ),
              child: SizedBox(
                height: 58,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    final isActive = index == _currentIndex;
                    return GestureDetector(
                      onTap: () {
                        _pageController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOut,
                        );
                      },
                      child: Container(
                        width: 58,
                        height: 58,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: _surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isActive ? Colors.white : _border,
                            width: isActive ? 2 : 1,
                          ),
                        ),
                        child: item.isVideo
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (item.thumbnail != null &&
                                      item.thumbnail!.isNotEmpty)
                                    Image.memory(
                                      item.thumbnail!,
                                      fit: BoxFit.cover,
                                    )
                                  else
                                    const Icon(
                                      Icons.videocam_rounded,
                                      color: Colors.white70,
                                      size: 20,
                                    ),
                                  const Center(
                                    child: Icon(
                                      Icons.play_circle_fill_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ),
                                ],
                              )
                            : Image.file(item.file, fit: BoxFit.cover),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoStage(UploadPreviewItem item) {
    final c = _videoControllers[item.file.path];
    if (c == null || !c.value.isInitialized) {
      return Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (item.thumbnail != null && item.thumbnail!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.memory(item.thumbnail!, fit: BoxFit.contain),
                ),
              ),
            const CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2.5,
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: () => _togglePlay(item),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: c.value.aspectRatio,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  VideoPlayer(c),
                  if (!c.value.isPlaying)
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D1526).withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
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
