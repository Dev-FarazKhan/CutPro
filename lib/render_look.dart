import 'editor_models.dart';

class RenderLook {
  const RenderLook(this.settings, this.effect);

  static const effects = [
    'None',
    'Gaussian blur',
    'Sharpen',
    'Vignette',
    'Film grain',
    'Warm highlights',
    'Chroma offset',
    'Monochrome',
    'Cool shadows',
    'Lifted blacks',
  ];
  final ColorAdjustments settings;
  final String effect;

  bool get requiresRender =>
      effect != 'None' ||
      settings.hue != 0 ||
      settings.lightness != 0 ||
      _usesCurves ||
      settings.lutPath.isNotEmpty ||
      settings.blurSigma != 0 ||
      settings.vignette != 0;

  List<double> get _midpoints => [
    settings.masterMid,
    settings.redMid,
    settings.greenMid,
    settings.blueMid,
  ];

  bool get _usesCurves => _midpoints.any((value) => value != .5);

  bool get valid =>
      effects.contains(effect) &&
      [
        settings.hue,
        settings.lightness,
        settings.effectIntensity,
        settings.blurSigma,
        settings.vignette,
        ..._midpoints,
      ].every((value) => value.isFinite) &&
      settings.hue.abs() <= 180 &&
      settings.lightness.abs() <= .5 &&
      settings.effectIntensity >= 0 &&
      settings.effectIntensity <= 1 &&
      settings.blurSigma >= 0 &&
      settings.blurSigma <= 16 &&
      settings.vignette >= 0 &&
      settings.vignette <= 1 &&
      _midpoints.every((point) => point >= .1 && point <= .9);

  List<String> filters({String? stagedLut}) {
    final a = settings;
    String curve(String channel, double value) =>
        "$channel='0/0 0.5/$value 1/1'";
    return [
      if (a.hue != 0) 'hue=h=${a.hue}',
      if (a.lightness != 0) 'eq=brightness=${a.lightness}',
      if (_usesCurves)
        'curves=${[curve('master', a.masterMid), curve('r', a.redMid), curve('g', a.greenMid), curve('b', a.blueMid)].join(':')}',
      if (stagedLut != null)
        "lut3d=file='${_escapeFilterPath(stagedLut)}':interp=tetrahedral",
      if (a.blurSigma > 0) 'gblur=sigma=${a.blurSigma}',
      if (a.vignette > 0) 'vignette=angle=${a.vignette * .85}',
      if (a.effectIntensity > 0)
        ...switch (effect) {
          'Gaussian blur' => ['gblur=sigma=${a.effectIntensity * 16}'],
          'Sharpen' => ['unsharp=5:5:${a.effectIntensity * 2}'],
          'Vignette' => ['vignette=angle=${a.effectIntensity * .85}'],
          'Film grain' => [
            'noise=alls=${(a.effectIntensity * 38).round()}:allf=t+u:all_seed=53',
          ],
          'Warm highlights' => [
            'colorbalance=rh=${a.effectIntensity * .28}:bh=${-.22 * a.effectIntensity}',
          ],
          'Chroma offset' => [
            'chromashift=cbh=${(7 * a.effectIntensity).round()}:crh=${(-7 * a.effectIntensity).round()}',
          ],
          'Monochrome' => ['hue=s=${1 - a.effectIntensity}'],
          'Cool shadows' => [
            'colorbalance=bs=${a.effectIntensity * .32}:rs=${a.effectIntensity * -.21}',
          ],
          'Lifted blacks' => [
            'eq=contrast=${1 - a.effectIntensity * .24}:brightness=${a.effectIntensity * .08}',
          ],
          _ => <String>[],
        },
    ];
  }

  static String _escapeFilterPath(String path) {
    // The exporter stages the LUT under a fixed filename in its private work directory.
    return path.replaceAll(r'\', '/').replaceAll(':', r'\:');
  }

  /// Accept standard RGB .cube tables. Reject malformed or oversized tables before rendering.
  static bool validCube(Iterable<String> lines) {
    int? size;
    var entries = 0;
    for (final line in lines) {
      final text = line.split('#').first.trim();
      if (text.isEmpty) continue;
      final parts = text.split(RegExp(r'\s+'));
      if (parts.first == 'TITLE') continue;
      if (parts.first == 'LUT_3D_SIZE') {
        if (size != null || parts.length != 2 || entries != 0) return false;
        size = int.tryParse(parts.last);
        if (size == null || size < 2 || size > 64) return false;
        continue;
      }
      if (parts.first == 'DOMAIN_MIN' || parts.first == 'DOMAIN_MAX') {
        if (parts.length != 4 || !_finite(parts.skip(1))) return false;
        continue;
      }
      if (size == null || parts.length != 3 || !_finite(parts)) return false;
      entries++;
      if (entries > size * size * size) return false;
    }
    return size != null && entries == size * size * size;
  }

  static bool _finite(Iterable<String> parts) =>
      parts.every((part) => double.tryParse(part)?.isFinite == true);
}
