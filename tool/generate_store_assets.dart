import 'dart:io';
import 'dart:math';
import 'package:image/image.dart' as img;

void main() {
  print('Generating Play Store assets...');

  // Create store assets directory
  Directory('assets/store').createSync(recursive: true);

  // 1. Feature Graphic (1024x500)
  final featureGraphic = generateFeatureGraphic(1024, 500);
  File('assets/store/feature_graphic.png').writeAsBytesSync(img.encodePng(featureGraphic));
  print('Created: assets/store/feature_graphic.png (1024x500)');

  // 2. High-res icon for store (512x512)
  final storeIcon = generateStoreIcon(512);
  File('assets/store/store_icon.png').writeAsBytesSync(img.encodePng(storeIcon));
  print('Created: assets/store/store_icon.png (512x512)');

  // 3. Promo screenshots background (for overlay)
  final screenshotBg = generateScreenshotBackground(1080, 1920);
  File('assets/store/screenshot_bg.png').writeAsBytesSync(img.encodePng(screenshotBg));
  print('Created: assets/store/screenshot_bg.png (1080x1920)');

  print('\nDone! Store assets created in assets/store/');
  print('\nNext steps:');
  print('1. Take in-game screenshots');
  print('2. Upload to Play Console');
}

img.Image generateFeatureGraphic(int width, int height) {
  final image = img.Image(width: width, height: height);

  // Dark gradient background
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      final gradientX = x / width;
      final gradientY = y / height;
      final gradient = (gradientX * 0.3 + gradientY * 0.7);
      final r = (13 + (15 * gradient)).round();
      final g = (17 + (20 * gradient)).round();
      final b = (30 + (25 * gradient)).round();
      image.setPixel(x, y, img.ColorRgba8(r, g, b, 255));
    }
  }

  final centerY = height / 2;
  final unit = height / 10;

  // Draw multiple laser beams across the banner
  // Red laser from left
  drawLaserBeam(image, 0, height * 0.3, width * 0.35, centerY, 255, 0, 64);

  // Mirror 1
  drawMirror(image, width * 0.35, centerY, unit * 2.5, 45);
  drawGlow(image, (width * 0.35).round(), centerY.round(), unit * 1.5, 255, 255, 255, 0.3);

  // Cyan laser to mirror 2
  drawLaserBeam(image, width * 0.35, centerY, width * 0.65, centerY, 0, 217, 255);

  // Mirror 2
  drawMirror(image, width * 0.65, centerY, unit * 2.5, -45);
  drawGlow(image, (width * 0.65).round(), centerY.round(), unit * 1.5, 255, 255, 255, 0.3);

  // Green laser to target
  drawLaserBeam(image, width * 0.65, centerY, width.toDouble(), height * 0.3, 0, 255, 136);

  // Draw decorative elements
  // Top left corner laser
  drawLaserBeam(image, 0, 0, width * 0.15, height * 0.25, 255, 0, 64);

  // Bottom right corner laser
  drawLaserBeam(image, width * 0.85, height * 0.75, width.toDouble(), height.toDouble(), 0, 255, 136);

  // Draw title text area glow
  drawGlow(image, (width * 0.5).round(), (height * 0.5).round(), unit * 8, 255, 255, 255, 0.08);

  // Draw "LASER" text
  drawText(image, 'LASER', width * 0.5 - 180, height * 0.35, 80, 255, 255, 255);

  // Draw "ESCAPE" text with gradient effect
  drawText(image, 'ESCAPE', width * 0.5 - 180, height * 0.55, 80, 255, 0, 64);

  return image;
}

img.Image generateStoreIcon(int size) {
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

  // Draw mirror
  drawMirror(image, center, center, unit * 5, 45);

  // Draw incoming laser beam
  drawLaserBeam(image, center - unit * 6, center - unit * 6, center - unit * 0.5, center - unit * 0.5, 255, 0, 64);

  // Draw reflected laser beam
  drawLaserBeam(image, center + unit * 0.5, center - unit * 0.5, center + unit * 6, center - unit * 6, 0, 217, 255);

  // Draw glow
  drawGlow(image, center.round(), center.round(), unit * 2, 255, 255, 255, 0.4);

  return image;
}

img.Image generateScreenshotBackground(int width, int height) {
  final image = img.Image(width: width, height: height);

  // Dark gradient background matching game theme
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      final gradient = y / height;
      final r = (13 + (10 * gradient)).round();
      final g = (17 + (12 * gradient)).round();
      final b = (30 + (15 * gradient)).round();
      image.setPixel(x, y, img.ColorRgba8(r, g, b, 255));
    }
  }

  // Add subtle laser decorations
  final unit = width / 20;

  // Corner lasers
  drawLaserBeam(image, 0, 0, unit * 3, unit * 5, 255, 0, 64);
  drawLaserBeam(image, width.toDouble(), 0, width - unit * 3, unit * 5, 0, 217, 255);
  drawLaserBeam(image, 0, height.toDouble(), unit * 3, height - unit * 5, 0, 255, 136);
  drawLaserBeam(image, width.toDouble(), height.toDouble(), width - unit * 3, height - unit * 5, 170, 0, 255);

  return image;
}

void drawText(img.Image image, String text, double x, double y, int fontSize, int r, int g, int b) {
  // Simple block text rendering for banner
  final charWidth = fontSize * 0.7;
  final charHeight = fontSize;

  for (int i = 0; i < text.length; i++) {
    final char = text[i];
    final charX = x + i * charWidth;
    drawCharacter(image, char, charX, y, fontSize, r, g, b);
  }
}

void drawCharacter(img.Image image, String char, double x, double y, int size, int r, int g, int b) {
  // Simplified block-style character rendering
  final patterns = getCharPattern(char);
  final blockSize = size / 7;

  for (int row = 0; row < patterns.length; row++) {
    for (int col = 0; col < patterns[row].length; col++) {
      if (patterns[row][col] == 1) {
        final px = x + col * blockSize;
        final py = y + row * blockSize;
        fillRect(image, px.round(), py.round(), blockSize.round(), blockSize.round(), r, g, b);
      }
    }
  }
}

List<List<int>> getCharPattern(String char) {
  switch (char.toUpperCase()) {
    case 'L':
      return [
        [1,0,0,0,0],
        [1,0,0,0,0],
        [1,0,0,0,0],
        [1,0,0,0,0],
        [1,0,0,0,0],
        [1,0,0,0,0],
        [1,1,1,1,1],
      ];
    case 'A':
      return [
        [0,1,1,1,0],
        [1,0,0,0,1],
        [1,0,0,0,1],
        [1,1,1,1,1],
        [1,0,0,0,1],
        [1,0,0,0,1],
        [1,0,0,0,1],
      ];
    case 'S':
      return [
        [0,1,1,1,1],
        [1,0,0,0,0],
        [1,0,0,0,0],
        [0,1,1,1,0],
        [0,0,0,0,1],
        [0,0,0,0,1],
        [1,1,1,1,0],
      ];
    case 'E':
      return [
        [1,1,1,1,1],
        [1,0,0,0,0],
        [1,0,0,0,0],
        [1,1,1,1,0],
        [1,0,0,0,0],
        [1,0,0,0,0],
        [1,1,1,1,1],
      ];
    case 'R':
      return [
        [1,1,1,1,0],
        [1,0,0,0,1],
        [1,0,0,0,1],
        [1,1,1,1,0],
        [1,0,1,0,0],
        [1,0,0,1,0],
        [1,0,0,0,1],
      ];
    case 'C':
      return [
        [0,1,1,1,1],
        [1,0,0,0,0],
        [1,0,0,0,0],
        [1,0,0,0,0],
        [1,0,0,0,0],
        [1,0,0,0,0],
        [0,1,1,1,1],
      ];
    case 'P':
      return [
        [1,1,1,1,0],
        [1,0,0,0,1],
        [1,0,0,0,1],
        [1,1,1,1,0],
        [1,0,0,0,0],
        [1,0,0,0,0],
        [1,0,0,0,0],
      ];
    default:
      return [
        [0,0,0,0,0],
        [0,0,0,0,0],
        [0,0,0,0,0],
        [0,0,0,0,0],
        [0,0,0,0,0],
        [0,0,0,0,0],
        [0,0,0,0,0],
      ];
  }
}

void fillRect(img.Image image, int x, int y, int w, int h, int r, int g, int b) {
  for (int py = y; py < y + h && py < image.height; py++) {
    for (int px = x; px < x + w && px < image.width; px++) {
      if (px >= 0 && py >= 0) {
        image.setPixel(px, py, img.ColorRgba8(r, g, b, 255));
      }
    }
  }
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

void drawLaserBeam(img.Image image, double x1, double y1, double x2, double y2, int r, int g, int b) {
  // Outer glow
  for (int w = 10; w >= 1; w--) {
    final alpha = (25 * (11 - w) / 10).round();
    drawThickLine(image, x1, y1, x2, y2, w * 3, r, g, b, alpha);
  }

  // Core beam
  drawThickLine(image, x1, y1, x2, y2, 6, r, g, b, 200);
  drawThickLine(image, x1, y1, x2, y2, 3, 255, 255, 255, 180);
}

void drawThickLine(img.Image image, double x1, double y1, double x2, double y2, int thickness, int r, int g, int b, int a) {
  final dx = x2 - x1;
  final dy = y2 - y1;
  final length = sqrt(dx * dx + dy * dy);
  final steps = max(length.round() * 2, 1);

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
