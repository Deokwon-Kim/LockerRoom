import 'package:flutter/material.dart';
import 'package:lockerroom/model/diy_studio_models.dart';

/// 이닝필름 `내 배경 DIY` 고도화 4탭 컨트롤 패널
/// - 배경 컬러 (솔리드 16종 + HEX 직접 입력)
/// - 스티커 (컬러 치비 손그림 4종 + 텍스트 배지 5종)
/// - 로고 위치 (5종 + 공식 하단 워터마크 표시/숨김)
/// - 말풍선 (흰색 배경/블랙 잉크 고정 + 스타일 3종 + 크기 0.6× ~ 1.8×)
class DiyStudioControlsPanel extends StatefulWidget {
  final Color bgColor;
  final DiyLogoPosition logoPosition;
  final bool showWatermark;
  final double bubbleScale;
  final DiyBubbleStyle bubbleStyle;
  final String? selectedBubbleId;
  final ValueChanged<Color> onBgColorChanged;
  final ValueChanged<DiyLogoPosition> onLogoPositionChanged;
  final ValueChanged<bool> onShowWatermarkChanged;
  final ValueChanged<String> onAddChibiSticker;
  final ValueChanged<String> onAddBadgeSticker;
  final ValueChanged<DiyBubbleStyle> onBubbleStyleChanged;
  final ValueChanged<double> onBubbleScaleChanged;
  final void Function(String text, DiyBubbleStyle style, double scale)
  onAddBubble;

  const DiyStudioControlsPanel({
    super.key,
    required this.bgColor,
    required this.logoPosition,
    required this.showWatermark,
    required this.bubbleScale,
    required this.bubbleStyle,
    this.selectedBubbleId,
    required this.onBgColorChanged,
    required this.onLogoPositionChanged,
    required this.onShowWatermarkChanged,
    required this.onAddChibiSticker,
    required this.onAddBadgeSticker,
    required this.onBubbleStyleChanged,
    required this.onBubbleScaleChanged,
    required this.onAddBubble,
  });

  @override
  State<DiyStudioControlsPanel> createState() => _DiyStudioControlsPanelState();
}

class _DiyStudioControlsPanelState extends State<DiyStudioControlsPanel> {
  static const Color _navy = Color(0xFF0D1526);
  static const Color _muted = Color(0xFF64748B);
  static const Color _line = Color(0xFFE2E8F0);

  int _tab = 0;
  late final TextEditingController _hexCtrl;
  late final TextEditingController _bubbleCtrl;

  @override
  void initState() {
    super.initState();
    _hexCtrl = TextEditingController(text: _toHex(widget.bgColor));
    _bubbleCtrl = TextEditingController(text: '오늘 직관 승요 확정,,');
  }

  @override
  void didUpdateWidget(covariant DiyStudioControlsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bgColor != widget.bgColor) {
      final h = _toHex(widget.bgColor);
      if (_hexCtrl.text.toUpperCase() != h) {
        _hexCtrl.text = h;
      }
    }
  }

  @override
  void dispose() {
    _hexCtrl.dispose();
    _bubbleCtrl.dispose();
    super.dispose();
  }

  String _toHex(Color c) {
    final rgb = (c.toARGB32() & 0x00FFFFFF)
        .toRadixString(16)
        .padLeft(6, '0')
        .toUpperCase();
    return '#$rgb';
  }

  Color? _parseHex(String raw) {
    final clean = raw.trim().replaceAll('#', '');
    if (clean.length != 6) return null;
    final v = int.tryParse(clean, radix: 16);
    if (v == null) return null;
    return Color(0xFF000000 | v);
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['배경 컬러', '스티커', '로고 위치', '말풍선'];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 4 Tabs
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFEEF1F6))),
            ),
            child: Row(
              children: [
                for (int i = 0; i < labels.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _tab = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _tab == i ? _navy : Colors.transparent,
                              width: 2.2,
                            ),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          labels[i],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: _tab == i ? _navy : const Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Tab Content
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: switch (_tab) {
              0 => _buildColorTab(),
              1 => _buildStickerTab(),
              2 => _buildLogoTab(),
              _ => _buildBubbleTab(),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildColorTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _secHeader('솔리드 컬러 (16종)', _toHex(widget.bgColor)),
        const SizedBox(height: 8),
        GridView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 8,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: kDiySolidPalette.length,
          itemBuilder: (_, i) {
            final c = kDiySolidPalette[i];
            final selected =
                (c.toARGB32() & 0x00FFFFFF) ==
                (widget.bgColor.toARGB32() & 0x00FFFFFF);
            return GestureDetector(
              onTap: () => widget.onBgColorChanged(c),
              child: Container(
                decoration: BoxDecoration(
                  color: c,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selected
                        ? _navy
                        : const Color(0xFF0F172A).withValues(alpha: 0.16),
                    width: selected ? 2.4 : 1.2,
                  ),
                ),
                child: selected
                    ? Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: c.computeLuminance() < 0.45
                            ? Colors.white
                            : _navy,
                      )
                    : null,
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: widget.bgColor,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _hexCtrl,
                maxLength: 7,
                onChanged: (v) {
                  final parsed = _parseHex(v);
                  if (parsed != null) widget.onBgColorChanged(parsed);
                },
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  isDense: true,
                  hintText: '#141E30',
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: const BorderSide(color: _navy, width: 1.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStickerTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _secHeader('손그림 캐릭터', '탭해서 추가'),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final s in kDiyChibiStickers)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: s == kDiyChibiStickers.last ? 0 : 8,
                  ),
                  child: GestureDetector(
                    onTap: () => widget.onAddChibiSticker(s.asset),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: _line),
                      ),
                      child: Column(
                        children: [
                          Image.asset(
                            s.asset,
                            width: 38,
                            height: 38,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.label,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        _secHeader('텍스트 배지', null),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: kDiyBadgeStickers.map((txt) {
            return GestureDetector(
              onTap: () => widget.onAddBadgeSticker(txt),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Text(
                  txt,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildLogoTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _secHeader('상단 inning film 위치', null, italicTitle: true),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: DiyLogoPosition.values.map((pos) {
            final sel = widget.logoPosition == pos;
            return _chip(
              label: pos.label,
              selected: sel,
              onTap: () => widget.onLogoPositionChanged(pos),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _secHeader('하단 공식 워터마크', null),
        const SizedBox(height: 8),
        Row(
          children: [
            _chip(
              label: '표시',
              selected: widget.showWatermark,
              onTap: () => widget.onShowWatermarkChanged(true),
            ),
            const SizedBox(width: 8),
            _chip(
              label: '숨김',
              selected: !widget.showWatermark,
              onTap: () => widget.onShowWatermarkChanged(false),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBubbleTab() {
    final scaleText = '${widget.bubbleScale.toStringAsFixed(2)}×'.replaceAll(
      '.00×',
      '.0×',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _secHeader('문구 (흰색 배경 고정)', '최대 24자'),
        const SizedBox(height: 8),
        TextField(
          controller: _bubbleCtrl,
          maxLength: 24,
          maxLines: 2,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          decoration: InputDecoration(
            counterText: '',
            isDense: true,
            hintText: '예: 오늘 직관 승요 확정,,',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _navy, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _secHeader('스타일', null),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: DiyBubbleStyle.values.map((st) {
            return _chip(
              label: st.label,
              selected: widget.bubbleStyle == st,
              onTap: () => widget.onBubbleStyleChanged(st),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        _secHeader(
          widget.selectedBubbleId != null ? '선택된 말풍선 크기' : '말풍선 크기',
          scaleText,
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: _navy,
            inactiveTrackColor: const Color(0xFFE2E8F0),
            thumbColor: _navy,
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
          ),
          child: Slider(
            value: widget.bubbleScale.clamp(0.6, 1.8),
            min: 0.6,
            max: 1.8,
            divisions: 24,
            onChanged: widget.onBubbleScaleChanged,
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              final t = _bubbleCtrl.text.trim();
              if (t.isEmpty) return;
              widget.onAddBubble(t, widget.bubbleStyle, widget.bubbleScale);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _navy,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              '+ 프레임에 말풍선 추가',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? _navy : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? _navy : const Color(0xFFCBD5E1),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
      ),
    );
  }

  Widget _secHeader(String title, String? trailing, {bool italicTitle = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (italicTitle)
          Row(
            children: [
              const Text(
                '상단 ',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF475569),
                ),
              ),
              const Text(
                'inning film',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  color: _navy,
                ),
              ),
              const Text(
                ' 위치',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF475569),
                ),
              ),
            ],
          )
        else
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF475569),
            ),
          ),
        if (trailing != null)
          Text(
            trailing,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _muted,
            ),
          ),
      ],
    );
  }
}
