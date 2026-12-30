import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';

class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});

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
    final danger = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text(
          '이용약관',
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
                    TextSpan(text: ' TERMS OF SERVICE'),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: ink,
                  ),
                  children: const [
                    TextSpan(
                      text: 'ilu',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    TextSpan(text: ' 이용약관'),
                  ],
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
                title: '서문',
                border: border,
                ink: ink,
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 14, height: 1.72, color: body),
                    children: const [
                      TextSpan(text: '본 이용약관은 '),
                      TextSpan(
                        text: 'ilu',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      TextSpan(
                        text:
                            '(이하 "회사")가 제공하는 모바일 애플리케이션 및 관련 서비스의 이용에 관하여 회사와 이용자 간의 권리, 의무 및 책임사항을 규정합니다. 이용자는 본 약관에 동의함으로써 서비스를 이용할 수 있습니다.',
                      ),
                    ],
                  ),
                ),
              ),
              _buildSection(
                title: '제1조 서비스의 정의',
                border: border,
                ink: ink,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.72,
                          color: body,
                        ),
                        children: const [
                          TextSpan(text: '"서비스"는 '),
                          TextSpan(
                            text: 'ilu',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          TextSpan(
                            text: ' 모바일 애플리케이션을 통해 제공되는 모든 기능을 의미하며, 다음을 포함합니다.',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildBulletList(
                      body: body,
                      items: const [
                        [TextSpan(text: '야구 네컷 스튜디오(inning film) 및 보관함')],
                        [TextSpan(text: '지류 티켓 자동 스캔(OCR) 및 디지털 티켓북')],
                        [TextSpan(text: '직관 기록, 승률·지출 분석, 구장 도장깨기 및 리캡')],
                        [TextSpan(text: '3아웃 서바이벌 야구 퀴즈, 오늘의 1구 승부 및 랭킹·어워드')],
                        [
                          TextSpan(
                            text: 'ilu',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          TextSpan(text: ' 라운지(커뮤니티 피드, 좌석 시야 공유, 오늘의 투표)'),
                        ],
                        [TextSpan(text: '직관모임 개설·참여, 실시간 채팅 및 투표·미디어 공유')],
                        [TextSpan(text: 'KBO 10개 구단·대한민국 대표팀 테마, 경기 일정 및 구단 주요뉴스')],
                        [TextSpan(text: '댓글, 좋아요, 팔로우/팔로워 및 키워드 맞춤 푸시 알림')],
                        [TextSpan(text: '서비스 내 리워드 광고 제공 및 고객 지원')],
                      ],
                    ),
                  ],
                ),
              ),
              _buildSection(
                title: '제2조 계정 및 비밀번호',
                border: border,
                ink: ink,
                child: _buildNumberedList(
                  body: body,
                  ink: ink,
                  items: const [
                    '이용자가 회원가입 시 제공한 정보는 정확하고 진실되어야 합니다.',
                    '이용자는 자신의 계정과 비밀번호에 대한 모든 책임을 집니다.',
                    '계정의 부정 이용, 비밀번호 유출에 대해서는 회사가 책임을 지지 않습니다.',
                  ],
                ),
              ),
              _buildSection(
                title: '제3조 금지 행위',
                border: border,
                ink: ink,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '이용자는 다음의 행위를 하지 않아야 합니다.',
                      style: TextStyle(fontSize: 14, height: 1.72, color: body),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: border),
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(width: 4, color: danger),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildBulletList(
                                      body: body,
                                      items: const [
                                        [TextSpan(text: '불법적인 콘텐츠 업로드 (아동학대, 폭력, 음란물 등)')],
                                        [TextSpan(text: '타인의 개인정보 도용 및 계정 탈취')],
                                        [TextSpan(text: '저작권, 초상권, 명예권, 프라이버시권 침해')],
                                        [TextSpan(text: '스팸, 광고성 콘텐츠 게시')],
                                        [TextSpan(text: '타인에 대한 명예훼손, 모욕, 협박')],
                                        [TextSpan(text: '혐오 표현, 차별 발언')],
                                        [TextSpan(text: '불법 거래 중개')],
                                        [TextSpan(text: '서비스 정상 작동 방해')],
                                        [TextSpan(text: '해킹, 악성 소프트웨어 배포')],
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      '위반 시 경고, 게시물 삭제, 계정 정지, 영구 차단 등의 조치가 취해질 수 있습니다.',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        height: 1.55,
                                        color: danger,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _buildSection(
                title: '제4조 콘텐츠 및 저작권',
                border: border,
                ink: ink,
                child: _buildNumberedList(
                  body: body,
                  ink: ink,
                  items: const [
                    '이용자가 게시한 콘텐츠는 이용자의 저작물입니다.',
                    '회사는 이용자의 콘텐츠를 서비스 운영 목적으로만 사용할 수 있습니다.',
                    '저작권 침해 신고는 이메일 또는 앱 내 고객센터를 통해 제출할 수 있습니다.',
                    '타인의 콘텐츠를 무단 도용하면 법적 책임을 질 수 있습니다.',
                  ],
                ),
              ),
              _buildSection(
                title: '제5조 신고 및 조치',
                border: border,
                ink: ink,
                child: _buildNumberedList(
                  body: body,
                  ink: ink,
                  items: const [
                    '이용자는 부적절한 콘텐츠를 신고할 수 있습니다.',
                    '회사는 신고된 콘텐츠를 검토하여 필요한 조치를 합니다.',
                    '신고자의 정보는 보호되며, 허위 신고는 조치의 대상이 될 수 있습니다.',
                  ],
                ),
              ),
              _buildSection(
                title: '제6조 광고 및 선택적 기능',
                border: border,
                ink: ink,
                child: _buildNumberedList(
                  body: body,
                  ink: ink,
                  items: const [
                    '회사는 서비스 운영 및 무료 기능 제공을 위해 Google AdMob 등 제3자 광고 서비스를 통해 배너 또는 리워드 광고를 제공할 수 있습니다.',
                    '리워드 광고 시청에 따른 혜택(예: 추가 이용 기회, 프레임 잠금 해제 등)은 앱 내 안내된 기준에 따라 제공되며, 네트워크 상태나 광고 재고 상황에 따라 일시적으로 제공되지 않을 수 있습니다.',
                    'iOS의 앱 추적 투명성(ATT) 허용 여부는 이용자가 직접 선택할 수 있으며, 허용하지 않더라도 기본 서비스 이용에는 제한이 없습니다.',
                  ],
                ),
              ),
              _buildSection(
                title: '제7조 직관모임 규정',
                border: border,
                ink: ink,
                child: _buildNumberedList(
                  body: body,
                  ink: ink,
                  items: const [
                    '직관모임은 이용자 간의 자율적인 오프라인 만남을 목적으로 합니다.',
                    '회사는 모임의 장소를 제공하거나 주최하는 주체가 아니며, 이용자 간의 만남과 그 결과에 대해 어떠한 법적 책임도 지지 않습니다.',
                    '이용자는 오프라인 만남 시 안전에 주의해야 하며, 범죄 행위, 금전 요구, 불법 행위 권유 등을 엄격히 금지합니다.',
                    '모임 내에서의 분쟁이나 사고는 당사자 간의 해결을 원칙으로 합니다.',
                  ],
                ),
              ),
              _buildSection(
                title: '제8조 외부 뉴스 및 OCR 인식 안내',
                border: border,
                ink: ink,
                child: _buildNumberedList(
                  body: body,
                  ink: ink,
                  items: const [
                    '구단 주요뉴스 및 경기 일정 등 일부 정보는 외부 RSS 및 공개 자료를 기반으로 제공되며, 원문 기사의 저작권은 해당 언론사에 귀속됩니다.',
                    '지류 티켓 자동 스캔(OCR) 결과는 촬영 환경·빛 반사·구김 등에 따라 오인식이 발생할 수 있으므로, 저장 전 이용자가 직접 정보를 확인·수정해야 합니다.',
                  ],
                ),
              ),
              _buildSection(
                title: '제9조 서비스 중단 및 회원 탈퇴',
                border: border,
                ink: ink,
                child: _buildNumberedList(
                  body: body,
                  ink: ink,
                  items: const [
                    '회사는 시스템 점검·업데이트·장애 등 운영상 필요시 서비스를 일시 중단할 수 있습니다.',
                    '이용자는 언제든지 앱 내 설정 메뉴를 통해 회원 탈퇴를 요청할 수 있습니다.',
                    '이용자가 약관을 위반하면 경고, 게시물 삭제, 이용 정지 또는 영구 차단 조치가 취해질 수 있습니다.',
                    '서비스 종료 시 축적된 데이터는 사전 안내 후 관련 법령에 따라 처리됩니다.',
                  ],
                ),
              ),
              _buildSection(
                title: '제10조 면책 조항',
                border: border,
                ink: ink,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildNumberedList(
                      body: body,
                      ink: ink,
                      items: const ['회사는 다음의 경우에 대해 책임을 지지 않습니다.'],
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(left: 18),
                      child: _buildBulletList(
                        body: body,
                        items: const [
                          [TextSpan(text: '천재지변, 긴급사태 등으로 인한 서비스 중단')],
                          [TextSpan(text: '이용자의 기기 오류, 네트워크 문제')],
                          [TextSpan(text: '서비스 이용으로 인한 간접적 손실')],
                          [TextSpan(text: '이용자 간의 오프라인 만남 결과 및 개인 간 분쟁')],
                          [TextSpan(text: '제3자의 불법 행위로 인한 피해')],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildNumberedList(
                      body: body,
                      ink: ink,
                      startIndex: 2,
                      items: const [
                        '본 서비스는 "있는 그대로" 제공되며, 회사는 명시적 또는 암묵적 보증을 하지 않습니다.',
                      ],
                    ),
                  ],
                ),
              ),
              _buildSection(
                title: '제11조 분쟁 해결',
                border: border,
                ink: ink,
                child: _buildNumberedList(
                  body: body,
                  ink: ink,
                  items: const [
                    '본 약관과 관련된 분쟁은 대한민국 법률에 따라 처리됩니다.',
                    '회사와 이용자 간의 분쟁은 협의로 우선 해결합니다.',
                    '협의가 불가능한 경우, 한국소비자원 또는 관할 법원에 의뢰합니다.',
                  ],
                ),
              ),
              _buildSection(
                title: '제12조 약관의 변경',
                border: border,
                ink: ink,
                child: _buildNumberedList(
                  body: body,
                  ink: ink,
                  items: const [
                    '회사는 법령의 변경이나 서비스 운영상 필요시 약관을 변경할 수 있습니다.',
                    '약관 변경 시 최소 7일 전(이용자에게 불리한 중요한 변경은 30일 전) 앱 내 공지사항 등을 통해 안내합니다.',
                    '이용자가 변경된 약관에 동의하지 않으면 서비스 이용을 중단하고 탈퇴할 수 있습니다.',
                    '변경된 약관 시행 이후에도 서비스를 계속 이용하는 경우, 동의한 것으로 간주합니다.',
                  ],
                ),
              ),
              _buildSection(
                title: '제13조 고객 지원',
                border: border,
                ink: ink,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '고객지원 관련 문의사항은 다음 경로로 접수하실 수 있습니다.',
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
                            '앱 내 경로: 설정 > 고객센터 / 문의하기',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: body,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '이메일: khjs7878@naver.com',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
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
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '중요 안내',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: ink,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '본 약관에 동의하지 않으면 서비스를 이용할 수 없습니다. 의문사항이 있으시면 언제든지 고객센터 또는 이메일로 문의해 주시기 바랍니다.',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        height: 1.65,
                                        color: body,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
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
                      const TextSpan(text: '본 이용약관은 '),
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
    required Color body,
    required List<List<InlineSpan>> items,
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
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 14, height: 1.65, color: body),
                    children: items[i],
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildNumberedList({
    required Color body,
    required Color ink,
    required List<String> items,
    int startIndex = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                child: Text(
                  '${startIndex + i}.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.65,
                    color: ink,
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
