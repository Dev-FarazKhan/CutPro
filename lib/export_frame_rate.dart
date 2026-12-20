class ExportFrameRate {
  static List<int> options(String resolution) => [
    24, 25, 30, 50, 60,
    if (!const ['1440p', '2160p', '4K'].contains(resolution)) ...[90, 120],
  ];

  static bool supportsInterpolation(String resolution, int fps) =>
      fps >= 90 && options(resolution).contains(fps);

  static double parseRate(Object? value) {
    final parts = value.toString().split('/');
    final numerator = double.tryParse(parts.first) ?? 0;
    final denominator = parts.length == 2 ? double.tryParse(parts.last) ?? 0 : 1;
    final rate = denominator > 0 ? numerator / denominator : 0.0;
    return rate.isFinite && rate > 0 ? rate : 0;
  }

  static int interpolationBase(Iterable<double> rates) {
    var fastest = 0.0;
    for (final rate in rates) {
      if (rate > fastest) fastest = rate;
    }
    return fastest >= 89.5 ? fastest.round().clamp(90, 120)
        : fastest >= 49.5 ? fastest.round().clamp(50, 89)
        : fastest >= 23.5 ? fastest.round() : 30;
  }

  static String motionFilter(int fps, int durationMs) =>
      'tpad=stop_mode=clone:stop_duration=0.25,'
      'minterpolate=fps=$fps:mi_mode=mci:mc_mode=aobmc:me=epzs:scd=fdiff,'
      'trim=duration=${(durationMs / 1000).toStringAsFixed(6)},setpts=PTS-STARTPTS';
}
