import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';

class PrivacyPolicyPage extends StatefulWidget {
  const PrivacyPolicyPage({super.key});

  @override
  State<PrivacyPolicyPage> createState() => _PrivacyPolicyPageState();
}

class _PrivacyPolicyPageState extends State<PrivacyPolicyPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        title: Text(
          '개인정보 처리방침',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
          ),
        ),
        backgroundColor: context.bgColor,
        foregroundColor: context.textPrimary,
        scrolledUnderElevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '개인정보 처리방침',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '마지막 업데이트: 2026년 12월 25일',
              style: TextStyle(fontSize: 13, color: context.textMuted),
            ),
            const SizedBox(height: 24),
            _buildSection(
              '1. 개요',
              'ILU(이하 "회사")는 이용자의 개인정보를 소중히 여기며, 「개인정보 보호법」 등 관련 법령을 준수하고 개인정보와 관련한 고충을 원활하게 처리하기 위하여 다음과 같은 개인정보 처리방침을 수립·공개합니다.',
            ),
            const SizedBox(height: 20),
            _buildSection('2. 수집하는 개인정보의 항목 및 수집 방법', '''회사는 서비스 제공을 위해 필요한 최소한의 개인정보를 수집합니다:

• 회원가입·계정: 이메일, 비밀번호(암호화), 닉네임, 이름(또는 소셜 로그인 식별자)
• 프로필·테마: 응원 팀 정보, 프로필 사진, 자기소개
• 직관 기록·티켓북: 경기 정보, 좌석, 티켓 금액, 지출 내역, 한줄평, 업로드 사진
• 야구 네컷(inning film): 사용자가 선택한 사진 및 생성·보관한 이미지, 프레임 설정
• 커뮤니티·모임: 게시물(텍스트·이미지·영상), 댓글, 투표 참여 기록, 직관모임 개설·참여 정보, 채팅 메시지 및 공유 미디어
• 퀴즈·알림: 퀴즈 점수·티어·랭킹 기록, 주요뉴스 관심 키워드, 푸시 알림 수신 설정
• 기기·기술 정보: FCM 푸시 토큰, 앱 버전, OS 버전, 서비스 이용 로그 및 오류 로그
• 광고 관련 정보(동의 시): 광고 식별자(IDFA/AAID), 광고 노출·클릭 기록'''),
            const SizedBox(height: 20),
            _buildSection('3. 기기 권한 이용 안내', '''서비스 이용 과정에서 아래의 선택적 권한을 요청할 수 있으며, 허용하지 않아도 해당 기능을 제외한 서비스 이용이 가능합니다:

• 카메라: 지류 티켓 자동 스캔(OCR) 및 직관 사진 촬영
• 사진첩(갤러리): 야구 네컷 제작, 직관 기록·게시물 사진 첨부 및 결과물 저장
• 알림: 경기/구단 주요뉴스 키워드 속보, 댓글, 직관모임 채팅·공지 푸시 발송
• 앱 추적 투명성(iOS ATT): 맞춤형 광고 제공 및 광고 성과 측정(허용하지 않을 경우 비맞춤형 광고 제공)'''),
            const SizedBox(height: 20),
            _buildSection('4. 개인정보의 이용 목적', '''회사는 수집한 개인정보를 다음의 목적으로만 이용합니다:

• 회원 식별, 계정 인증 및 부정 이용 방지
• 직관 기록, 티켓북, 야구 네컷, 퀴즈·랭킹, 라운지, 직관모임 등 서비스 제공
• 주요뉴스 키워드 속보 및 서비스 공지·알림 발송
• 서비스 품질 개선, 오류 분석 및 이용 통계 산출
• 광고 제공 및 리워드 광고 혜택 지급
• 고객 문의 응대 및 분쟁 처리'''),
            const SizedBox(height: 20),
            _buildSection(
              '5. 개인정보의 제3자 제공 및 처리 위탁',
              '''회사는 이용자의 개인정보를 원칙적으로 외부에 제공하지 않습니다. 다만, 법령에 근거가 있거나 이용자의 사전 동의가 있는 경우, 그리고 안정적인 서비스 운영을 위해 아래 외부 서비스를 활용하는 경우는 예외로 합니다:

• Google Firebase (Authentication, Cloud Firestore, Cloud Storage, Cloud Functions, Cloud Messaging, Analytics): 계정 인증, 데이터 저장, 푸시 알림 및 통계 분석
• Google AdMob: 앱 내 배너·리워드 광고 제공 및 광고 성과 측정
• 소셜 로그인 제공자(Apple, Kakao, Google 등): 간편 로그인 인증 처리''',
            ),
            const SizedBox(height: 20),
            _buildHighlightedSection(
              '6. 개인정보 보호 조치',
              '''• 암호화: 비밀번호는 암호화되어 저장되며, 모든 통신 구간은 HTTPS(TLS)로 보호됩니다.
• 접근 제어: 개인정보 접근 권한을 최소한의 운영 인원으로 제한합니다.
• 정기 점검: 보안 취약점과 접근 규칙(Security Rules)을 정기적으로 점검합니다.
• Firebase 보안: Google Firebase의 보안 정책 및 암호화 인프라를 준수합니다.''',
            ),
            const SizedBox(height: 20),
            _buildSection('7. 개인정보 보유 및 이용 기간', '''• 회원정보: 회원 탈퇴 시 즉시 삭제(단, 관련 법령에 따라 보관이 필요한 경우 해당 기간 보관 후 파기)
• 게시물·댓글·직관 기록·네컷 보관함: 이용자가 직접 삭제하거나 회원 탈퇴 시 지체 없이 파기(백업 데이터는 최대 30일 내 완전 삭제)
• 부정 이용 방지 및 신고 기록: 서비스 악용 방지를 위해 필요한 최소 기간 보관 후 파기'''),
            const SizedBox(height: 20),
            _buildSection('8. 개인정보 주체의 권리 및 행사 방법', '''이용자는 언제든지 아래의 권리를 행사할 수 있습니다:

• 개인정보 열람 및 수정 요청 (앱 내 프로필·설정 메뉴)
• 개인정보 삭제 및 회원 탈퇴 요청 (앱 내 설정 > 계정 탈퇴)
• 개인정보 처리 정지 및 동의 철회 요청 (알림·ATT 권한은 기기 설정에서 언제든 변경 가능)'''),
            const SizedBox(height: 20),
            _buildSection(
              '9. 문의처',
              '''개인정보 처리에 관한 문의, 열람·삭제 요청 및 불편 신고는 아래 연락처로 접수하실 수 있습니다:

• 이메일: khjs7878@naver.com
• 앱 내 "고객센터" / "문의하기" 메뉴''',
            ),
            const SizedBox(height: 40),
            const Center(
              child: Text(
                '본 개인정보 처리방침은 2026년 12월 25일부터 적용됩니다.',
                style: TextStyle(fontSize: 12, color: Color(0xFF999999)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          content,
          style: TextStyle(
            fontSize: 14,
            height: 1.6,
            color: context.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildHighlightedSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: context.isDarkMode
                ? const Color(0xFFFFC107).withValues(alpha: 0.14)
                : const Color(0xFFFFF8E1),
            borderRadius: BorderRadius.circular(5),
            border: const Border(
              left: BorderSide(color: Color(0xFFFFC107), width: 4),
            ),
          ),
          child: Text(
            content,
            style: TextStyle(
              fontSize: 14,
              height: 1.6,
              color: context.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
