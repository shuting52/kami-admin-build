import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';

// 卡密后台手机版 v1.4.4：功能对齐桌面后台
// 新年红金主题（与桌面同一套）：深红渐变 #4A0D16→#701423→#931E2E
// 金色光晕+金粉粒子+淡淡祥云纹（去斜纹）；金 #C9A227/亮金 #E8C766/
// 奶油玻璃 #FFF6E0/深棕字 #3D1608/次字 #8C4A1F/红底奶油字 #FFEFC4；
// 字体系统默认中文（不打包字体）；按钮胶囊高48、卡片圆角24、
// 输入框圆角20高48、间距8。液态玻璃组件规格依据
// liquidglass.onemorethink.dev/docs/action-button：material clear/tinted、
// tint 0.6、高度 32/40/48/64、一行统一、间距8、胶囊、ActionButton 水滴。
// API 对接现有 Worker，请求格式与桌面 admin.py 一致：
// POST JSON，body 带 admin_password，请求头带 X-Admin-Password。

// ---------- 设计令牌（与混剪/桌面统一） ----------
const _deepBlue = Color(0xFF4A0D16); // 深红渐变·顶
const _midBlue = Color(0xFFFFF8E7); // 奶油（弹窗/下拉底）
const _bgBlue = Color(0xFF931E2E); // 深红渐变·底
const _ice = Color(0xFF3D1608); // 深棕字（奶油底可读）
const _lightCyan = Color(0xFF8C4A1F); // 次字/标签（奶油底）
const _primary = Color(0xFFC9A227); // 金（主按钮/选中）
const _primaryTint60 = Color(0x99C9A227); // 金 tint 0.6
const _cyan = Color(0xFFC9A227); // 金色强调/描边
const _cardBg = Color(0xE6FFF6E0); // 奶油玻璃卡底
const _creamOnRed = Color(0xFFFFEFC4); // 红底奶油字
const _goldBright = Color(0xFFE8C766); // 亮金
const _appVersion = '1.4.4'; // 本机版本，查 /app-version 比对
const _gap = 8.0; // 统一间距
const _cardRadius = 24.0; // 卡片圆角
const _inputRadius = 20.0; // 输入框圆角
const _inputHeight = 48.0; // 输入框高
const _lgTint = 0.6; // tinted 材质染色不透明度

/// 液态玻璃材质：clear 清透（零染色）/ tinted 染色（tint 0.6）
enum GlassMaterial { clear, tinted }

/// 按钮高度档：sm32 / md40 / lg48（默认）/ xl64
enum GlassSize {
  sm(32),
  md(40),
  lg(48),
  xl(64);

  const GlassSize(this.height);
  final double height;
}

/// 全局主题：系统默认中文字体（不设 fontFamily），组件尺寸全站统一。
ThemeData _appTheme() {
  const capsule = StadiumBorder(); // 胶囊
  return ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: _deepBlue,
    colorScheme: const ColorScheme.light(
      primary: _primary,
      secondary: _cyan,
      surface: _midBlue,
      onSurface: _ice,
    ),
    useMaterial3: true,
    textTheme: const TextTheme(
      titleLarge: TextStyle(color: _ice, fontSize: 20, fontWeight: FontWeight.bold),
      titleMedium: TextStyle(color: _ice, fontSize: 16, fontWeight: FontWeight.w600),
      bodyMedium: TextStyle(color: _ice, fontSize: 15),
      bodySmall: TextStyle(color: _lightCyan, fontSize: 13),
    ),
    iconTheme: const IconThemeData(color: _ice),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: _primaryTint60, // tinted tint0.6
        foregroundColor: _ice, // 金底深棕字
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: capsule,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.transparent, // clear
        foregroundColor: _ice,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        side: BorderSide(color: _cyan.withValues(alpha: 0.55)),
        shape: capsule,
        textStyle: const TextStyle(fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: _lightCyan,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: capsule,
        textStyle: const TextStyle(fontSize: 15),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.transparent,
      isDense: true,
      labelStyle: const TextStyle(color: _lightCyan, fontSize: 15),
      hintStyle: const TextStyle(color: _lightCyan, fontSize: 15),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_inputRadius),
        borderSide: BorderSide(color: _cyan.withValues(alpha: 0.55)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_inputRadius),
        borderSide: const BorderSide(color: _cyan, width: 1.6),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_cardRadius),
        side: BorderSide(color: _cyan.withValues(alpha: 0.55)),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected) ? _primary : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(_ice), // 金底深棕勾
      side: const BorderSide(color: _cyan),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: _cyan,
      linearTrackColor: _cardBg,
    ),
    dividerTheme: DividerThemeData(color: _cyan.withValues(alpha: 0.35)),
  );
}

/// 输入框装饰：圆角20、高48（isDense+纵向padding14+字号15），标签不浮动。
InputDecoration _inputDec(String label) => InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.never,
      labelStyle: const TextStyle(color: _lightCyan, fontSize: 15),
      filled: true,
      fillColor: Colors.transparent, // clear：玻璃下透背景
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_inputRadius),
        borderSide: BorderSide(color: _cyan.withValues(alpha: 0.55)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_inputRadius),
        borderSide: const BorderSide(color: _cyan, width: 1.6),
      ),
    );

/// 输入框外壳：定高48 + 液态玻璃圆角20
Widget _glassInput(Widget child) => SizedBox(
      height: _inputHeight,
      child: LiquidGlass(radius: _inputRadius, child: child),
    );

const tiers = <String, String>{
'trial15': '青铜·15分钟试用（激活后15分钟到期）',
'experience1h': '白银·1小时体验（激活后1小时到期）',
'day': '黄金·1天（激活后24小时到期）',
'month': '铂金·1个月（激活后30天到期）',
'quarter': '钻石·1季度（激活后90天到期）',
'year': '星耀·1年（激活后365天到期）',
'forever': '王者·永久（永不过期）',
};
const tierShort = <String, String>{
'trial15': '青铜·15分钟试用', 'experience1h': '白银·1小时体验',
'hour': '白银·1小时体验', 'day': '黄金·1天', 'month': '铂金·1个月',
'quarter': '钻石·1季度', 'year': '星耀·1年', 'forever': '王者·永久',
};

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  ErrorWidget.builder = (details) => SimpleFallback(error: '${details.exception}');
  runZonedGuarded(() => runApp(const KamiApp()), (e, s) {
    FlutterError.reportError(FlutterErrorDetails(exception: e, stack: s));
  });
}

class KamiApp extends StatelessWidget {
const KamiApp({super.key});
@override
Widget build(BuildContext context) {
return MaterialApp(
title: '卡密后台',
debugShowCheckedModeBanner: false,
theme: _appTheme(),
home: const SplashPage(),
);
}
}

// ---------- 小肥鱼启动特效 ----------
class SplashPage extends StatefulWidget {
const SplashPage({super.key});
@override
State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
with SingleTickerProviderStateMixin {
late final AnimationController _c =
AnimationController(vsync: this, duration: const Duration(seconds: 4))
..addStatusListener((s) {
if (s == AnimationStatus.completed) _go();
})
..forward();
bool _done = false;
void _go() {
if (_done || !mounted) return;
_done = true;
Navigator.of(context).pushReplacement(
MaterialPageRoute(builder: (_) => const AdminPage()));
}

@override
void dispose() {
_c.dispose();
super.dispose();
}

@override
Widget build(BuildContext context) {
return GestureDetector(
onTap: _go,
child: Scaffold(
body: Stack(children: [
const Positioned.fill(child: TechBg()),
AnimatedBuilder(
animation: _c,
builder: (_, __) => CustomPaint(
size: Size.infinite,
painter: FatFishPainter(_c.value),
),
),
const Align(
alignment: Alignment(0, 0.62),
child: Text('卡密后台',
style: TextStyle(
color: _creamOnRed, fontSize: 26, fontWeight: FontWeight.bold,
letterSpacing: 4)),
),
const Align(
alignment: Alignment(0, 0.78),
child: Text('点任意处跳过',
style: TextStyle(color: Color(0xCCFFEFC4), fontSize: 13)),
),
]),
),
);
}
}

/// 圆滚滚金橙小肥鱼：从左游到中央，摆尾、扇鳍、吐泡泡、水波纹
class FatFishPainter extends CustomPainter {
FatFishPainter(this.t);
final double t; // 0..1

@override
void paint(Canvas canvas, Size size) {
try { _paint(canvas, size); } catch (_) {}
}
void _paint(Canvas canvas, Size size) {
final swim = Curves.easeOutCubic.transform(math.min(t / 0.82, 1.0));
final cx = -70 + (size.width / 2 + 70) * swim;
final cy = size.height * 0.42 + math.sin(t * math.pi * 6) * 14;
final tailSwing = math.sin(t * math.pi * 2 * 6) * 0.45; // 约 6Hz 摆尾
final finFlap = math.sin(t * math.pi * 2 * 6 + 1) * 0.5;

// 水波纹
final ripple = Paint()
..style = PaintingStyle.stroke
..strokeWidth = 2.5;
for (var i = 0; i < 4; i++) {
final p = (t * 2 + i / 4) % 1.0;
ripple.color = _goldBright.withValues(alpha: (1 - p) * 0.55);
canvas.drawOval(
Rect.fromCenter(
center: Offset(cx, cy + 62),
width: 60 + p * 190,
height: 14 + p * 34),
ripple);
}

// 泡泡（从嘴边升起）
final bubble = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6;
for (var i = 0; i < 22; i++) {
final p = (t * 1.6 + i / 22) % 1.0;
final bx = cx + 58 + math.sin(i * 2.7 + t * 9) * 16 + p * 26;
final by = cy - 6 - p * 210;
bubble.color = _creamOnRed.withValues(alpha: (1 - p) * 0.8);
canvas.drawCircle(Offset(bx, by), 3 + (i % 4) * 2.2, bubble);
}

canvas.save();
canvas.translate(cx, cy);

// 尾巴
canvas.save();
canvas.translate(-52, 0);
canvas.rotate(tailSwing);
final tail = Path()
..moveTo(0, 0)
..quadraticBezierTo(-34, -30, -44, -38)
..quadraticBezierTo(-30, 0, -44, 38)
..quadraticBezierTo(-34, 30, 0, 0);
canvas.drawPath(
tail, Paint()..color = const Color(0xFFF2994A));
canvas.restore();

// 背鳍
canvas.save();
canvas.translate(-6, -46);
canvas.rotate(finFlap * 0.35);
final dorsal = Path()
..moveTo(-26, 6)
..quadraticBezierTo(0, -26, 30, 4)
..quadraticBezierTo(0, -4, -26, 6);
canvas.drawPath(dorsal, Paint()..color = const Color(0xFFF2994A));
canvas.restore();

// 圆身体
final bodyRect = Rect.fromCenter(
center: Offset.zero, width: 132, height: 104);
canvas.drawOval(
bodyRect,
Paint()
..shader = const LinearGradient(
begin: Alignment.topCenter,
end: Alignment.bottomCenter,
colors: [Color(0xFFFFC24B), Color(0xFFF2994A), Color(0xFFE86A17)],
).createShader(bodyRect));
// 肚皮
canvas.drawOval(
Rect.fromCenter(
center: const Offset(10, 22), width: 88, height: 56),
Paint()..color = const Color(0xFFFFE3B3));
// 鳞片弧线
final scale = Paint()
..style = PaintingStyle.stroke
..strokeWidth = 1.6
..color = const Color(0x55B84A00);
for (var r = 0; r < 3; r++) {
for (var c = 0; c < 4; c++) {
canvas.drawArc(
Rect.fromCenter(
center: Offset(-38 + c * 22.0 + (r.isOdd? 11: 0),
-26 + r * 22.0),
width: 24,
height: 24),
0.15 * math.pi,
0.7 * math.pi,
false,
scale);
}
}
// 胸鳍
canvas.save();
canvas.translate(2, 20);
canvas.rotate(0.5 + finFlap * 0.45);
canvas.drawOval(
Rect.fromCenter(center: const Offset(14, 0), width: 40, height: 20),
Paint()..color = const Color(0xFFF2994A));
canvas.restore();

// 腮红
canvas.drawOval(
Rect.fromCenter(center: const Offset(38, 12), width: 22, height: 13),
Paint()..color = const Color(0x88FF7B7B));
// 眼睛（高光）
canvas.drawCircle(
const Offset(40, -14), 8.5, Paint()..color = const Color(0xFF331A00));
canvas.drawCircle(
const Offset(43, -17), 3, Paint()..color = Colors.white);
// 嘟嘴
canvas.drawOval(
Rect.fromCenter(center: const Offset(64, 4), width: 13, height: 10),
Paint()..color = const Color(0xFFD94F30));
canvas.restore();
}

@override
bool shouldRepaint(FatFishPainter old) => old.t!= t;
}


// ---------- 液态折射玻璃统一 v2（卡密新年红金款，boli 参数） ----------
// 参数：圆角24 / 折射高33.6 / 折射强67.2 / 色散 / 高光0.8 / 模糊0 /
// vibrancy1.5 / clear 奶油玻璃底（红底上保证深棕字可读），tinted 金染色。
// 真 fragment shader 说明：Flutter 的 FragmentProgram 只能从 asset 加载
// .frag 文件、还须在 pubspec 注册 shaders，且 backdrop 位移采样依赖
// ImageFilter.shader 的 Flutter 版本；本机无 Flutter 可编译验证，单改
// main.dart 做不了真位移。故按备选走 CustomPainter 边缘位移近似：
// 以圆角矩形 SDF 同心内缩描边模拟折射带，强度剖面用 circleMap
// profile=sqrt(1-(d/33.6)^2)（边缘最强、向内33.6px衰减到0），
// 描边颜色取奶油→亮金→金→深红的背景色阶模拟被弯折的背景，金/红双边错位
// 模拟色散，左上边缘镜面高光峰值0.8。vibrancy 是真做：BackdropFilter
// 套饱和度1.5色彩矩阵；模糊0=不做模糊、清透不磨砂。
// 默认圆角 = 卡片圆角24（_cardRadius），按钮胶囊=高/2，输入框20
const _lgRefractHeight = 33.6; // 折射带深度(px)
const _lgRefractAmount = 67.2; // 折射强度(boli标度，映射到边缘带峰值不透明度)
const _lgHighlight = 0.8; // 边缘镜面高光峰值
const _lgVibrancy = 1.5; // 背景饱和度倍率
// 饱和度1.5色彩矩阵（luminance权重0.2126/0.7152/0.0722）
const _lgSaturate = ColorFilter.matrix(<double>[
  1.3937, -0.3576, -0.0361, 0, 0,
  -0.1063, 1.1424, -0.0361, 0, 0,
  -0.1063, -0.3576, 1.4639, 0, 0,
  0, 0, 0, 1, 0,
]);

class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.material = GlassMaterial.clear,
    this.tintColor = _primary,
    this.radius = _cardRadius,
  });
  final Widget child;
  final GlassMaterial material; // clear 清透 / tinted 染色 tint0.6
  final Color tintColor;
  final double radius; // 卡片24 / 输入框20 / 胶囊=高/2
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        // vibrancy1.5真饱和 + 模糊0（sigma0清透不磨砂）
        filter: ui.ImageFilter.compose(
          outer: _lgSaturate,
          inner: ui.ImageFilter.blur(sigmaX: 0, sigmaY: 0),
        ),
        child: Stack(children: [
          // tinted：金以 0.6 不透明度染色；clear：奶油玻璃底（红底上保可读）
          Positioned.fill(
            child: ColoredBox(
                color: material == GlassMaterial.tinted
                    ? tintColor.withValues(alpha: _lgTint)
                    : _cardBg),
          ),
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                  painter: _LiquidGlassPainter(radius: radius)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _LiquidGlassPainter extends CustomPainter {
  const _LiquidGlassPainter({this.radius = _cardRadius});
  final double radius;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect =
        RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.save();
    canvas.clipRRect(rrect);
    // 零底色：不铺底，只画折射边缘带
    // SDF同心内缩描边 + circleMap剖面，模拟33.6px深的边缘位移折射
    const steps = 14;
    final maxDepth = math.min(_lgRefractHeight,
        math.min(size.width, size.height) / 2);
    final peak = (_lgRefractAmount / 67.2) * 0.42; // 强67.2→峰值0.42
    for (var i = 0; i < steps; i++) {
      final d = maxDepth * i / steps;
      final x = d / _lgRefractHeight; // 0=边缘 1=带内缘
      final profile = math.sqrt(math.max(0.0, 1 - x * x)); // circleMap
      if (profile <= 0.01) continue;
      final inset = rect.deflate(d);
      final rr = RRect.fromRectAndRadius(
          inset, Radius.circular(math.max(0.0, radius - d)));
      canvas.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = maxDepth / steps + 0.8
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _creamOnRed.withValues(alpha: peak * profile),
              _goldBright.withValues(alpha: peak * 0.85 * profile),
              _primary.withValues(alpha: peak * 0.7 * profile),
              _bgBlue.withValues(alpha: peak * 0.55 * profile),
            ],
            stops: const [0, 0.35, 0.7, 1],
          ).createShader(rect),
      );
    }
    // 左上斜向柔光（弱，不洗字；0.8峰值只放在边缘镜面线上）
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.16),
            Colors.transparent,
          ],
          stops: const [0, 0.45],
        ).createShader(rect),
    );
    canvas.restore();
    // 色散：金边向左上错位、红边向右下错位（内缩1px保证在裁剪内可见）
    final inner = RRect.fromRectAndRadius(
        rect.deflate(1.1), Radius.circular(math.max(0.0, radius - 1.1)));
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width / 2, size.height));
    canvas.drawRRect(
      inner.shift(const Offset(-1.4, -1.4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xB3C9A227), // 色散·金边
    );
    canvas.restore();
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.clipRect(
        Rect.fromLTWH(size.width / 2, 0, size.width / 2, size.height));
    canvas.drawRRect(
      inner.shift(const Offset(1.4, 1.4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0x99A31621), // 色散·红边
    );
    canvas.restore();
    // 边缘镜面高光：左上峰值0.8→右下衰减到近0（45°光向）
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          rect.deflate(0.7), Radius.circular(math.max(0.0, radius - 0.7))),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: _lgHighlight),
            _goldBright.withValues(alpha: 0.38),
            Colors.white.withValues(alpha: 0.06),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_LiquidGlassPainter old) => old.radius != radius;
}


// ---------- 液态玻璃按钮组件（action-button 规格） ----------
// material clear/tinted（tint0.6）、高度 32/40/48/64、胶囊、一行统一、间距8。

/// 普通玻璃按钮（即时动作）：胶囊，默认 lg 高48。
class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.material = GlassMaterial.clear,
    this.size = GlassSize.lg,
    this.expand = false,
    this.tintColor = _primary,
    this.fontSize,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GlassMaterial material;
  final GlassSize size;
  final bool expand;
  final Color tintColor;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final h = size.height;
    final fs = fontSize ??
        switch (size) {
          GlassSize.sm => 13.0,
          GlassSize.md => 14.0,
          GlassSize.lg => 16.0,
          GlassSize.xl => 18.0,
        };
    return SizedBox(
      height: h,
      width: expand ? double.infinity : null,
      child: Opacity(
        opacity: onPressed == null ? 0.45 : 1,
        child: LiquidGlass(
          material: material,
          tintColor: tintColor,
          radius: h / 2, // 胶囊
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              customBorder: const StadiumBorder(),
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: size == GlassSize.sm ? 12 : 16),
                child: Row(
                  mainAxisSize:
                      expand ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, color: _ice, size: h * 0.42),
                      const SizedBox(width: _gap),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _ice,
                          fontSize: fs,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 圆形玻璃图标按钮（标题栏用，默认 md 高40）。
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = GlassSize.md,
    this.material = GlassMaterial.clear,
  });
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final GlassSize size;
  final GlassMaterial material;

  @override
  Widget build(BuildContext context) {
    final h = size.height;
    final btn = SizedBox(
      width: h,
      height: h,
      child: Opacity(
        opacity: onPressed == null ? 0.45 : 1,
        child: LiquidGlass(
          material: material,
          radius: h / 2,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: Icon(icon, color: _ice, size: h * 0.5),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

enum _ActionState { idle, pending, success, error }

/// ActionButton 水滴：一屏一个异步提交动作。
/// idle 箭头水滴与主体分离（间距8）；按下水滴经黏桥融进主体；
/// pending 标签变 pendingLabel + 转圈；success 标签变 successLabel + 对勾，
/// 玻璃微胀一下并停留合并（resetAfter 到期才重新分离，null=一直停留）；
/// error 水滴重新分离，标签变 errorLabel 直到下一次按下。
/// Flutter 无 gooey/metaball 着色器，水滴融合为近似：水滴宽度+间距
/// 动画收缩、黏桥高度按 sin 曲线先胀后收，液态玻璃本体仍是近似折射。
class GlassActionButton extends StatefulWidget {
  const GlassActionButton({
    super.key,
    required this.label,
    required this.onAction,
    this.pendingLabel,
    this.successLabel,
    this.errorLabel,
    this.material = GlassMaterial.tinted,
    this.size = GlassSize.lg,
    this.expand = true,
    this.enabled = true,
    this.resetAfter,
  });
  final String label;
  final Future<void> Function() onAction;
  final String? pendingLabel;
  final String? successLabel;
  final String? errorLabel;
  final GlassMaterial material;
  final GlassSize size;
  final bool expand;
  final bool enabled;
  final Duration? resetAfter;

  @override
  State<GlassActionButton> createState() => _GlassActionButtonState();
}

class _GlassActionButtonState extends State<GlassActionButton>
    with TickerProviderStateMixin {
  _ActionState _state = _ActionState.idle;
  Timer? _resetTimer;
  late final AnimationController _merge = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 450));
  late final AnimationController _swell = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 320));

  @override
  void dispose() {
    _resetTimer?.cancel();
    _merge.dispose();
    _swell.dispose();
    super.dispose();
  }

  Future<void> _press() async {
    if (!widget.enabled || _state == _ActionState.pending) return;
    _resetTimer?.cancel();
    setState(() => _state = _ActionState.pending);
    _merge.forward(); // 水滴融进主体
    try {
      await widget.onAction();
      if (!mounted) return;
      setState(() => _state = _ActionState.success);
      // 成功微胀：胀起后松开
      await _swell.forward();
      if (mounted) _swell.reverse();
      final reset = widget.resetAfter;
      if (reset != null && mounted) {
        _resetTimer = Timer(reset, () {
          if (!mounted) return;
          setState(() => _state = _ActionState.idle);
          _merge.reverse(); // 水滴重新分离
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _state = _ActionState.error);
      _merge.reverse(); // 失败：水滴分离回去
    }
  }

  String get _label => switch (_state) {
        _ActionState.pending => widget.pendingLabel ?? widget.label,
        _ActionState.success => widget.successLabel ?? widget.label,
        _ActionState.error => widget.errorLabel ?? widget.label,
        _ActionState.idle => widget.label,
      };

  @override
  Widget build(BuildContext context) {
    final h = widget.size.height;
    return Semantics(
      button: true,
      label: _label,
      child: AnimatedBuilder(
        animation: Listenable.merge([_merge, _swell]),
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_merge.value);
          final dropletW = h * (1 - t);
          final gapW = _gap * (1 - t);
          final scale = 1 + 0.03 * Curves.easeOut.transform(_swell.value);
          final dim = !widget.enabled && _state == _ActionState.idle;
          return Opacity(
            opacity: dim ? 0.45 : 1,
            child: Transform.scale(
              scale: scale,
              child: SizedBox(
                height: h,
                width: widget.expand ? double.infinity : null,
                child: Row(children: [
                  Expanded(
                    child: LiquidGlass(
                      material: widget.material,
                      radius: h / 2, // 胶囊
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _press,
                          customBorder: const StadiumBorder(),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: AnimatedSwitcher(
                                  duration:
                                      const Duration(milliseconds: 200),
                                  child: Text(
                                    _label,
                                    key: ValueKey(_label),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: _ice,
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              if (_state == _ActionState.pending) ...[
                                const SizedBox(width: _gap),
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: _ice),
                                ),
                              ],
                              if (_state == _ActionState.success) ...[
                                const SizedBox(width: _gap),
                                const Icon(Icons.check,
                                    color: _ice, size: 20),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (dropletW > 0.5) ...[
                    // 黏桥：融合中途先胀后收（gooey 近似）
                    SizedBox(
                      width: gapW,
                      height: h,
                      child: CustomPaint(
                          painter: _BridgePainter(t: t, height: h)),
                    ),
                    SizedBox(
                      width: dropletW,
                      height: h,
                      child: LiquidGlass(
                        material: widget.material,
                        radius: h / 2, // 水滴圆
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: _press,
                            customBorder: const CircleBorder(),
                            child: Opacity(
                              opacity: (1 - t).clamp(0.0, 1.0),
                              child: Icon(Icons.arrow_forward,
                                  color: _ice, size: h * 0.45),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 水滴融合黏桥：高度随融合进度 sin 曲线胀缩，颜色金 tint0.6。
class _BridgePainter extends CustomPainter {
  const _BridgePainter({required this.t, required this.height});
  final double t;
  final double height;
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1 || size.width <= 0) return;
    final bh = height * (0.3 + 0.45 * math.sin(t * math.pi));
    final rect = Rect.fromCenter(
        center: Offset(size.width / 2, height / 2),
        width: size.width + 2,
        height: bh);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(bh / 2)),
      Paint()..color = _primaryTint60,
    );
  }

  @override
  bool shouldRepaint(_BridgePainter old) =>
      old.t != t || old.height != height;
}

// ---------- 新年红金背景 ----------
class TechBg extends StatelessWidget {
const TechBg({super.key});
@override
Widget build(BuildContext context) {
return CustomPaint(painter: _BgPainter(), size: Size.infinite);
}
}

class _BgPainter extends CustomPainter {
@override
void paint(Canvas canvas, Size size) {
try { _paint(canvas, size); } catch (_) {
  canvas.drawRect(Offset.zero & size, Paint()..color = _deepBlue);
}
}
void _paint(Canvas canvas, Size size) {
final rect = Offset.zero & size;
// 深红渐变（中段 #701423）
canvas.drawRect(
rect,
Paint()
..shader = const LinearGradient(
begin: Alignment.topCenter,
end: Alignment.bottomCenter,
colors: [_deepBlue, Color(0xFF701423), _bgBlue],
stops: [0, 0.52, 1],
).createShader(rect));
// 灯笼金光晕（给折射边缘带提供可弯折的色阶）
for (final blob in <(Offset, double, Color)>[
(Offset(size.width * 0.88, size.height * 0.12), size.width * 0.55, _goldBright),
(Offset(size.width * 0.04, size.height * 0.44), size.width * 0.48, _primary),
(Offset(size.width * 0.80, size.height * 0.82), size.width * 0.52, _primary),
(Offset(size.width * 0.16, size.height * 0.92), size.width * 0.42, _goldBright),
]) {
canvas.drawCircle(
blob.$1,
blob.$2,
Paint()
..shader = RadialGradient(colors: [
blob.$3.withValues(alpha: 0.18),
Colors.transparent,
]).createShader(Rect.fromCircle(center: blob.$1, radius: blob.$2)));
}
// 正交网格线（淡金，不抢字；无斜纹）
final grid = Paint()
..color = _goldBright.withValues(alpha: 0.05)
..strokeWidth = 1;
for (var x = 0.0; x <= size.width; x += 32) {
canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
}
for (var y = 0.0; y <= size.height; y += 32) {
canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
}
// 淡淡祥云纹：角落同心弧线，金色低透明，无年份字
final cloud = Paint()
..style = PaintingStyle.stroke
..strokeWidth = 2;
for (final c in <(Offset, double)>[
(Offset(size.width * 0.08, size.height * 0.10), 1.0),
(Offset(size.width * 0.92, size.height * 0.88), 1.15),
(Offset(size.width * 0.90, size.height * 0.16), 0.7),
]) {
for (var k = 0; k < 3; k++) {
final r0 = (26 + k * 18) * c.$2;
cloud.color = _goldBright.withValues(alpha: 0.13 - k * 0.03);
canvas.drawArc(
Rect.fromCenter(center: c.$1, width: r0 * 2, height: r0 * 1.24),
0.26, 2.62, false, cloud);
canvas.drawArc(
Rect.fromCenter(center: c.$1, width: r0 * 1.1, height: r0 * 0.8),
3.49, 2.44, false, cloud);
}
}
// 无斜线纹样：只留渐变+正交网格+光晕+祥云+粒子点
// 粒子点（固定种子，画面稳定不跳）
final rnd = math.Random(42);
final nodes = <Offset>[
for (var i = 0; i < 46; i++)
Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
];
for (var i = 0; i < nodes.length; i++) {
final c = i % 5 == 0 ? _primary : (i % 3 == 0 ? _creamOnRed : _goldBright);
canvas.drawCircle(nodes[i], 5.5,
Paint()..color = c.withValues(alpha: 0.16));
canvas.drawCircle(nodes[i], 1.6 + (i % 3) * 0.7,
Paint()..color = c.withValues(alpha: 0.35));
}
}

@override
bool shouldRepaint(_BgPainter old) => false;
}

// ---------- 主界面 ----------
class CardRow {
CardRow({required this.key, this.id = '', this.tier = '', this.note = ''});
String key; // 完整卡密（服务器 list 返回；老卡无明文时为 ****尾号，靠 id 操作）
String id; // 服务器 id=key_hash
String tier;
String note;
Map<String, dynamic> st = {}; // 服务器状态
bool selected = false;
String get hint {
final norm = key.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
return norm.length >= 4? norm.substring(norm.length - 4): norm;
}
}

class AdminPage extends StatefulWidget {
const AdminPage({super.key});
@override
State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
final _server =
TextEditingController(text: 'https://license.chengshuting.eu.cc');
final _password = TextEditingController();
final _count = TextEditingController(text: '1');
final _note = TextEditingController();
bool _showPw = false;
bool _busy = false;
String _tier = 'month';
String _msg = '';
List<CardRow> _rows = [];
List<String> _lastKeys = [];

File get _histFile =>
File('${Directory.systemTemp.path}/kami_admin_hist.json');

@override
void initState() {
super.initState();
_loadHist();
WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdate(false));
}

Future<void> _loadHist() async {
try {
final raw = await _histFile.readAsString();
final decoded = jsonDecode(raw);
if (decoded is! List || !mounted) return;
setState(() {
_rows = decoded.whereType<Map>().map((e) => CardRow(
key: '${e['key'] ?? ''}', tier: '${e['tier'] ?? ''}',
note: '${e['note'] ?? ''}')).where((r) => r.key.isNotEmpty).toList();
});
} catch (_) {}
}

Future<void> _saveHist() async {
try {
await _histFile.writeAsString(jsonEncode(_rows
.map((r) => {'key': r.key, 'tier': r.tier, 'note': r.note})
.toList()));
} catch (_) {}
}

Future<Map<String, dynamic>> _call(String path,
[Map<String, dynamic> extra = const {}]) async {
final base = _server.text.trim().replaceAll(RegExp(r'/+$'), '');
try {
final resp = await http
.post(Uri.parse('$base$path'),
headers: {
'Content-Type': 'application/json',
'Accept': 'application/json',
'X-Admin-Password': _password.text,
},
body: jsonEncode(
{'admin_password': _password.text,...extra}))
.timeout(const Duration(seconds: 15));
final out = jsonDecode(resp.body);
if (out is Map<String, dynamic>) return out;
return {'ok': false, 'error': '服务器返回异常'};
} on TimeoutException {
return {'ok': false, 'error': '连接超时，请检查网络'};
} catch (_) {
return {'ok': false, 'error': '连接不上服务器，请检查网络'};
}
}

String _hint(Map<String, dynamic> out) =>
(out['error']?? '操作失败').toString();

void _say(String s) => setState(() => _msg = s);


// ---------- 软件内更新：查 /app-version，下载 APK 拉起系统安装器覆盖安装 ----------
int _verCmp(String a, String b) {
final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
for (var i = 0; i < 3; i++) {
final x = i < pa.length ? pa[i] : 0;
final y = i < pb.length ? pb[i] : 0;
if (x != y) return x.compareTo(y);
}
return 0;
}

Future<void> _checkUpdate(bool manual) async {
try {
final base = _server.text.trim().replaceAll(RegExp(r'/+$'), '');
final resp = await http.get(Uri.parse('$base/app-version'))
.timeout(const Duration(seconds: 10));
final out = jsonDecode(resp.body);
if (out is! Map || out['ok'] != true) throw Exception('bad');
final latest = '${out['version'] ?? ''}';
final url = '${out['download_url'] ?? ''}';
final notes = (out['changelog'] is List)
? (out['changelog'] as List).map((e) => '· $e').join('\n') : '';
if (!mounted) return;
if (latest.isEmpty || url.isEmpty || _verCmp(latest, _appVersion) <= 0) {
if (manual) _say('已是最新版 v$_appVersion');
return;
}
final go = await showDialog<bool>(
context: context,
builder: (ctx) => AlertDialog(
backgroundColor: _midBlue,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_cardRadius)),
title: Text('发现新版 v$latest',
style: const TextStyle(color: _ice)),
content: Text('当前 v$_appVersion\n$notes',
style: const TextStyle(color: _ice)),
actions: [
TextButton(onPressed: () => Navigator.pop(ctx, false),
child: const Text('稍后', style: TextStyle(color: _ice))),
FilledButton(onPressed: () => Navigator.pop(ctx, true),
child: const Text('立即更新')),
],
),
);
if (go == true && mounted) await _downloadAndInstall(url, latest);
} catch (_) {
if (manual && mounted) _say('检查更新失败，请检查网络');
}
}

Future<void> _downloadAndInstall(String url, String version) async {
var progress = 0.0;
var status = '正在下载新版 v$version…';
void Function(void Function())? setDlg;
showDialog(
context: context,
barrierDismissible: false,
builder: (ctx) => StatefulBuilder(builder: (ctx, setState) {
setDlg = setState;
return AlertDialog(
backgroundColor: _midBlue,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_cardRadius)),
title: const Text('软件更新', style: TextStyle(color: _ice)),
content: Column(mainAxisSize: MainAxisSize.min, children: [
LinearProgressIndicator(
value: progress > 0 ? progress : null,
color: _cyan, backgroundColor: _cardBg),
const SizedBox(height: _gap),
Text(status, style: const TextStyle(color: _ice)),
]),
);
}),
);
try {
final req = http.Request('GET', Uri.parse(url));
final resp = await http.Client().send(req)
.timeout(const Duration(seconds: 30));
if (resp.statusCode != 200) throw Exception('HTTP ${resp.statusCode}');
final total = resp.contentLength ?? 0;
final file = File('${Directory.systemTemp.path}/kami-admin-$version.apk');
final sink = file.openWrite();
var got = 0;
await for (final chunk in resp.stream) {
sink.add(chunk);
got += chunk.length;
if (total > 0) {
progress = got / total;
status = '正在下载 ${(got / 1048576).toStringAsFixed(1)} / '
'${(total / 1048576).toStringAsFixed(1)} MB';
setDlg?.call(() {});
}
}
await sink.close();
status = '下载完成，正在打开安装器…';
setDlg?.call(() {});
final r = await OpenFilex.open(file.path,
type: 'application/vnd.android.package-archive');
if (mounted) Navigator.of(context, rootNavigator: true).pop();
if (r.type != ResultType.done && mounted) {
_say('安装器打开失败：${r.message}，请到文件管理打开 ${file.path}');
}
} catch (e) {
if (mounted) Navigator.of(context, rootNavigator: true).pop();
if (mounted) _say('更新下载失败，请检查网络后重试');
}
}

Future<void> _refresh() async {
if (_password.text.isEmpty) {
_say('先填后台密码。');
return;
}
setState(() => _busy = true);
final out = await _call('/admin/list');
setState(() => _busy = false);
if (out['ok']!= true) {
_say(_hint(out));
return;
}
final serverRows = <Map<String, dynamic>>[];
final rawRows = out['rows'];
for (final row in (rawRows is List ? rawRows : const [])) {
if (row is Map) serverRows.add(Map<String, dynamic>.from(row));
}
final localByHint = {for (final r in _rows) r.hint: r};
final selectedIds = _rows.where((r) => r.selected).map((r) => r.id.isNotEmpty ? r.id : r.hint).toSet();
setState(() {
_rows = serverRows.map((r) {
final hint = '${r['key_hint'] ?? ''}';
final full = '${r['key'] ?? ''}';
final local = localByHint[hint];
final row = CardRow(
key: full.isNotEmpty ? full : (local != null && !local.key.startsWith('****') ? local.key : '****$hint'),
id: '${r['id'] ?? ''}',
tier: '${r['tier'] ?? ''}',
note: '${r['note'] ?? ''}')
..st = r;
row.selected = selectedIds.contains(row.id.isNotEmpty ? row.id : row.hint);
return row;
}).toList();
_msg = '状态已刷新 ${DateTime.now().toString().substring(11, 19)}，共 ${_rows.length} 张';
});
}

Future<bool> _gen() async {
if (_password.text.isEmpty) {
_say('先填后台密码。');
return false;
}
final count = int.tryParse(_count.text.trim())?? 0;
if (count < 1 || count > 1000) {
_say('生成数量须为 1–1000 的整数');
return false;
}
setState(() => _busy = true);
final out = await _call(
'/admin/create', {'tier': _tier, 'count': count, 'note': _note.text});
setState(() => _busy = false);
if (out['ok']!= true) {
_say(_hint(out));
_warn('生成失败', _hint(out));
return false;
}
final rawKeys = out['keys'];
final keys = rawKeys is List ? rawKeys.map((e) => '$e').toList() : <String>[];
setState(() {
_lastKeys = keys;
_rows = [
...keys.map((k) => CardRow(key: k, tier: _tier, note: _note.text)),
..._rows.where((r) =>!keys.contains(r.key)),
];
_msg = '已生成 ${keys.length} 张卡，点「复制全部新卡」发给买家。';
});
await _saveHist();
_refresh();
return true;
}

List<CardRow> get _selected => _rows.where((r) => r.selected).toList();

Future<void> _actMany(String path, Map<String, dynamic> extra, String verb,
{bool confirm = false}) async {
final sel = _selected;
if (sel.isEmpty) {
_say('先勾选卡密');
return;
}
if (confirm) {
final ok = await showDialog<bool>(
context: context,
builder: (_) => AlertDialog(
backgroundColor: _midBlue,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_cardRadius)),
title: Text('$verb卡密', style: const TextStyle(color: _ice)),
content: Text(
'确定$verb选中的 ${sel.length} 张卡？${verb == '删除'? '\n删除后立即失效且不可恢复。': ''}',
style: const TextStyle(color: _ice)),
actions: [
TextButton(
onPressed: () => Navigator.pop(context, false),
child: const Text('取消')),
TextButton(
onPressed: () => Navigator.pop(context, true),
child: const Text('确定')),
],
),
);
if (ok!= true) return;
}
setState(() => _busy = true);
var okN = 0, fail = 0;
var lastErr = '';
for (var i = 0; i < sel.length; i++) {
_say('$verb中… ${i + 1}/${sel.length}');
final out = await _call(path, {'id': sel[i].id, if (!sel[i].key.startsWith('****')) 'key': sel[i].key,...extra});
if (out['ok'] == true) {
okN++;
if (path == '/admin/delete') _rows.remove(sel[i]);
} else {
fail++;
lastErr = _hint(out);
}
}
setState(() => _busy = false);
_say(fail == 0
? '$verb完成：共 $okN 张'
: '$verb完成：成功 $okN 张，失败 $fail 张（$lastErr）');
await _saveHist();
_refresh();
}

Future<void> _extend() async {
if (_selected.isEmpty) {
_say('先勾选卡密');
return;
}
var tier = 'month';
final ok = await showDialog<bool>(
context: context,
builder: (_) => StatefulBuilder(
builder: (ctx, setDlg) => AlertDialog(
backgroundColor: _midBlue,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_cardRadius)),
title: const Text('续期', style: TextStyle(color: _ice)),
content: DropdownButton<String>(
value: tier,
isExpanded: true,
dropdownColor: _midBlue,
style: const TextStyle(color: _ice),
items: tiers.entries
.map((e) =>
DropdownMenuItem(value: e.key, child: Text(e.value)))
.toList(),
onChanged: (v) => setDlg(() => tier = v?? tier),
),
actions: [
TextButton(
onPressed: () => Navigator.pop(ctx, false),
child: const Text('取消')),
TextButton(
onPressed: () => Navigator.pop(ctx, true),
child: const Text('确定续期')),
],
),
),
);
if (ok == true) {
_actMany('/admin/extend', {'tier': tier}, '续期');
}
}

Future<void> _reduce() async {
if (_selected.isEmpty) { _say('先勾选卡密'); return; }
var tier = 'month';
final hasPerm = _selected.any((r) => r.st['permanent'] == true);
final ok = await showDialog<bool>(
context: context,
builder: (_) => StatefulBuilder(
builder: (ctx, setDlg) => AlertDialog(
backgroundColor: _midBlue,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_cardRadius)),
title: const Text('减时间（选段位）', style: TextStyle(color: _ice)),
content: Column(mainAxisSize: MainAxisSize.min, children: [
DropdownButton<String>(
value: tier, isExpanded: true, dropdownColor: _midBlue,
style: const TextStyle(color: _ice),
items: tiers.entries.map((e) => DropdownMenuItem(value: e.key,
child: Text(e.key == 'forever' ? '王者·永久（扣光·立即到期）' : e.value))).toList(),
onChanged: (v) => setDlg(() => tier = v ?? tier),
),
if (hasPerm) const Text('含永久卡：确认后按星耀·1年折算剩余再扣，转为有限卡。',
style: TextStyle(color: _cyan)),
]),
actions: [
TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('确定减时间')),
],
),
),
);
if (ok == true) {
_actMany('/admin/reduce', {'tier': tier, if (hasPerm) 'confirm_permanent': true}, '减时间');
}
}

void _warn(String title, String body) {
showDialog(
context: context,
builder: (_) => AlertDialog(
backgroundColor: _midBlue,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_cardRadius)),
title: Text(title, style: const TextStyle(color: _ice)),
content: Text(body, style: const TextStyle(color: _ice)),
actions: [
TextButton(
onPressed: () => Navigator.pop(context),
child: const Text('知道了')),
],
),
);
}

Future<void> _copy(List<String> keys, String what) async {
if (keys.isEmpty) {
_say('还没有可复制的卡密，先生成或勾选。');
return;
}
await Clipboard.setData(ClipboardData(text: keys.join('\n')));
_say('已复制${what} ${keys.length} 张卡密，可以直接粘贴发送。');
}

num? _num(dynamic v) => v is num ? v : num.tryParse('${v ?? ''}');
String _remaining(CardRow r) {
final st = r.st;
if (st.isEmpty) return '-';
if (st['permanent'] == true) return '永久';
final sec = _num(st['remaining_seconds'])?.toInt();
if (sec == null) return '-';
if (sec <= 0) return '已到期';
if (sec < 3600) return '剩${(sec / 60).ceil()}分钟';
if (sec < 86400) return '剩${(sec / 3600).toStringAsFixed(1)}小时';
return '剩${(sec / 86400).ceil()}天';
}

String _status(CardRow r) {
final st = r.st;
if (st.isEmpty) return '未刷新';
if (st['banned'] == 1 || st['banned'] == true) return '已封禁';
if (st['disabled'] == 1 || st['disabled'] == true) return '已禁用';
final sec = _num(st['remaining_seconds'])?.toInt();
if (st['permanent']!= true && sec!= null && sec <= 0) return '已到期';
if ((_num(st['activated']) ?? 0) == 0) return '未激活';
return (st['machine']?? '').toString().isNotEmpty? '已绑定': '已激活';
}

String _expires(CardRow r) {
final st = r.st;
if (st['permanent'] == true) return '永久';
final exp = _num(st['expires'])?.toInt();
if (exp == null || exp == 0) return '-';
final d = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

@override
Widget build(BuildContext context) {
final selCount = _rows.where((r) => r.selected).length;
return Scaffold(
body: Stack(children: [
const Positioned.fill(child: TechBg()),
SafeArea(
child: Column(children: [
// 标题栏：高64（xl档），深红渐变+金线，图标按钮 md40 圆玻璃、间距8
Container(
height: GlassSize.xl.height,
padding: const EdgeInsets.symmetric(horizontal: 16),
decoration: BoxDecoration(
gradient: const LinearGradient(
colors: [_deepBlue, Color(0xFF701423), _deepBlue]),
border: Border(
bottom: BorderSide(color: _cyan.withValues(alpha: 0.85))),
),
child: Row(children: [
ClipRRect(
borderRadius: BorderRadius.circular(8),
child: Image.asset('assets/app_icon.png',
width: 32, height: 32,
errorBuilder: (_, __, ___) =>
const Icon(Icons.key, color: _goldBright, size: 32)),
),
const SizedBox(width: _gap),
const Text('卡密后台 v$_appVersion',
style: TextStyle(
color: _creamOnRed,
fontSize: 18,
fontWeight: FontWeight.bold)),
const Spacer(),
GlassIconButton(
icon: Icons.system_update,
tooltip: '检查更新',
onPressed: _busy ? null : () => _checkUpdate(true),
),
const SizedBox(width: _gap),
GlassIconButton(
icon: Icons.refresh,
tooltip: '刷新',
onPressed: _busy ? null : _refresh,
),
]),
),
Expanded(
child: ListView(
padding: const EdgeInsets.all(16),
children: [
_glassInput(TextField(
controller: _server,
style: const TextStyle(color: _ice, fontSize: 15),
cursorColor: _cyan,
decoration: _inputDec('云验证服务器地址'),
)),
const SizedBox(height: _gap),
_glassInput(TextField(
controller: _password,
obscureText: !_showPw,
style: const TextStyle(color: _ice, fontSize: 15),
cursorColor: _cyan,
decoration: _inputDec('后台密码（只存内存，不落盘）').copyWith(
suffixIcon: IconButton(
icon: Icon(
_showPw ? Icons.visibility_off : Icons.visibility,
color: _lightCyan),
onPressed: () => setState(() => _showPw = !_showPw),
),
),
)),
const SizedBox(height: _gap),
_glassInput(DropdownButtonFormField<String>(
value: _tier,
isExpanded: true,
dropdownColor: _midBlue,
iconEnabledColor: _cyan,
style: const TextStyle(color: _ice, fontSize: 15),
decoration: _inputDec('选择时长档位'),
items: tiers.entries
.map((e) =>
DropdownMenuItem(value: e.key, child: Text(e.value)))
.toList(),
onChanged: (v) => setState(() => _tier = v ?? _tier),
)),
const SizedBox(height: _gap),
Row(children: [
Expanded(
flex: 1,
child: _glassInput(TextField(
controller: _count,
keyboardType: TextInputType.number,
style: const TextStyle(color: _ice, fontSize: 15),
cursorColor: _cyan,
decoration: _inputDec('生成数量'),
)),
),
const SizedBox(width: _gap),
Expanded(
flex: 2,
child: _glassInput(TextField(
controller: _note,
style: const TextStyle(color: _ice, fontSize: 15),
cursorColor: _cyan,
decoration: _inputDec('备注（可选）'),
)),
),
]),
const SizedBox(height: 16),
// 主动作：一屏一个 ActionButton 水滴，tinted tint0.6、胶囊高48；
// 成功停留2秒后水滴重新分离，可连续生成下一批
GlassActionButton(
label: '生成卡密',
pendingLabel: '生成中…',
successLabel: '已生成',
errorLabel: '生成失败·点重试',
material: GlassMaterial.tinted,
size: GlassSize.lg,
enabled: !_busy,
resetAfter: const Duration(seconds: 2),
onAction: () async {
if (!await _gen()) throw StateError('gen failed');
},
),
const SizedBox(height: _gap),
GlassButton(
label: '一键复制全部新卡',
icon: Icons.content_copy,
material: GlassMaterial.clear,
size: GlassSize.lg,
expand: true,
onPressed: () => _copy(_lastKeys, '全部新卡'),
),
if (_msg.isNotEmpty)
Padding(
padding: const EdgeInsets.only(top: _gap),
child: Text(_msg,
style: const TextStyle(color: _goldBright, fontSize: 14)),
),
const SizedBox(height: 16),
// 批量操作栏：全选行高40
SizedBox(
height: GlassSize.md.height,
child: Row(children: [
Checkbox(
value: _rows.isNotEmpty && _rows.every((r) => r.selected),
onChanged: (v) => setState(() {
for (final r in _rows) {
r.selected = v ?? false;
}
}),
),
Text('全选 已选 $selCount 张 / 共 ${_rows.length} 张',
style: const TextStyle(color: _creamOnRed, fontSize: 15)),
]),
),
const SizedBox(height: _gap),
// 批量按钮：一行统一 md40 胶囊、等宽、间距8（4+3，末格留空保等宽）
Row(children: [
_opBtn('复制选中',
() => _copy(_selected.where((r) => !r.key.startsWith('****')).map((r) => r.key).toList(), '选中')),
const SizedBox(width: _gap),
_opBtn('禁用/启用',
() => _actMany('/admin/disable', {}, '禁用/启用')),
const SizedBox(width: _gap),
_opBtn('续期', _extend),
const SizedBox(width: _gap),
_opBtn('减时间', _reduce),
]),
const SizedBox(height: _gap),
Row(children: [
_opBtn('封卡密/解封',
() => _actMany('/admin/ban', {}, '封卡密/解封', confirm: true)),
const SizedBox(width: _gap),
_opBtn('强制解绑',
() => _actMany('/admin/reset_machine', {}, '强制解绑', confirm: true)),
const SizedBox(width: _gap),
_opBtn('删除',
() => _actMany('/admin/delete', {}, '删除', confirm: true)),
const SizedBox(width: _gap),
const Expanded(child: SizedBox()),
]),
if (_busy)
const Padding(
padding: EdgeInsets.only(top: _gap),
child: LinearProgressIndicator(color: _cyan, minHeight: 4),
),
const SizedBox(height: 16),
// 卡片列表：圆角24、间距8
..._rows.map((r) => Padding(
padding: const EdgeInsets.only(bottom: _gap),
child: LiquidGlass(
radius: _cardRadius,
child: ListTile(
contentPadding:
const EdgeInsets.symmetric(horizontal: _gap, vertical: 4),
leading: Checkbox(
value: r.selected,
onChanged: (v) =>
setState(() => r.selected = v ?? false),
),
title: Text(r.key,
style: const TextStyle(
color: _ice,
fontSize: 15,
fontWeight: FontWeight.bold)),
subtitle: Text(
'${tierShort[r.tier] ?? r.tier} · ${_remaining(r)} · ${_status(r)} · 到期 ${_expires(r)}'
'${r.note.isNotEmpty ? ' · ${r.note}' : ''}',
style: const TextStyle(color: _lightCyan, fontSize: 13),
),
trailing: r.key.startsWith('****')
? null
: IconButton(
icon: const Icon(Icons.copy, color: _ice),
onPressed: () => _copy([r.key], ''),
),
onTap: () => setState(() => r.selected = !r.selected),
),
),
)),
if (_rows.isEmpty)
const Padding(
padding: EdgeInsets.all(24),
child: Text('还没有卡密，填密码后点「生成卡密」或右上刷新。',
textAlign: TextAlign.center,
style: TextStyle(color: _creamOnRed)),
),
],
),
),
]),
),
]),
);
}

/// 批量操作按钮：一行统一，等宽 md40 胶囊 clear
Widget _opBtn(String label, VoidCallback fn) {
return Expanded(
child: GlassButton(
label: label,
material: GlassMaterial.clear,
size: GlassSize.md,
expand: true,
fontSize: 13,
onPressed: _busy ? null : fn,
),
);
}
}


// ---------- 兜底简单界面（主界面异常时保证能用） ----------
class SimpleFallback extends StatefulWidget {
  const SimpleFallback({super.key, this.error = ''});
  final String error;
  @override
  State<SimpleFallback> createState() => _SimpleFallbackState();
}

class _SimpleFallbackState extends State<SimpleFallback> {
  final _server = TextEditingController(text: 'https://license.chengshuting.eu.cc');
  final _password = TextEditingController();
  String _msg = '';
  bool _busy = false;
  Future<void> _gen() async {
    setState(() { _busy = true; _msg = '生成中…'; });
    try {
      final base = _server.text.trim().replaceAll(RegExp(r'/+$'), '');
      final resp = await http.post(Uri.parse('$base/admin/create'),
        headers: {'Content-Type': 'application/json', 'X-Admin-Password': _password.text},
        body: jsonEncode({'admin_password': _password.text, 'tier': 'month', 'count': 1, 'note': ''}))
        .timeout(const Duration(seconds: 15));
      final out = jsonDecode(resp.body);
      if (out is Map && out['ok'] == true && out['keys'] is List) {
        final keys = (out['keys'] as List).map((e) => '$e').join('\n');
        await Clipboard.setData(ClipboardData(text: keys));
        setState(() => _msg = '已生成并复制：$keys');
      } else {
        setState(() => _msg = '失败：${out is Map ? out['error'] : resp.body}');
      }
    } catch (e) {
      setState(() => _msg = '连接失败：$e');
    }
    if (mounted) setState(() => _busy = false);
  }
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _appTheme(),
      home: Scaffold(
        backgroundColor: _deepBlue,
        body: SafeArea(child: Padding(padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('卡密后台（简单版）', style: TextStyle(color: _creamOnRed, fontSize: 22, fontWeight: FontWeight.bold)),
            if (widget.error.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: _gap),
              child: Text('主界面异常，已切换简单版：${widget.error}', style: const TextStyle(color: _goldBright, fontSize: 12))),
            _glassInput(TextField(controller: _server, style: const TextStyle(color: _ice, fontSize: 15),
              cursorColor: _cyan, decoration: _inputDec('服务器地址'))),
            const SizedBox(height: _gap),
            _glassInput(TextField(controller: _password, obscureText: true, style: const TextStyle(color: _ice, fontSize: 15),
              cursorColor: _cyan, decoration: _inputDec('后台密码'))),
            const SizedBox(height: 16),
            GlassButton(label: '生成 1 张月卡并复制', material: GlassMaterial.tinted,
              size: GlassSize.lg, expand: true, onPressed: _busy ? null : _gen),
            const SizedBox(height: _gap),
            SelectableText(_msg, style: const TextStyle(color: _creamOnRed)),
          ]))),
      ),
    );
  }
}
