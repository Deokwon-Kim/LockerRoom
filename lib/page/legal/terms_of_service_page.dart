import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';

class TermsOfServicePage extends StatefulWidget {
  const TermsOfServicePage({super.key});

  @override
  State<TermsOfServicePage> createState() => _TermsOfServicePageState();
}

class _TermsOfServicePageState extends State<TermsOfServicePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        title: Text(
          '이용약관',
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
              'ILU 이용약관',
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
              '서문',
              '본 이용약관은 ILU(이하 "회사")가 제공하는 모바일 애플리케이션 및 관련 서비스의 이용에 관하여 회사와 이용자 간의 권리, 의무 및 책임사항을 규정합니다. 이용자는 본 약관에 동의함으로써 서비스를 이용할 수 있습니다.',
            ),
            const SizedBox(height: 20),
            _buildSection(
              '제1조 서비스의 정의',
              '''"서비스"는 ILU 모바일 애플리케이션을 통해 제공되는 모든 기능을 의미하며, 다음을 포함합니다:

• 야구 네컷 스튜디오(inning film) 및 보관함
• 지류 티켓 자동 스캔(OCR) 및 디지털 티켓북
• 직관 기록, 승률·지출 분석, 구장 도장깨기 및 리캡
• 3아웃 서바이벌 야구 퀴즈, 오늘의 1구 승부 및 랭킹·어워드
• ilu 라운지(커뮤니티 피드, 좌석 시야 공유, 오늘의 투표)
• 직관모임 개설·참여, 실시간 채팅 및 투표·미디어 공유
• KBO 10개 구단·대한민국 대표팀 테마, 경기 일정 및 구단 주요뉴스
• 댓글, 좋아요, 팔로우/팔로워 및 키워드 맞춤 푸시 알림
• 서비스 내 리워드 광고 제공 및 고객 지원''',
            ),
            const SizedBox(height: 20),
            _buildSection(
              '제2조 계정 및 비밀번호',
              '''1. 이용자가 회원가입 시 제공한 정보는 정확하고 진실되어야 합니다.
2. 이용자는 자신의 계정과 비밀번호에 대한 모든 책임을 집니다.
3. 계정의 부정 이용, 비밀번호 유출에 대해서는 회사가 책임을 지지 않습니다.''',
            ),
            const SizedBox(height: 20),
            _buildWarningSection('제3조 금지 행위', '''이용자는 다음의 행위를 하지 않아야 합니다:

• 불법적인 콘텐츠 업로드 (아동학대, 폭력, 음란물 등)
• 타인의 개인정보 도용 및 계정 탈취
• 저작권, 초상권, 명예권, 프라이버시권 침해
• 스팸, 광고성 콘텐츠 게시
• 타인에 대한 명예훼손, 모욕, 협박
• 혐오 표현, 차별 발언
• 불법 거래 중개
• 서비스 정상 작동 방해
• 해킹, 악성 소프트웨어 배포

위반 시 경고, 게시물 삭제, 계정 정지, 영구 차단 등의 조치가 취해질 수 있습니다.'''),
            const SizedBox(height: 20),
            _buildSection('제4조 콘텐츠 및 저작권', '''1. 이용자가 게시한 콘텐츠는 이용자의 저작물입니다.
2. 회사는 이용자의 콘텐츠를 서비스 운영 목적으로만 사용할 수 있습니다.
3. 저작권 침해 신고는 이메일 또는 앱 내 고객센터를 통해 제출할 수 있습니다.
4. 타인의 콘텐츠를 무단 도용하면 법적 책임을 질 수 있습니다.'''),
            const SizedBox(height: 20),
            _buildSection('제5조 신고 및 조치', '''1. 이용자는 부적절한 콘텐츠를 신고할 수 있습니다.
2. 회사는 신고된 콘텐츠를 검토하여 필요한 조치를 합니다.
3. 신고자의 정보는 보호되며, 허위 신고는 조치의 대상이 될 수 있습니다.'''),
            const SizedBox(height: 20),
            _buildSection(
              '제6조 광고 및 선택적 기능',
              '''1. 회사는 서비스 운영 및 무료 기능 제공을 위해 Google AdMob 등 제3자 광고 서비스를 통해 배너 또는 리워드 광고를 제공할 수 있습니다.
2. 리워드 광고 시청에 따른 혜택(예: 추가 이용 기회, 프레임 잠금 해제 등)은 앱 내 안내된 기준에 따라 제공되며, 네트워크 상태나 광고 재고 상황에 따라 일시적으로 제공되지 않을 수 있습니다.
3. iOS의 앱 추적 투명성(ATT) 허용 여부는 이용자가 직접 선택할 수 있으며, 허용하지 않더라도 기본 서비스 이용에는 제한이 없습니다.''',
            ),
            const SizedBox(height: 20),
            _buildSection(
              '제7조 직관모임 규정',
              '''1. 직관모임은 이용자 간의 자율적인 오프라인 만남을 목적으로 합니다.
2. 회사는 모임의 장소를 제공하거나 주최하는 주체가 아니며, 이용자 간의 만남과 그 결과에 대해 어떠한 법적 책임도 지지 않습니다.
3. 이용자는 오프라인 만남 시 안전에 주의해야 하며, 범죄 행위, 금전 요구, 불법 행위 권유 등을 엄격히 금지합니다.
4. 모임 내에서의 분쟁이나 사고는 당사자 간의 해결을 원칙으로 합니다.''',
            ),
            const SizedBox(height: 20),
            _buildSection(
              '제8조 외부 뉴스 및 OCR 인식 안내',
              '''1. 구단 주요뉴스 및 경기 일정 등 일부 정보는 외부 RSS 및 공개 자료를 기반으로 제공되며, 원문 기사의 저작권은 해당 언론사에 귀속됩니다.
2. 지류 티켓 자동 스캔(OCR) 결과는 촬영 환경·빛 반사·구김 등에 따라 오인식이 발생할 수 있으므로, 저장 전 이용자가 직접 정보를 확인·수정해야 합니다.''',
            ),
            const SizedBox(height: 20),
            _buildSection(
              '제9조 서비스 중단 및 회원 탈퇴',
              '''1. 회사는 시스템 점검·업데이트·장애 등 운영상 필요시 서비스를 일시 중단할 수 있습니다.
2. 이용자는 언제든지 앱 내 설정 메뉴를 통해 회원 탈퇴를 요청할 수 있습니다.
3. 이용자가 약관을 위반하면 경고, 게시물 삭제, 이용 정지 또는 영구 차단 조치가 취해질 수 있습니다.
4. 서비스 종료 시 축적된 데이터는 사전 안내 후 관련 법령에 따라 처리됩니다.''',
            ),
            const SizedBox(height: 20),
            _buildSection('제10조 면책 조항', '''1. 회사는 다음의 경우에 대해 책임을 지지 않습니다:
   - 천재지변, 긴급사태 등으로 인한 서비스 중단
   - 이용자의 기기 오류, 네트워크 문제
   - 서비스 이용으로 인한 간접적 손실
   - 이용자 간의 오프라인 만남 결과 및 개인 간 분쟁
   - 제3자의 불법 행위로 인한 피해

2. 본 서비스는 "있는 그대로" 제공되며, 회사는 명시적/암묵적 보증을 하지 않습니다.'''),
            const SizedBox(height: 20),
            _buildSection('제11조 분쟁 해결', '''1. 본 약관과 관련된 분쟁은 대한민국 법률에 따라 처리됩니다.
2. 회사와 이용자 간의 분쟁은 협의로 우선 해결합니다.
3. 협의가 불가능한 경우, 한국소비자원 또는 관할 법원에 의뢰합니다.'''),
            const SizedBox(height: 20),
            _buildSection(
              '제12조 약관의 변경',
              '''1. 회사는 법령의 변경이나 서비스 운영상 필요시 약관을 변경할 수 있습니다.
2. 약관 변경 시 최소 7일 전(이용자에게 불리한 중요한 변경은 30일 전) 앱 내 공지사항 등을 통해 안내합니다.
3. 이용자가 변경된 약관에 동의하지 않으면 서비스 이용을 중단하고 탈퇴할 수 있습니다.
4. 변경된 약관 시행 이후에도 서비스를 계속 이용하는 경우, 동의한 것으로 간주합니다.''',
            ),
            const SizedBox(height: 20),
            _buildSection('제13조 고객 지원', '''고객지원 관련 문의사항은 다음 경로로 접수하실 수 있습니다:

• 앱 내 "고객센터" / "문의하기" 메뉴
• 이메일: khjs7878@naver.com'''),
            const SizedBox(height: 20),
            _buildHighlightedSection(
              '중요 안내',
              '본 약관에 동의하지 않으면 서비스를 이용할 수 없습니다. 의문사항이 있으시면 언제든지 고객센터 또는 이메일로 문의해 주시기 바랍니다.',
            ),
            const SizedBox(height: 40),
            const Center(
              child: Text(
                '본 이용약관은 2026년 12월 25일부터 적용됩니다.',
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

  Widget _buildWarningSection(String title, String content) {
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
                ? const Color(0xFFF44336).withValues(alpha: 0.14)
                : const Color(0xFFFFEBEE),
            borderRadius: BorderRadius.circular(5),
            border: const Border(
              left: BorderSide(color: Color(0xFFF44336), width: 4),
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

  Widget _buildHighlightedSection(String title, String content) {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 14,
              height: 1.6,
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
