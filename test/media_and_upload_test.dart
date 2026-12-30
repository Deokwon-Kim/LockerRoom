import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:lockerroom/provider/upload_provider.dart';
import 'package:lockerroom/utils/media_utils.dart';

void main() {
  group('MediaUtils URL/파일 판별 테스트', () {
    test('isVideoUrl은 쿼리 파라미터와 URL 인코딩이 포함된 동영상 URL을 감지한다', () {
      expect(
        MediaUtils.isVideoUrl(
          'https://firebasestorage.googleapis.com/v0/b/app/o/videos%2Fsample.mp4?alt=media&token=abc',
        ),
        isTrue,
      );
      expect(
        MediaUtils.isVideoUrl('https://cdn.example.com/clip.MOV?v=1'),
        isTrue,
      );
      expect(
        MediaUtils.isVideoUrl('https://cdn.example.com/clip.webm'),
        isTrue,
      );
      expect(
        MediaUtils.isVideoUrl('https://cdn.example.com/photo.jpg?alt=media'),
        isFalse,
      );
      expect(
        MediaUtils.isVideoUrl('https://cdn.example.com/photo.png'),
        isFalse,
      );
    });

    test('isVideoFile은 로컬 파일 확장자를 대소문자 무관하게 판별한다', () {
      expect(MediaUtils.isVideoFile('/tmp/clip.mp4'), isTrue);
      expect(MediaUtils.isVideoFile('/tmp/clip.MOV'), isTrue);
      expect(MediaUtils.isVideoFile('/tmp/clip.m4v'), isTrue);
      expect(MediaUtils.isVideoFile('/tmp/photo.jpeg'), isFalse);
      expect(MediaUtils.isVideoFile('/tmp/photo.webp'), isFalse);
    });

    test('isVideoFromPost는 mediaInfo를 최우선 사용하고 없으면 URL로 판별한다', () {
      final postWithInfo = PostModel(
        id: 'p1',
        text: '테스트',
        mediaUrls: ['https://example.com/no-ext-video', 'https://example.com/a.jpg'],
        mediaInfo: [
          {'type': 'video'},
          {'type': 'image'},
        ],
        userId: 'u1',
        createdAt: DateTime(2026, 12, 30),
        likesCount: 0,
        userNickName: '민지',
        userName: '민지',
        likedBy: const [],
      );

      expect(MediaUtils.isVideoFromPost(postWithInfo, 0), isTrue);
      expect(MediaUtils.isVideoFromPost(postWithInfo, 1), isFalse);
      expect(MediaUtils.isVideoFromPost(postWithInfo, 5), isFalse);

      final postFallback = PostModel(
        id: 'p2',
        text: '폴백 테스트',
        mediaUrls: ['https://example.com/clip.mp4', 'https://example.com/img.png'],
        userId: 'u1',
        createdAt: DateTime(2026, 12, 30),
        likesCount: 0,
        userNickName: '민지',
        userName: '민지',
        likedBy: const [],
      );

      expect(MediaUtils.isVideoFromPost(postFallback, 0), isTrue);
      expect(MediaUtils.isVideoFromPost(postFallback, 1), isFalse);
    });

    test('formatFileSize는 B, KB, MB, GB 단위로 올바르게 포맷팅한다', () {
      expect(MediaUtils.formatFileSize(512), '512 B');
      expect(MediaUtils.formatFileSize(1536), '1.5 KB');
      expect(MediaUtils.formatFileSize(5 * 1024 * 1024), '5.0 MB');
      expect(MediaUtils.formatFileSize(2 * 1024 * 1024 * 1024), '2.0 GB');
    });
  });

  group('VideoDurationExceededException 테스트', () {
    test('toString은 전달된 메시지를 그대로 반환한다', () {
      final ex = VideoDurationExceededException('동영상은 60초 이하만 업로드할 수 있습니다.');
      expect(ex.toString(), '동영상은 60초 이하만 업로드할 수 있습니다.');
    });
  });

  group('UploadProvider 상태 관리 테스트 (사진/동영상 업로드)', () {
    test('사진 목록·카메라·모임ID 설정과 clearDraft/clearAll이 상태를 초기화한다', () {
      final provider = UploadProvider();
      int notifyCount = 0;
      provider.addListener(() => notifyCount++);

      final img1 = File('/tmp/photo1.jpg');
      final img2 = File('/tmp/photo2.jpg');
      final cam = File('/tmp/cam.jpg');

      provider.setImages([img1, img2]);
      provider.setCamera(cam);
      provider.setMeetupId('meetup_1');

      expect(provider.images.length, 2);
      expect(provider.camera?.path, '/tmp/cam.jpg');
      expect(provider.meetupId, 'meetup_1');

      provider.clearDraft();
      expect(provider.images, isEmpty);
      expect(provider.camera, isNull);
      expect(provider.video, isNull);
      expect(provider.meetupId, isNull);

      provider.setImages([img1]);
      provider.clearAll();
      expect(provider.images, isEmpty);
      expect(provider.uploadProgress, 0);
      expect(provider.isUploading, isFalse);
      expect(provider.uploadFailed, isFalse);
      expect(provider.uploadStatusText, isEmpty);
      expect(notifyCount, greaterThanOrEqualTo(5));
    });

    test('초기 캡션은 consumeInitialCaption 호출 시 1회 소비되고 초기화된다', () {
      final provider = UploadProvider();
      provider.setInitialCaption('오늘 잠실 직관!');
      expect(provider.consumeInitialCaption(), '오늘 잠실 직관!');
      expect(provider.consumeInitialCaption(), isNull);
    });

    test('setVideo(null) 호출 시 동영상과 썸네일 및 사전처리 상태가 안전하게 비워진다', () {
      final provider = UploadProvider();
      provider.setVideo(null);
      expect(provider.video, isNull);
      expect(provider.videoThumbnail, isNull);
      expect(provider.isPreProcessingVideo, isFalse);
    });
  });

  group('PostModel 해시태그 병합 테스트', () {
    test('명시 태그와 본문 태그를 중복 없이 합치고 최대 10개로 제한한다', () {
      final merged = PostModel.mergeHashtags(
        '오늘 #두산베어스 #잠실 직관 #승리 #1 #2 #3 #4 #5 #6 #7 #8',
        ['#두산베어스', '직관일기'],
      );

      expect(merged.first, '두산베어스');
      expect(merged, contains('직관일기'));
      expect(merged, contains('잠실'));
      expect(merged.length, 10);
      expect(merged.toSet().length, 10);
    });
  });
}
