import 'package:flutter/material.dart';

class ColorStop {
  const ColorStop(this.pos, this.color);
  final double pos;
  final Color color;
}

class LighthousePalette {
  const LighthousePalette({
    required this.body,
    required this.stripe,
    required this.cap,
    required this.lamp,
    required this.beam,
  });

  final Color body;
  final Color stripe;
  final Color cap;
  final Color lamp;
  final Color beam;
}

class OceanThemeLook {
  const OceanThemeLook({
    required this.id,
    required this.sky,
    required this.glow,
    required this.sun,
    required this.clouds,
    required this.island,
    this.lighthouse,
    required this.band,
    required this.reflect,
    required this.glint,
    required this.water,
    required this.wave,
    required this.crest,
    required this.ray,
    required this.rock,
    required this.coral,
    required this.kelp,
    required this.accent,
  });

  final String id;
  final List<ColorStop> sky;
  final Color glow;
  final List<Color>? sun;
  final List<List<Color>>? clouds;
  final List<Color> island;
  final LighthousePalette? lighthouse;
  final List<Color> band;
  final Color reflect;
  final Color glint;
  final List<ColorStop> water;
  final Color wave;
  final Color crest;
  final Color ray;
  final List<Color> rock;
  final List<List<Color>> coral;
  final List<Color> kelp;
  final Color accent;
}

const OceanThemeLook kSunsetLook = OceanThemeLook(
  id: 'default',
  sky: [
    ColorStop(0.0, Color.fromRGBO(255, 214, 128, 1)),
    ColorStop(0.08, Color.fromRGBO(255, 176, 122, 1)),
    ColorStop(0.20, Color.fromRGBO(238, 128, 160, 1)),
    ColorStop(0.34, Color.fromRGBO(176, 98, 174, 1)),
    ColorStop(0.50, Color.fromRGBO(112, 78, 170, 1)),
    ColorStop(0.70, Color.fromRGBO(66, 58, 150, 1)),
    ColorStop(1.0, Color.fromRGBO(38, 42, 110, 1)),
  ],
  glow: Color.fromRGBO(255, 214, 140, 1),
  sun: [Color(0xFFFFF3B0), Color(0xFFFFD27A), Color(0xFFFFB35C)],
  clouds: [
    [Color(0xFFC98FD8), Color(0xFF9A68B8)],
    [Color(0xFFB886D0), Color(0xFF8E62B0)],
    [Color(0xFFF7A6C4), Color(0xFFD47EA8)],
  ],
  island: [Color(0xFF4A5F86), Color(0xFF262B5E)],
  lighthouse: LighthousePalette(
    body: Color(0xFFDCD6EE),
    stripe: Color(0xFFFF7AA2),
    cap: Color(0xFF3A3062),
    lamp: Color.fromRGBO(255, 228, 138, 1),
    beam: Color.fromRGBO(255, 228, 150, 1),
  ),
  band: [Color(0xFF7C6CC4), Color(0xFF4766B8)],
  reflect: Color.fromRGBO(255, 214, 130, 1),
  glint: Color.fromRGBO(255, 236, 190, 1),
  water: [
    ColorStop(0, Color.fromRGBO(52, 108, 186, 1)),
    ColorStop(150, Color.fromRGBO(30, 72, 136, 1)),
    ColorStop(350, Color.fromRGBO(14, 28, 56, 1)),
  ],
  wave: Color(0xFF6F9FE8),
  crest: Color(0xFFC6E2FF),
  ray: Color.fromRGBO(205, 236, 255, 1),
  rock: [
    Color(0xFF122046),
    Color(0xFF182A57),
    Color(0xFF28457D),
    Color(0xFF3F69A3),
    Color(0xFF6C98CF),
  ],
  coral: [
    [Color(0xFFFF5FA2), Color(0xFFFFB3D6)],
    [Color(0xFFE8489A), Color(0xFFFF9CCB)],
    [Color(0xFFA56BE3), Color(0xFFD9B6FF)],
    [Color(0xFFFF6FAE), Color(0xFFFFC0DD)],
  ],
  kelp: [Color(0xFF2B8F7C), Color(0xFF4FC2A2)],
  accent: Color(0xFF4DE3FF),
);

final Map<String, OceanThemeLook> kPackThemes = {
  'default': kSunsetLook,
  'geography': const OceanThemeLook(
    id: 'geography',
    sky: [
      ColorStop(0.0, Color.fromRGBO(255, 232, 168, 1)),
      ColorStop(0.10, Color.fromRGBO(200, 238, 206, 1)),
      ColorStop(0.28, Color.fromRGBO(126, 214, 206, 1)),
      ColorStop(0.50, Color.fromRGBO(64, 170, 188, 1)),
      ColorStop(0.75, Color.fromRGBO(30, 112, 150, 1)),
      ColorStop(1.0, Color.fromRGBO(16, 64, 104, 1)),
    ],
    glow: Color.fromRGBO(255, 236, 170, 1),
    sun: [Color(0xFFFFFBE0), Color(0xFFFFE9A0), Color(0xFFFFD070)],
    clouds: [
      [Color(0xFFF2FFFB), Color(0xFFBFE6E0)],
      [Color(0xFFE2F7F2), Color(0xFFA9D8D2)],
      [Color(0xFFFFF4DC), Color(0xFFE6CFA6)],
    ],
    island: [Color(0xFF2F7A84), Color(0xFF174A5C)],
    band: [Color(0xFF5CC8BD), Color(0xFF23949C)],
    reflect: Color.fromRGBO(255, 240, 180, 1),
    glint: Color.fromRGBO(230, 255, 248, 1),
    water: [
      ColorStop(0, Color.fromRGBO(32, 158, 160, 1)),
      ColorStop(150, Color.fromRGBO(16, 102, 118, 1)),
      ColorStop(350, Color.fromRGBO(8, 42, 58, 1)),
    ],
    wave: Color(0xFF4CC6B4),
    crest: Color(0xFFDAFFF4),
    ray: Color.fromRGBO(210, 255, 240, 1),
    rock: [
      Color(0xFF0F3A44),
      Color(0xFF14505A),
      Color(0xFF1F6E74),
      Color(0xFF35938F),
      Color(0xFF6CC4B6),
    ],
    coral: [
      [Color(0xFFFF9A5C), Color(0xFFFFD2A8)],
      [Color(0xFFFF7A62), Color(0xFFFFC0A8)],
      [Color(0xFFF2C14E), Color(0xFFFFF0B0)],
      [Color(0xFFFF8A70), Color(0xFFFFD0C0)],
    ],
    kelp: [Color(0xFF2F8F5C), Color(0xFF64C98A)],
    accent: Color(0xFF3FE0C0),
  ),
  'movies_tv': const OceanThemeLook(
    id: 'movies_tv',
    sky: [
      ColorStop(0.0, Color.fromRGBO(255, 136, 196, 1)),
      ColorStop(0.10, Color.fromRGBO(226, 84, 180, 1)),
      ColorStop(0.26, Color.fromRGBO(150, 52, 168, 1)),
      ColorStop(0.48, Color.fromRGBO(82, 30, 128, 1)),
      ColorStop(0.72, Color.fromRGBO(38, 16, 80, 1)),
      ColorStop(1.0, Color.fromRGBO(12, 8, 40, 1)),
    ],
    glow: Color.fromRGBO(255, 120, 210, 1),
    sun: null,
    clouds: [
      [Color(0xFF5A2A7A), Color(0xFF3C1A5A)],
      [Color(0xFF4A2068), Color(0xFF30124A)],
      [Color(0xFF7A3A8A), Color(0xFF52266A)],
    ],
    island: [Color(0xFF3A1E5A), Color(0xFF1C0E36)],
    band: [Color(0xFF7A3AA8), Color(0xFF3A1E78)],
    reflect: Color.fromRGBO(255, 205, 120, 1),
    glint: Color.fromRGBO(255, 226, 150, 1),
    water: [
      ColorStop(0, Color.fromRGBO(76, 46, 150, 1)),
      ColorStop(150, Color.fromRGBO(44, 26, 104, 1)),
      ColorStop(350, Color.fromRGBO(16, 10, 44, 1)),
    ],
    wave: Color(0xFF8A5AD8),
    crest: Color(0xFFF2C8FF),
    ray: Color.fromRGBO(255, 224, 170, 1),
    rock: [
      Color(0xFF1A0E3A),
      Color(0xFF24124C),
      Color(0xFF3A1E6A),
      Color(0xFF5A3490),
      Color(0xFF8A64C4),
    ],
    coral: [
      [Color(0xFFFF4FD8), Color(0xFFFFB8F0)],
      [Color(0xFFFFD24F), Color(0xFFFFF1B0)],
      [Color(0xFFC45AFF), Color(0xFFECC0FF)],
      [Color(0xFFFF6FA8), Color(0xFFFFC0DC)],
    ],
    kelp: [Color(0xFF5A3A9A), Color(0xFF9A7AD8)],
    accent: Color(0xFFFF4FD8),
  ),
  'gaming_pop': const OceanThemeLook(
    id: 'gaming_pop',
    sky: [
      ColorStop(0.0, Color.fromRGBO(255, 94, 168, 1)),
      ColorStop(0.12, Color.fromRGBO(236, 60, 190, 1)),
      ColorStop(0.30, Color.fromRGBO(168, 40, 206, 1)),
      ColorStop(0.52, Color.fromRGBO(96, 30, 182, 1)),
      ColorStop(0.76, Color.fromRGBO(42, 16, 116, 1)),
      ColorStop(1.0, Color.fromRGBO(14, 8, 52, 1)),
    ],
    glow: Color.fromRGBO(255, 80, 200, 1),
    sun: null,
    clouds: [
      [Color(0xFF6A2AA8), Color(0xFF46188A)],
      [Color(0xFF5A2098), Color(0xFF3A1478)],
      [Color(0xFF8A34B8), Color(0xFF6A2498)],
    ],
    island: [Color(0xFF2A0E5A), Color(0xFF16063A)],
    band: [Color(0xFF3A0E6A), Color(0xFF140834)],
    reflect: Color.fromRGBO(255, 90, 200, 1),
    glint: Color.fromRGBO(0, 240, 255, 1),
    water: [
      ColorStop(0, Color.fromRGBO(58, 30, 140, 1)),
      ColorStop(150, Color.fromRGBO(32, 16, 96, 1)),
      ColorStop(350, Color.fromRGBO(12, 6, 40, 1)),
    ],
    wave: Color(0xFF00D8FF),
    crest: Color(0xFFB8FBFF),
    ray: Color.fromRGBO(200, 140, 255, 1),
    rock: [
      Color(0xFF12083A),
      Color(0xFF1C0C50),
      Color(0xFF2C1474),
      Color(0xFF46249C),
      Color(0xFF7A4AD0),
    ],
    coral: [
      [Color(0xFF00F0FF), Color(0xFFB8FBFF)],
      [Color(0xFFFF3FB4), Color(0xFFFFB8E4)],
      [Color(0xFFB44FFF), Color(0xFFE8C4FF)],
      [Color(0xFF3FFF9E), Color(0xFFC4FFE0)],
    ],
    kelp: [Color(0xFF2A6AD8), Color(0xFF5AB4FF)],
    accent: Color(0xFF00F0FF),
  ),
  'food_drink': const OceanThemeLook(
    id: 'food_drink',
    sky: [
      ColorStop(0.0, Color.fromRGBO(255, 222, 150, 1)),
      ColorStop(0.10, Color.fromRGBO(255, 184, 112, 1)),
      ColorStop(0.24, Color.fromRGBO(252, 140, 96, 1)),
      ColorStop(0.42, Color.fromRGBO(214, 98, 100, 1)),
      ColorStop(0.66, Color.fromRGBO(128, 58, 92, 1)),
      ColorStop(1.0, Color.fromRGBO(58, 28, 62, 1)),
    ],
    glow: Color.fromRGBO(255, 200, 120, 1),
    sun: [Color(0xFFFFF4CC), Color(0xFFFFCF80), Color(0xFFFF9A5A)],
    clouds: [
      [Color(0xFFFFB08A), Color(0xFFE0806A)],
      [Color(0xFFF0A080), Color(0xFFC8705E)],
      [Color(0xFFFFD0A0), Color(0xFFE8A478)],
    ],
    island: [Color(0xFF6A3A4A), Color(0xFF3A1E30)],
    band: [Color(0xFFC8786A), Color(0xFF8A4E6A)],
    reflect: Color.fromRGBO(255, 206, 130, 1),
    glint: Color.fromRGBO(255, 236, 200, 1),
    water: [
      ColorStop(0, Color.fromRGBO(92, 104, 150, 1)),
      ColorStop(150, Color.fromRGBO(64, 62, 104, 1)),
      ColorStop(350, Color.fromRGBO(34, 22, 34, 1)),
    ],
    wave: Color(0xFFE8A08A),
    crest: Color(0xFFFFE6D0),
    ray: Color.fromRGBO(255, 226, 190, 1),
    rock: [
      Color(0xFF2A1622),
      Color(0xFF3A1E2C),
      Color(0xFF583044),
      Color(0xFF7E4C60),
      Color(0xFFB07A8A),
    ],
    coral: [
      [Color(0xFFFF8A5C), Color(0xFFFFD0B0)],
      [Color(0xFFFFB24F), Color(0xFFFFE6B0)],
      [Color(0xFFFF6A7A), Color(0xFFFFC0C8)],
      [Color(0xFFF2D07A), Color(0xFFFFF2C8)],
    ],
    kelp: [Color(0xFF6A8A3A), Color(0xFFA8C46A)],
    accent: Color(0xFFFFB347),
  ),
  'science_nature': const OceanThemeLook(
    id: 'science_nature',
    sky: [
      ColorStop(0.0, Color.fromRGBO(44, 112, 118, 1)),
      ColorStop(0.14, Color.fromRGBO(30, 86, 112, 1)),
      ColorStop(0.36, Color.fromRGBO(20, 56, 98, 1)),
      ColorStop(0.62, Color.fromRGBO(12, 30, 74, 1)),
      ColorStop(1.0, Color.fromRGBO(6, 12, 40, 1)),
    ],
    glow: Color.fromRGBO(120, 255, 220, 1),
    sun: null,
    clouds: null,
    island: [Color(0xFF14424A), Color(0xFF08262E)],
    band: [Color(0xFF1E7A7A), Color(0xFF0E4A5A)],
    reflect: Color.fromRGBO(150, 255, 220, 1),
    glint: Color.fromRGBO(160, 255, 230, 1),
    water: [
      ColorStop(0, Color.fromRGBO(18, 118, 122, 1)),
      ColorStop(150, Color.fromRGBO(10, 72, 92, 1)),
      ColorStop(350, Color.fromRGBO(4, 30, 44, 1)),
    ],
    wave: Color(0xFF2AD0B4),
    crest: Color(0xFFC4FFF0),
    ray: Color.fromRGBO(150, 255, 220, 1),
    rock: [
      Color(0xFF06262E),
      Color(0xFF0A3640),
      Color(0xFF12505A),
      Color(0xFF1E7474),
      Color(0xFF3EA89A),
    ],
    coral: [
      [Color(0xFF5FFFB0), Color(0xFFD0FFE8)],
      [Color(0xFF3FD0FF), Color(0xFFC0F2FF)],
      [Color(0xFFB0FF5F), Color(0xFFE8FFC4)],
      [Color(0xFF5FE0FF), Color(0xFFD0F6FF)],
    ],
    kelp: [Color(0xFF1E8A6A), Color(0xFF5FDCAA)],
    accent: Color(0xFF5FFFB0),
  ),
  'music_arts': const OceanThemeLook(
    id: 'music_arts',
    sky: [
      ColorStop(0.0, Color.fromRGBO(255, 214, 130, 1)),
      ColorStop(0.10, Color.fromRGBO(232, 176, 120, 1)),
      ColorStop(0.26, Color.fromRGBO(172, 120, 150, 1)),
      ColorStop(0.46, Color.fromRGBO(100, 72, 162, 1)),
      ColorStop(0.70, Color.fromRGBO(52, 40, 128, 1)),
      ColorStop(1.0, Color.fromRGBO(22, 18, 70, 1)),
    ],
    glow: Color.fromRGBO(255, 210, 120, 1),
    sun: null,
    clouds: [
      [Color(0xFFA88AD0), Color(0xFF7A62AA)],
      [Color(0xFF9478C4), Color(0xFF6A5498)],
      [Color(0xFFE6C0A0), Color(0xFFC09A88)],
    ],
    island: [Color(0xFF3A3070), Color(0xFF1E1A48)],
    band: [Color(0xFF6A5AB8), Color(0xFF3A3488)],
    reflect: Color.fromRGBO(255, 210, 120, 1),
    glint: Color.fromRGBO(255, 232, 170, 1),
    water: [
      ColorStop(0, Color.fromRGBO(60, 70, 170, 1)),
      ColorStop(150, Color.fromRGBO(36, 40, 120, 1)),
      ColorStop(350, Color.fromRGBO(14, 14, 50, 1)),
    ],
    wave: Color(0xFF8A86E8),
    crest: Color(0xFFFFE6A8),
    ray: Color.fromRGBO(255, 230, 180, 1),
    rock: [
      Color(0xFF141038),
      Color(0xFF1E184C),
      Color(0xFF30286E),
      Color(0xFF4A4096),
      Color(0xFF7A70C8),
    ],
    coral: [
      [Color(0xFFFFD166), Color(0xFFFFF0B8)],
      [Color(0xFFFF7AA8), Color(0xFFFFC8DC)],
      [Color(0xFFA88AFF), Color(0xFFE0D4FF)],
      [Color(0xFFFFB46A), Color(0xFFFFE0B8)],
    ],
    kelp: [Color(0xFF4A5AB8), Color(0xFF8A9AFF)],
    accent: Color(0xFFFFD166),
  ),
  'sports': const OceanThemeLook(
    id: 'sports',
    sky: [
      ColorStop(0.0, Color.fromRGBO(255, 206, 120, 1)),
      ColorStop(0.10, Color.fromRGBO(210, 190, 170, 1)),
      ColorStop(0.26, Color.fromRGBO(120, 150, 230, 1)),
      ColorStop(0.48, Color.fromRGBO(52, 96, 212, 1)),
      ColorStop(0.74, Color.fromRGBO(24, 50, 150, 1)),
      ColorStop(1.0, Color.fromRGBO(10, 22, 80, 1)),
    ],
    glow: Color.fromRGBO(255, 220, 120, 1),
    sun: null,
    clouds: [
      [Color(0xFFA8C4FF), Color(0xFF7A9AE0)],
      [Color(0xFF94B4F4), Color(0xFF6A8AD4)],
      [Color(0xFFFFE0B0), Color(0xFFE8C094)],
    ],
    island: [Color(0xFF203A8A), Color(0xFF0E1E54)],
    band: [Color(0xFF3A6AE0), Color(0xFF1A3AA8)],
    reflect: Color.fromRGBO(255, 214, 90, 1),
    glint: Color.fromRGBO(255, 236, 170, 1),
    water: [
      ColorStop(0, Color.fromRGBO(36, 96, 210, 1)),
      ColorStop(150, Color.fromRGBO(20, 58, 150, 1)),
      ColorStop(350, Color.fromRGBO(8, 22, 60, 1)),
    ],
    wave: Color(0xFF5A9AFF),
    crest: Color(0xFFE0ECFF),
    ray: Color.fromRGBO(220, 236, 255, 1),
    rock: [
      Color(0xFF0A1644),
      Color(0xFF10205A),
      Color(0xFF1A3480),
      Color(0xFF2C52B0),
      Color(0xFF5A86E0),
    ],
    coral: [
      [Color(0xFFFFD23F), Color(0xFFFFF2B0)],
      [Color(0xFFFF5A5A), Color(0xFFFFC0C0)],
      [Color(0xFF3FD0FF), Color(0xFFC0F0FF)],
      [Color(0xFFFFFFFF), Color(0xFFFFE68A)],
    ],
    kelp: [Color(0xFF2A8A5A), Color(0xFF5ACC8A)],
    accent: Color(0xFFFFD23F),
  ),
  'words': const OceanThemeLook(
    id: 'words',
    sky: [
      ColorStop(0.0, Color.fromRGBO(244, 222, 168, 1)),
      ColorStop(0.12, Color.fromRGBO(206, 184, 150, 1)),
      ColorStop(0.30, Color.fromRGBO(120, 124, 156, 1)),
      ColorStop(0.52, Color.fromRGBO(56, 72, 136, 1)),
      ColorStop(0.76, Color.fromRGBO(26, 38, 96, 1)),
      ColorStop(1.0, Color.fromRGBO(12, 18, 58, 1)),
    ],
    glow: Color.fromRGBO(255, 232, 170, 1),
    sun: [Color(0xFFFFF6D8), Color(0xFFF6DC9A), Color(0xFFE8BC6A)],
    clouds: [
      [Color(0xFFD8CBB0), Color(0xFFA89A86)],
      [Color(0xFFC4B8A4), Color(0xFF968A7A)],
      [Color(0xFFF2E2BC), Color(0xFFD0BC94)],
    ],
    island: [Color(0xFF2A3468), Color(0xFF141A42)],
    lighthouse: LighthousePalette(
      body: Color(0xFFEFE2C0),
      stripe: Color(0xFF3A5AA8),
      cap: Color(0xFF1E2650),
      lamp: Color.fromRGBO(255, 232, 160, 1),
      beam: Color.fromRGBO(255, 236, 180, 1),
    ),
    band: [Color(0xFF4A5AA0), Color(0xFF26367A)],
    reflect: Color.fromRGBO(255, 226, 150, 1),
    glint: Color.fromRGBO(255, 240, 200, 1),
    water: [
      ColorStop(0, Color.fromRGBO(34, 70, 146, 1)),
      ColorStop(150, Color.fromRGBO(20, 44, 104, 1)),
      ColorStop(350, Color.fromRGBO(8, 18, 48, 1)),
    ],
    wave: Color(0xFF5A7AD0),
    crest: Color(0xFFF6E8C4),
    ray: Color.fromRGBO(250, 236, 200, 1),
    rock: [
      Color(0xFF0C1236),
      Color(0xFF121A48),
      Color(0xFF1E2C6A),
      Color(0xFF344A94),
      Color(0xFF6A82C4),
    ],
    coral: [
      [Color(0xFFF3D58A), Color(0xFFFFF4D0)],
      [Color(0xFFE8A86A), Color(0xFFFFD8B0)],
      [Color(0xFF9AB4FF), Color(0xFFDCE6FF)],
      [Color(0xFFF2C27A), Color(0xFFFFECCC)],
    ],
    kelp: [Color(0xFF3A6A7A), Color(0xFF7AB0B8)],
    accent: Color(0xFFF3D58A),
  ),
};

OceanThemeLook lookForPack(String? id) =>
    (id != null ? kPackThemes[id] : null) ?? kSunsetLook;
