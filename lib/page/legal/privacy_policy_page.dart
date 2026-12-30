import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final bg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF9FAFC);
    final surface = isDark ? const Color(0xFF162138) : Colors.white;
    final surfaceAlt = isDark ? const Color(0xFF1F2D4A) : const Color(0xFFF1F5F9);
    final border = isDark ? const Color(0xFF2A3A5C) : const Color(0xFFE2E8F0);
    final ink = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0D1526);
    final body = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text(
          '개인정보 처리방침',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: ink,
            letterSpacing: -0.3,
          ),
        ),
        backgroundColor: surface,
        foregroundColor: ink,
        scrolledUnderElevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: border),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 28),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: muted,
                  ),
                  children: const [
                    TextSpan(
                      text: 'ilu',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    TextSpan(text: ' PRIVACY POLICY'),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '개인정보 처리방침',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: ink,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  Text(
                    '시행일: 2026년 12월 25일',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
                  Text(
                    '최종 업데이트: 2026년 12월 25일',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
                ],
              ),
              _buildSection(
                title: '1. 개요',
                border: border,
                ink: ink,
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 14, height: 1.72, color: body),
                    children: const [
                      TextSpan(
                        text: 'ilu',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      TextSpan(
                        text:
                            '(이하 "회사")는 이용자의 개인정보를 소중히 여기며, 「개인정보 보호법」 등 관련 법령을 준수하고 개인정보와 관련한 고충을 원활하게 처리하기 위하여 다음과 같은 개인정보 처리방침을 수립·공개합니다.',
                      ),
                    ],
                  ),
                ),
              ),
              _buildSection(
                title: '2. 수집하는 개인정보의 항목 및 수집 방법',
                border: border,
                ink: ink,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '회사는 서비스 제공을 위해 필요한 최소한의 개인정보를 수집합니다.',
                      style: TextStyle(fontSize: 14, height: 1.72, color: body),
                    ),
                    const SizedBox(height: 10),
                    _buildBulletList(
                      ink: ink,
                      body: body,
                      items: const [
                        ('회원가입·계정', '이메일, 비밀번호(암호화), 닉네임, 이름(또는 소셜 로그인 식별자)'),
                        ('프로필·테마', '응원 팀 정보, 프로필 사진, 자기소개'),
                        ('직관 기록·티켓북', '경기 정보, 좌석, 티켓 금액, 지출 내역, 한줄평, 업로드 사진'),
                        ('야구 네컷(inning film)', '사용자가 선택한 사진 및 생성·보관한 이미지, 프레임 설정'),
                        ('커뮤니티·모임', '게시물(텍스트·이미지·영상), 댓글, 투표 참여 기록, 직관모임 개설·참여 정보, 채팅 메시지 및 공유 미디어'),
                        ('퀴즈·알림', '퀴즈 점수·티어·랭킹 기록, 주요뉴스 관심 키워드, 푸시 알림 수신 설정'),
                        ('기기·기술 정보', 'FCM 푸시 토큰, 앱 버전, OS 버전, 서비스 이용 로그 및 오류 로그'),
                        ('광고 관련 정보(동의 시)', '광고 식별자(IDFA/AAID), 광고 노출·클릭 기록'),
                      ],
                    ),
                  ],
                ),
              ),
              _buildSection(
                title: '3. 기기 권한 이용 안내',
                border: border,
                ink: ink,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '서비스 이용 과정에서 아래의 선택적 권한을 요청할 수 있으며, 허용하지 않아도 해당 기능을 제외한 서비스 이용이 가능합니다.',
                      style: TextStyle(fontSize: 14, height: 1.72, color: body),
                    ),
                    const SizedBox(height: 10),
                    _buildBulletList(
                      ink: ink,
                      body: body,
                      items: const [
                        ('카메라', '지류 티켓 자동 스캔(OCR) 및 직관 사진 촬영'),
                        ('사진첩(갤러리)', '야구 네컷 제작, 직관 기록·게시물 사진 첨부 및 결과물 저장'),
                        ('알림', '경기/구단 주요뉴스 키워드 속보, 댓글, 직관모임 채팅·공지 푸시 발송'),
                        ('앱 추적 투명성(iOS ATT)', '맞춤형 광고 제공 및 광고 성과 측정(허용하지 않을 경우 비맞춤형 광고 제공)'),
                      ],
                    ),
                  ],
                ),
              ),
              _buildSection(
                title: '4. 개인정보의 이용 목적',
                border: border,
                ink: ink,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '회사는 수집한 개인정보를 다음의 목적으로만 이용합니다.',
                      style: TextStyle(fontSize: 14, height: 1.72, color: body),
                    ),
                    const SizedBox(height: 10),
                    _buildPlainBulletList(
                      body: body,
                      items: const [
                        '회원 식별, 계정 인증 및 부정 이용 방지',
                        '직관 기록, 티켓북, 야구 네컷, 퀴즈·랭킹, 라운지, 직관모임 등 서비스 제공',
                        '주요뉴스 키워드 속보 및 서비스 공지·알림 발송',
                        '서비스 품질 개선, 오류 분석 및 이용 통계 산출',
                        '광고 제공 및 리워드 광고 혜택 지급',
                        '고객 문의 응대 및 분쟁 처리',
                      ],
                    ),
                  ],
                ),
              ),
              _buildSection(
                title: '5. 개인정보의 제3자 제공 및 처리 위탁',
                border: border,
                ink: ink,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '회사는 이용자의 개인정보를 원칙적으로 외부에 제공하지 않습니다. 다만, 법령에 근거가 있거나 이용자의 사전 동의가 있는 경우, 그리고 안정적인 서비스 운영을 위해 아래 외부 서비스를 활용하는 경우는 예외로 합니다.',
                      style: TextStyle(fontSize: 14, height: 1.72, color: body),
                    ),
                    const SizedBox(height: 10),
                    _buildBulletList(
                      ink: ink,
                      body: body,
                      items: const [
                        (
                          'Google Firebase (Authentication, Cloud Firestore, Cloud Storage, Cloud Functions, Cloud Messaging, Analytics)',
                          '계정 인증, 데이터 저장, 푸시 알림 및 통계 분석',
                        ),
                        ('Google AdMob', '앱 내 배너·리워드 광고 제공 및 광고 성과 측정'),
                        ('소셜 로그인 제공자(Apple, Kakao, Google 등)', '간편 로그인 인증 처리'),
                      ],
                    ),
                  ],
                ),
              ),
              _buildSection(
                title: '6. 개인정보 보호 조치',
                border: border,
                ink: ink,
                child: Container(
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: border),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(width: 4, color: ink),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                            child: _buildBulletList(
                              ink: ink,
                              body: body,
                              items: const [
                                ('암호화', '비밀번호는 암호화되어 저장되며, 모든 통신 구간은 HTTPS(TLS)로 보호됩니다.'),
                                ('접근 제어', '개인정보 접근 권한을 최소한의 운영 인원으로 제한합니다.'),
                                ('정기 점검', '보안 취약점과 접근 규칙(Security Rules)을 정기적으로 점검합니다.'),
                                ('Firebase 보안', 'Google Firebase의 보안 정책 및 암호화 인프라를 준수합니다.'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _buildSection(
                title: '7. 개인정보 보유 및 이용 기간',
                border: border,
                ink: ink,
                child: _buildBulletList(
                  ink: ink,
                  body: body,
                  items: const [
                    ('회원정보', '회원 탈퇴 시 즉시 삭제(단, 관련 법령에 따라 보관이 필요한 경우 해당 기간 보관 후 파기)'),
                    ('게시물·댓글·직관 기록·네컷 보관함', '이용자가 직접 삭제하거나 회원 탈퇴 시 지체 없이 파기(백업 데이터는 최대 30일 내 완전 삭제)'),
                    ('부정 이용 방지 및 신고 기록', '서비스 악용 방지를 위해 필요한 최소 기간 보관 후 파기'),
                  ],
                ),
              ),
              _buildSection(
                title: '8. 개인정보 주체의 권리 및 행사 방법',
                border: border,
                ink: ink,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '이용자는 언제든지 아래의 권리를 행사할 수 있습니다.',
                      style: TextStyle(fontSize: 14, height: 1.72, color: body),
                    ),
                    const SizedBox(height: 10),
                    _buildPlainBulletList(
                      body: body,
                      items: const [
                        '개인정보 열람 및 수정 요청 (앱 내 프로필·설정 메뉴)',
                        '개인정보 삭제 및 회원 탈퇴 요청 (앱 내 설정 > 계정 탈퇴)',
                        '개인정보 처리 정지 및 동의 철회 요청 (알림·ATT 권한은 기기 설정에서 언제든 변경 가능)',
                      ],
                    ),
                  ],
                ),
              ),
              _buildSection(
                title: '9. 문의처',
                border: border,
                ink: ink,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '개인정보 처리에 관한 문의, 열람·삭제 요청 및 불편 신고는 아래 연락처로 접수하실 수 있습니다.',
                      style: TextStyle(fontSize: 14, height: 1.72, color: body),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: surfaceAlt,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '이메일: khjs7878@naver.com',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '앱 내 경로: 설정 > 고객센터 / 문의하기',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: body,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Divider(height: 1, color: border),
              const SizedBox(height: 20),
              Center(
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 12.5, color: muted),
                    children: [
                      const TextSpan(text: '본 개인정보 처리방침은 '),
                      TextSpan(
                        text: '2026년 12월 25일',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                      const TextSpan(text: '부터 적용됩니다.'),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required Color border,
    required Color ink,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.only(top: 24),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: border))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: ink,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _buildBulletList({
    required Color ink,
    required Color body,
    required List<(String, String)> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 9, right: 9),
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: body,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 14, height: 1.65, color: body),
                    children: [
                      TextSpan(
                        text: '${items[i].$1}: ',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      TextSpan(text: items[i].$2),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildPlainBulletList({
    required Color body,
    required List<String> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 7),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 9, right: 9),
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: body,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  items[i],
                  style: TextStyle(fontSize: 14, height: 1.65, color: body),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
