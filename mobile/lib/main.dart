import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';

// 卡密后台手机版 v1.1.0：功能对齐桌面后台 v3.2
// 2027 新年皮肤（深酒红+中国红+鎏金）+ 小肥鱼启动特效
// API 对接现有 Worker，请求格式与桌面 admin.py 一致：
// POST JSON，body 带 admin_password，请求头带 X-Admin-Password。

const _wine = Color(0xFF5C0E14); // 深酒红
const _red = Color(0xFFC81E1E); // 中国红
const _gold = Color(0xFFD4AF37); // 鎏金
const _cream = Color(0xFFFFE9C4); // 奶油金
const _cardBg = Color(0x26FFE9C4);
const _appVersion = '1.3.0'; // 本机版本，查 /app-version 比对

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
theme: ThemeData(
brightness: Brightness.dark,
scaffoldBackgroundColor: _wine,
colorScheme: const ColorScheme.dark(
primary: _gold, secondary: _red, surface: _wine),
useMaterial3: true,
),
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
const Positioned.fill(child: NewYearBg()),
AnimatedBuilder(
animation: _c,
builder: (_, __) => CustomPaint(
size: Size.infinite,
painter: FatFishPainter(_c.value),
),
),
const Align(
alignment: Alignment(0, 0.62),
child: Text('卡密后台 · 2027',
style: TextStyle(
color: _cream, fontSize: 26, fontWeight: FontWeight.bold,
letterSpacing: 4)),
),
const Align(
alignment: Alignment(0, 0.78),
child: Text('点任意处跳过',
style: TextStyle(color: Color(0x99FFE9C4), fontSize: 13)),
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
ripple.color = _gold.withValues(alpha: (1 - p) * 0.55);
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
bubble.color = _cream.withValues(alpha: (1 - p) * 0.8);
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


// ---------- 液态折射玻璃统一 v2（卡密红金款，boli 参数） ----------
// 参数：圆角24 / 折射高33.6 / 折射强67.2 / 色散 / 高光0.8 / 模糊0 /
// vibrancy1.5 / 零底色（不铺任何底色，靠背景红金渐变+图案透出来）。
// 真 fragment shader 说明：Flutter 的 FragmentProgram 只能从 asset 加载
// .frag 文件、还须在 pubspec 注册 shaders，且 backdrop 位移采样依赖
// ImageFilter.shader 的 Flutter 版本；本机无 Flutter 可编译验证，单改
// main.dart 做不了真位移。故按备选走 CustomPainter 边缘位移近似：
// 以圆角矩形 SDF 同心内缩描边模拟折射带，强度剖面用 circleMap
// profile=sqrt(1-(d/33.6)^2)（边缘最强、向内33.6px衰减到0），
// 描边颜色取红→金→奶油的背景色阶模拟被弯折的背景，红/青蓝双边错位
// 模拟色散，左上边缘镜面高光峰值0.8。vibrancy 是真做：BackdropFilter
// 套饱和度1.5色彩矩阵；模糊0=不做模糊、清透不磨砂。
const _lgRadius = 24.0;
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
  const LiquidGlass({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(_lgRadius),
      child: BackdropFilter(
        // vibrancy1.5真饱和 + 模糊0（sigma0清透不磨砂）
        filter: ui.ImageFilter.compose(
          outer: _lgSaturate,
          inner: ui.ImageFilter.blur(sigmaX: 0, sigmaY: 0),
        ),
        child: Stack(children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _LiquidGlassPainter()),
            ),
          ),
        ]),
      ),
    );
  }
}

class _LiquidGlassPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect =
        RRect.fromRectAndRadius(rect, const Radius.circular(_lgRadius));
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
          inset, Radius.circular(math.max(0.0, _lgRadius - d)));
      canvas.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = maxDepth / steps + 0.8
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _cream.withValues(alpha: peak * profile),
              _gold.withValues(alpha: peak * 0.85 * profile),
              const Color(0xFFFF5A3C).withValues(alpha: peak * 0.7 * profile),
              _red.withValues(alpha: peak * 0.55 * profile),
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
    // 色散：红边向左上错位、青蓝边向右下错位（内缩1px保证在裁剪内可见）
    final inner = RRect.fromRectAndRadius(
        rect.deflate(1.1), const Radius.circular(_lgRadius - 1.1));
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width / 2, size.height));
    canvas.drawRRect(
      inner.shift(const Offset(-1.4, -1.4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xB3FF2D3C),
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
        ..color = const Color(0x9933C8FF),
    );
    canvas.restore();
    // 边缘镜面高光：左上峰值0.8→右下衰减到近0（45°光向）
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          rect.deflate(0.7), const Radius.circular(_lgRadius - 0.7)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: _lgHighlight),
            _cream.withValues(alpha: 0.38),
            Colors.white.withValues(alpha: 0.06),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_LiquidGlassPainter old) => false;
}

// ---------- 2027 新年背景 ----------
class NewYearBg extends StatelessWidget {
const NewYearBg({super.key});
@override
Widget build(BuildContext context) {
return CustomPaint(painter: _BgPainter(), size: Size.infinite);
}
}

class _BgPainter extends CustomPainter {
@override
void paint(Canvas canvas, Size size) {
try { _paint(canvas, size); } catch (_) {
  canvas.drawRect(Offset.zero & size, Paint()..color = _wine);
}
}
void _paint(Canvas canvas, Size size) {
final rect = Offset.zero & size;
canvas.drawRect(
rect,
Paint()
..shader = const LinearGradient(
begin: Alignment.topLeft,
end: Alignment.bottomRight,
colors: [_wine, Color(0xFF8E1220), _red, Color(0xFFD9481C), _wine],
stops: [0, 0.32, 0.58, 0.82, 1],
).createShader(rect));
// 彩色光斑（给折射边缘带提供可弯折的色阶：橙/品红/金）
for (final blob in <(Offset, double, Color)>[
(Offset(size.width * 0.88, size.height * 0.14), size.width * 0.52, const Color(0xFFFF7A1A)),
(Offset(size.width * 0.06, size.height * 0.46), size.width * 0.46, const Color(0xFFD81B60)),
(Offset(size.width * 0.78, size.height * 0.78), size.width * 0.5, _gold),
(Offset(size.width * 0.18, size.height * 0.9), size.width * 0.42, const Color(0xFFFF3D2E)),
]) {
canvas.drawCircle(
blob.$1,
blob.$2,
Paint()
..shader = RadialGradient(colors: [
blob.$3.withValues(alpha: 0.34),
Colors.transparent,
]).createShader(Rect.fromCircle(center: blob.$1, radius: blob.$2)));
}
// 金色菱格纹图案（斜向双线，淡纹不抢字）
final lattice = Paint()
..color = _gold.withValues(alpha: 0.07)
..strokeWidth = 1;
for (var x = -size.height; x < size.width; x += 30) {
canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), lattice);
canvas.drawLine(Offset(x + size.height, 0), Offset(x, size.height), lattice);
}
// 暖金光晕
canvas.drawCircle(
Offset(size.width * 0.5, size.height * 0.3),
size.width * 0.55,
Paint()
..shader = RadialGradient(colors: [
_gold.withValues(alpha: 0.20),
Colors.transparent,
]).createShader(Rect.fromCircle(
center: Offset(size.width * 0.5, size.height * 0.3),
radius: size.width * 0.55)));
// 灯笼
for (var i = 0; i < 4; i++) {
_lantern(canvas, Offset(size.width * (0.14 + i * 0.24), 64), i);
}
// 烟花
_firework(canvas, Offset(size.width * 0.82, size.height * 0.22), 52);
_firework(canvas, Offset(size.width * 0.16, size.height * 0.34), 38);
_firework(canvas, Offset(size.width * 0.68, size.height * 0.52), 30);
// 梅花枝（左下+右上）
_plum(canvas, Offset(6, size.height - 30), 1);
_plum(canvas, Offset(size.width - 6, 120), -1);
// 金色火花
final rnd = math.Random(2027);
final spark = Paint()..color = _gold;
for (var i = 0; i < 90; i++) {
spark.color = _gold.withValues(alpha: 0.25 + rnd.nextDouble() * 0.6);
canvas.drawCircle(
Offset(rnd.nextDouble() * size.width,
rnd.nextDouble() * size.height),
0.8 + rnd.nextDouble() * 1.8,
spark);
}
// 底部 2027 大字
final tp = TextPainter(
text: TextSpan(
text: '2027',
style: TextStyle(
fontSize: size.width * 0.30,
fontWeight: FontWeight.w900,
color: _gold.withValues(alpha: 0.16))),
textDirection: TextDirection.ltr,
)..layout();
tp.paint(canvas,
Offset((size.width - tp.width) / 2, size.height - tp.height - 6));
}

void _lantern(Canvas canvas, Offset c, int i) {
final line = Paint()
..color = _gold
..strokeWidth = 2;
canvas.drawLine(Offset(c.dx, 0), Offset(c.dx, c.dy - 30), line);
final body = Rect.fromCenter(center: c, width: 52, height: 62);
canvas.drawOval(
body,
Paint()
..shader = const RadialGradient(colors: [
Color(0xFFFF5A3C),
_red,
Color(0xFF8E1220),
]).createShader(body));
final rib = Paint()
..style = PaintingStyle.stroke
..strokeWidth = 1.2
..color = _gold.withValues(alpha: 0.65);
for (final f in [-0.66, -0.33, 0.0, 0.33, 0.66]) {
canvas.drawOval(
Rect.fromCenter(
center: c, width: 52 * (1 - f.abs()) + 2, height: 62),
rib);
}
canvas.drawRect(
Rect.fromCenter(center: Offset(c.dx, c.dy - 33), width: 26, height: 7),
Paint()..color = _gold);
canvas.drawRect(
Rect.fromCenter(center: Offset(c.dx, c.dy + 33), width: 26, height: 7),
Paint()..color = _gold);
// 福字
final tp = TextPainter(
text: const TextSpan(
text: '福',
style: TextStyle(
fontSize: 24, fontWeight: FontWeight.bold, color: _cream)),
textDirection: TextDirection.ltr,
)..layout();
tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy - tp.height / 2));
// 流苏
for (var k = -2; k <= 2; k++) {
canvas.drawLine(Offset(c.dx + k * 4, c.dy + 37),
Offset(c.dx + k * 5, c.dy + 58), line);
}
}

void _firework(Canvas canvas, Offset c, double r) {
final p = Paint()
..strokeWidth = 2
..strokeCap = StrokeCap.round;
for (var i = 0; i < 18; i++) {
final a = i / 18 * math.pi * 2;
p.color = (i.isEven? _gold: _cream).withValues(alpha: 0.75);
canvas.drawLine(
c + Offset(math.cos(a) * r * 0.35, math.sin(a) * r * 0.35),
c + Offset(math.cos(a) * r, math.sin(a) * r),
p);
canvas.drawCircle(
c + Offset(math.cos(a) * r, math.sin(a) * r), 2.2, p);
}
}

void _plum(Canvas canvas, Offset base, int dir) {
final branch = Paint()
..color = const Color(0xFF3A1A12)
..strokeWidth = 5
..strokeCap = StrokeCap.round;
final end = base + Offset(120.0 * dir, -90);
canvas.drawLine(base, end, branch);
canvas.drawLine(base + Offset(50.0 * dir, -38),
base + Offset(96.0 * dir, -110), branch..strokeWidth = 3.5);
final rnd = math.Random(dir > 0? 7: 9);
for (var i = 0; i < 16; i++) {
final f = rnd.nextDouble();
final c = Offset.lerp(base, end, f)! +
Offset((rnd.nextDouble() - 0.5) * 44,
(rnd.nextDouble() - 0.5) * 44 - 12);
_blossom(canvas, c, 7 + rnd.nextDouble() * 6);
}
}

void _blossom(Canvas canvas, Offset c, double r) {
final petal = Paint()..color = const Color(0xFFFFB7C9);
for (var i = 0; i < 5; i++) {
final a = i / 5 * math.pi * 2 - math.pi / 2;
canvas.drawCircle(
c + Offset(math.cos(a) * r * 0.62, math.sin(a) * r * 0.62),
r * 0.58,
petal);
}
canvas.drawCircle(c, r * 0.32, Paint()..color = _gold);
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
backgroundColor: _wine,
title: Text('发现新版 v$latest',
style: const TextStyle(color: _cream)),
content: Text('当前 v$_appVersion\n$notes',
style: const TextStyle(color: _cream)),
actions: [
TextButton(onPressed: () => Navigator.pop(ctx, false),
child: const Text('稍后', style: TextStyle(color: _cream))),
ElevatedButton(onPressed: () => Navigator.pop(ctx, true),
style: ElevatedButton.styleFrom(backgroundColor: _red),
child: const Text('立即更新',
style: TextStyle(color: _cream))),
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
backgroundColor: _wine,
title: const Text('软件更新', style: TextStyle(color: _cream)),
content: Column(mainAxisSize: MainAxisSize.min, children: [
LinearProgressIndicator(
value: progress > 0 ? progress : null,
color: _gold, backgroundColor: _cardBg),
const SizedBox(height: 12),
Text(status, style: const TextStyle(color: _cream)),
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

Future<void> _gen() async {
if (_password.text.isEmpty) {
_say('先填后台密码。');
return;
}
final count = int.tryParse(_count.text.trim())?? 0;
if (count < 1 || count > 1000) {
_say('生成数量须为 1–1000 的整数');
return;
}
setState(() => _busy = true);
final out = await _call(
'/admin/create', {'tier': _tier, 'count': count, 'note': _note.text});
setState(() => _busy = false);
if (out['ok']!= true) {
_say(_hint(out));
_warn('生成失败', _hint(out));
return;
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
backgroundColor: _wine,
title: Text('$verb卡密', style: const TextStyle(color: _cream)),
content: Text(
'确定$verb选中的 ${sel.length} 张卡？${verb == '删除'? '\n删除后立即失效且不可恢复。': ''}',
style: const TextStyle(color: _cream)),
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
backgroundColor: _wine,
title: const Text('续期', style: TextStyle(color: _cream)),
content: DropdownButton<String>(
value: tier,
isExpanded: true,
dropdownColor: _wine,
style: const TextStyle(color: _cream),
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
backgroundColor: _wine,
title: const Text('减时间（选段位）', style: TextStyle(color: _cream)),
content: Column(mainAxisSize: MainAxisSize.min, children: [
DropdownButton<String>(
value: tier, isExpanded: true, dropdownColor: _wine,
style: const TextStyle(color: _cream),
items: tiers.entries.map((e) => DropdownMenuItem(value: e.key,
child: Text(e.key == 'forever' ? '王者·永久（扣光·立即到期）' : e.value))).toList(),
onChanged: (v) => setDlg(() => tier = v ?? tier),
),
if (hasPerm) const Text('含永久卡：确认后按星耀·1年折算剩余再扣，转为有限卡。',
style: TextStyle(color: _gold)),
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
backgroundColor: _wine,
title: Text(title, style: const TextStyle(color: _cream)),
content: Text(body, style: const TextStyle(color: _cream)),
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

InputDecoration _dec(String label) => InputDecoration(
labelText: label,
labelStyle: const TextStyle(color: _cream),
filled: true,
fillColor: Colors.transparent, // 零底色：玻璃下透背景
enabledBorder: OutlineInputBorder(
borderRadius: BorderRadius.circular(24),
borderSide: const BorderSide(color: _gold)),
focusedBorder: OutlineInputBorder(
borderRadius: BorderRadius.circular(24),
borderSide: const BorderSide(color: _gold, width: 2)),
);

@override
Widget build(BuildContext context) {
final selCount = _rows.where((r) => r.selected).length;
return Scaffold(
body: Stack(children: [
const Positioned.fill(child: NewYearBg()),
SafeArea(
child: Column(children: [
// 标题栏（深酒红+鎏金线，跟皮肤一体）
Container(
padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
decoration: const BoxDecoration(
gradient: LinearGradient(colors: [_wine, _red, _wine]),
border: Border(bottom: BorderSide(color: _gold)),
),
child: Row(children: [
ClipRRect(
borderRadius: BorderRadius.circular(6),
child: Image.asset('assets/app_icon.png',
width: 30, height: 30,
errorBuilder: (_, __, ___) => const Icon(Icons.key, color: _gold, size: 30)),
),
const SizedBox(width: 10),
const Text('卡密后台 v$_appVersion',
style: TextStyle(
color: _cream,
fontSize: 18,
fontWeight: FontWeight.bold)),
const Spacer(),
IconButton(
icon: const Icon(Icons.system_update, color: _cream),
tooltip: '检查更新',
onPressed: _busy? null: () => _checkUpdate(true),
),
IconButton(
icon: const Icon(Icons.refresh, color: _cream),
tooltip: '刷新',
onPressed: _busy? null: _refresh,
),
]),
),
Expanded(
child: ListView(
padding: const EdgeInsets.all(14),
children: [
LiquidGlass(child: TextField(
controller: _server,
style: const TextStyle(color: _cream),
decoration: _dec('云验证服务器地址'),
)),
const SizedBox(height: 10),
LiquidGlass(child: TextField(
controller: _password,
obscureText:!_showPw,
style: const TextStyle(color: _cream),
decoration: _dec('后台密码（只存内存，不落盘）').copyWith(
suffixIcon: IconButton(
icon: Icon(
_showPw
? Icons.visibility_off
: Icons.visibility,
color: _cream),
onPressed: () =>
setState(() => _showPw =!_showPw),
),
),
)),
const SizedBox(height: 10),
LiquidGlass(child: DropdownButtonFormField<String>(
value: _tier,
dropdownColor: _wine,
style: const TextStyle(color: _cream),
decoration: _dec('选择时长档位'),
items: tiers.entries
.map((e) => DropdownMenuItem(
value: e.key, child: Text(e.value)))
.toList(),
onChanged: (v) => setState(() => _tier = v?? _tier),
)),
const SizedBox(height: 10),
Row(children: [
Expanded(
flex: 1,
child: LiquidGlass(child: TextField(
controller: _count,
keyboardType: TextInputType.number,
style: const TextStyle(color: _cream),
decoration: _dec('生成数量'),
)),
),
const SizedBox(width: 10),
Expanded(
flex: 2,
child: LiquidGlass(child: TextField(
controller: _note,
style: const TextStyle(color: _cream),
decoration: _dec('备注（可选）'),
)),
),
]),
const SizedBox(height: 12),
SizedBox(width: double.infinity, child: LiquidGlass(child: FilledButton(
style: FilledButton.styleFrom(
backgroundColor: Colors.transparent, // 零底色
shadowColor: Colors.transparent,
elevation: 0,
foregroundColor: _cream,
padding: const EdgeInsets.symmetric(vertical: 14),
side: const BorderSide(color: _gold),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(24)),
),
onPressed: _busy? null: _gen,
child: const Text('生成卡密',
style: TextStyle(
fontSize: 17, fontWeight: FontWeight.bold)),
))),
const SizedBox(height: 8),
SizedBox(width: double.infinity, child: LiquidGlass(child: OutlinedButton(
style: OutlinedButton.styleFrom(
backgroundColor: Colors.transparent, // 零底色
foregroundColor: _cream,
side: const BorderSide(color: _gold),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(24))),
onPressed: () => _copy(_lastKeys, '全部新卡'),
child: const Text('一键复制全部新卡'),
))),
if (_msg.isNotEmpty)
Padding(
padding: const EdgeInsets.symmetric(vertical: 8),
child: Text(_msg,
style: const TextStyle(color: _gold)),
),
// 批量操作栏
Row(children: [
Checkbox(
value: _rows.isNotEmpty &&
_rows.every((r) => r.selected),
activeColor: _red,
checkColor: _cream,
side: const BorderSide(color: _gold),
onChanged: (v) => setState(() {
for (final r in _rows) {
r.selected = v?? false;
}
}),
),
Text('全选 已选 $selCount 张 / 共 ${_rows.length} 张',
style: const TextStyle(color: _cream)),
]),
Wrap(spacing: 8, runSpacing: 8, children: [
_opBtn('复制选中',
() => _copy(_selected.where((r) => !r.key.startsWith('****')).map((r) => r.key).toList(), '选中')),
_opBtn('禁用/启用',
() => _actMany('/admin/disable', {}, '禁用/启用')),
_opBtn('续期', _extend),
_opBtn('减时间', _reduce),
_opBtn('封卡密/解封', () => _actMany('/admin/ban', {}, '封卡密/解封', confirm: true)),
_opBtn(
'强制解绑',
() => _actMany('/admin/reset_machine', {}, '强制解绑',
confirm: true)),
_opBtn(
'删除',
() => _actMany('/admin/delete', {}, '删除',
confirm: true)),
]),
const SizedBox(height: 12),
if (_busy) const LinearProgressIndicator(color: _gold),
..._rows.map((r) => LiquidGlass(child: Card(
color: Colors.transparent, // 零底色
elevation: 0,
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(24),
side: const BorderSide(color: _gold),
),
child: ListTile(
leading: Checkbox(
value: r.selected,
activeColor: _red,
checkColor: _cream,
side: const BorderSide(color: _gold),
onChanged: (v) =>
setState(() => r.selected = v?? false),
),
title: Text(r.key,
style: const TextStyle(
color: _cream,
fontWeight: FontWeight.bold)),
subtitle: Text(
'${tierShort[r.tier]?? r.tier} · ${_remaining(r)} · ${_status(r)} · 到期 ${_expires(r)}'
'${r.note.isNotEmpty? ' · ${r.note}': ''}',
style: const TextStyle(color: _gold),
),
trailing: r.key.startsWith('****')
? null
: IconButton(
icon: const Icon(Icons.copy,
color: _cream),
onPressed: () => _copy([r.key], ''),
),
onTap: () =>
setState(() => r.selected =!r.selected),
),
))),
if (_rows.isEmpty)
const Padding(
padding: EdgeInsets.all(24),
child: Text('还没有卡密，填密码后点「生成卡密」或右上刷新。',
textAlign: TextAlign.center,
style: TextStyle(color: _cream)),
),
],
),
),
]),
),
]),
);
}

Widget _opBtn(String label, VoidCallback fn) {
return LiquidGlass(child: OutlinedButton(
style: OutlinedButton.styleFrom(
backgroundColor: Colors.transparent, // 零底色
foregroundColor: _cream, side: const BorderSide(color: _gold),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
onPressed: _busy? null: fn,
child: Text(label),
));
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
      home: Scaffold(
        backgroundColor: _wine,
        body: SafeArea(child: Padding(padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('卡密后台（简单版）', style: TextStyle(color: _cream, fontSize: 22, fontWeight: FontWeight.bold)),
            if (widget.error.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('主界面异常，已切换简单版：${widget.error}', style: const TextStyle(color: _gold, fontSize: 12))),
            TextField(controller: _server, style: const TextStyle(color: _cream),
              decoration: const InputDecoration(labelText: '服务器地址', labelStyle: TextStyle(color: _cream))),
            TextField(controller: _password, obscureText: true, style: const TextStyle(color: _cream),
              decoration: const InputDecoration(labelText: '后台密码', labelStyle: TextStyle(color: _cream))),
            const SizedBox(height: 16),
            FilledButton(onPressed: _busy ? null : _gen, child: const Text('生成 1 张月卡并复制')),
            const SizedBox(height: 12),
            SelectableText(_msg, style: const TextStyle(color: _cream)),
          ]))),
      ),
    );
  }
}
