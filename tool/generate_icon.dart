import 'dart:io';
import 'dart:math';
import 'package:image/image.dart' as img;

void main() {
  print('Generating Laser Escape app icons...');

  // Generate main app icon (1024x1024)
  final appIcon = generateAppIcon(1024);
  final appIconFile = File('assets/icons/app_icon.png');
  appIconFile.writeAsBytesSync(img.encodePng(appIcon));
  print('Created: assets/icons/app_icon.png');

  // Generate adaptive foreground (1024x1024 with padding)
  final foreground = generateAdaptiveForeground(1024);
  final foregroundFile = File('assets/icons/app_icon_foreground.png');
  foregroundFile.writeAsBytesSync(img.encodePng(foreground));
  print('Created: assets/icons/app_icon_foreground.png');

  print('Done! Run: dart run flutter_launcher_icons');
}

img.Image generateAppIcon(int size) {
  final image = img.Image(width: size, height: size);

  // Background - dark gradient
  for (int y = 0; y < size; y++) {
    for (int x = 0; x < size; x++) {
      final gradientFactor = y / size;
      final r = (13 + (8 * gradientFactor)).round();
      final g = (17 + (10 * gradientFactor)).round();
      final b = (23 + (15 * gradientFactor)).round();
      image.setPixel(x, y, img.ColorRgba8(r, g, b, 255));
    }
  }

  final center = size / 2;
  final unit = size / 16;

  // Draw mirror (diagonal line with reflection effect)
  drawMirror(image, center, center, unit * 5, 45);

  // Draw incoming laser beam (from top-left)
  drawLaserBeam(
    image,
    center - unit * 6, center - unit * 6,
    center - unit * 0.5, center - unit * 0.5,
    isRed: true,
  );

  // Draw reflected laser beam (to bottom-left)
  drawLaserBeam(
    image,
    center + unit * 0.5, center - unit * 0.5,
    center + unit * 6, center - unit * 6,
    isRed: false,
  );

  // Draw glow at mirror intersection
  drawGlow(image, center.round(), center.round(), unit * 2, 255, 255, 255, 0.4);

  return image;
}

img.Image generateAdaptiveForeground(int size) {
  final image = img.Image(width: size, height: size);

  // Transparent background
  img.fill(image, color: img.ColorRgba8(0, 0, 0, 0));

  final center = size / 2;
  final unit = size / 20; // Smaller for adaptive icon safe zone

  // Draw mirror
  drawMirror(image, center, center, unit * 4, 45);

  // Draw incoming laser beam
  drawLaserBeam(
    image,
    center - unit * 5, center - unit * 5,
    center - unit * 0.4, center - unit * 0.4,
    isRed: true,
  );

  // Draw reflected laser beam
  drawLaserBeam(
    image,
    center + unit * 0.4, center - unit * 0.4,
    center + unit * 5, center - unit * 5,
    isRed: false,
  );

  // Draw glow
  drawGlow(image, center.round(), center.round(), unit * 1.5, 255, 255, 255, 0.5);

  return image;
}

void drawMirror(img.Image image, double cx, double cy, double length, double angleDeg) {
  final angleRad = angleDeg * pi / 180;
  final dx = cos(angleRad) * length;
  final dy = sin(angleRad) * length;

  final x1 = cx - dx;
  final y1 = cy - dy;
  final x2 = cx + dx;
  final y2 = cy + dy;

  // Mirror glow
  for (int w = 8; w >= 1; w--) {
    final alpha = (40 * (9 - w) / 8).round();
    drawThickLine(image, x1, y1, x2, y2, w * 2, 0, 217, 255, alpha);
  }

  // Mirror core
  drawThickLine(image, x1, y1, x2, y2, 6, 200, 230, 255, 255);
  drawThickLine(image, x1, y1, x2, y2, 3, 255, 255, 255, 255);
}

void drawLaserBeam(img.Image image, double x1, double y1, double x2, double y2, {required bool isRed}) {
  final r = isRed ? 255 : 0;
  final g = isRed ? 0 : 217;
  final b = isRed ? 64 : 255;

  // Outer glow
  for (int w = 12; w >= 1; w--) {
    final alpha = (30 * (13 - w) / 12).round();
    drawThickLine(image, x1, y1, x2, y2, w * 3, r, g, b, alpha);
  }

  // Core beam
  drawThickLine(image, x1, y1, x2, y2, 8, r, g, b, 200);
  drawThickLine(image, x1, y1, x2, y2, 4, 255, (g * 0.7).round(), (b * 0.7).round(), 255);
  drawThickLine(image, x1, y1, x2, y2, 2, 255, 255, 255, 200);
}

void drawThickLine(img.Image image, double x1, double y1, double x2, double y2, int thickness, int r, int g, int b, int a) {
  final dx = x2 - x1;
  final dy = y2 - y1;
  final length = sqrt(dx * dx + dy * dy);
  final steps = length.round() * 2;

  for (int i = 0; i <= steps; i++) {
    final t = i / steps;
    final x = x1 + dx * t;
    final y = y1 + dy * t;

    for (int ox = -thickness ~/ 2; ox <= thickness ~/ 2; ox++) {
      for (int oy = -thickness ~/ 2; oy <= thickness ~/ 2; oy++) {
        final dist = sqrt(ox * ox + oy * oy);
        if (dist <= thickness / 2) {
          final px = (x + ox).round();
          final py = (y + oy).round();
          if (px >= 0 && px < image.width && py >= 0 && py < image.height) {
            final falloff = 1 - (dist / (thickness / 2));
            final pixelAlpha = (a * falloff).round();
            blendPixel(image, px, py, r, g, b, pixelAlpha);
          }
        }
      }
    }
  }
}

void drawGlow(img.Image image, int cx, int cy, double radius, int r, int g, int b, double intensity) {
  final radiusInt = radius.round();
  for (int ox = -radiusInt * 2; ox <= radiusInt * 2; ox++) {
    for (int oy = -radiusInt * 2; oy <= radiusInt * 2; oy++) {
      final dist = sqrt(ox * ox + oy * oy);
      if (dist <= radius * 2) {
        final px = cx + ox;
        final py = cy + oy;
        if (px >= 0 && px < image.width && py >= 0 && py < image.height) {
          final falloff = 1 - (dist / (radius * 2));
          final alpha = (255 * intensity * falloff * falloff).round();
          blendPixel(image, px, py, r, g, b, alpha);
        }
      }
    }
  }
}

void blendPixel(img.Image image, int x, int y, int r, int g, int b, int a) {
  if (a <= 0) return;

  final existing = image.getPixel(x, y);
  final er = existing.r.toInt();
  final eg = existing.g.toInt();
  final eb = existing.b.toInt();
  final ea = existing.a.toInt();

  final alpha = a / 255;
  final nr = (er * (1 - alpha) + r * alpha).round().clamp(0, 255);
  final ng = (eg * (1 - alpha) + g * alpha).round().clamp(0, 255);
  final nb = (eb * (1 - alpha) + b * alpha).round().clamp(0, 255);
  final na = max(ea, a);

  image.setPixel(x, y, img.ColorRgba8(nr, ng, nb, na));
}
