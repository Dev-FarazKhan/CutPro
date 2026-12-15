import 'package:cutpro/caption_template.dart';
import 'package:cutpro/editor_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all caption templates preserve text, timing and layer identity', () {
    const cue = TextLayerItem(id: 'cue', text: 'پاکستان', startMs: 100,
      endMs: 1100, isCaption: true, writingDirection: 'Right to left');
    for (final template in CaptionTemplate.values) {
      final styled = template.apply(cue);
      expect(styled.id, cue.id);
      expect(styled.text, cue.text);
      expect(styled.startMs, cue.startMs);
      expect(styled.endMs, cue.endMs);
      expect(styled.isCaption, isTrue);
      expect(styled.writingDirection, 'Right to left');
      expect(styled.fontSize, template.size);
    }
  });
}
