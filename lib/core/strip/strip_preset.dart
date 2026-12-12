/// The paper sizes the app can produce, named after the photo paper.
///
/// The pixel sizes are the print at 600 dpi (2x6 in = 1200x3600).
enum StripPreset {
  twoBySixThree('2x6" 3-photos', photoCount: 3, width: 1200, height: 3600),
  twoBySixFour('2x6" 4-photos', photoCount: 4, width: 1200, height: 3600),
  fourBySixPortrait('4x6" Portrait 1-photo',
      photoCount: 1, width: 2400, height: 3600),
  fourBySixLandscape('4x6" Landscape 1-photo',
      photoCount: 1, width: 3600, height: 2400);

  const StripPreset(this.label,
      {required this.photoCount, required this.width, required this.height});

  final String label;
  final int photoCount;
  final int width;
  final int height;
}
