# 小短链 (My Tiny URL 复刻版 · 第一版)

仿照 `My Tiny URL 2.0.20` 的结构写的一个 Flutter 短链工具，第一版只做三块：
**短链生成 / 历史记录 / 二维码**。短链服务只用 v.gd（is.gd 因 Cloudflare 人机验证拦截已移除）。

API 完全按 v.gd 官方文档（is.gd 的 API 与之一致）：
- `GET https://v.gd/create.php?format=json&url=...&shorturl=...&logstats=1`
- `GET https://v.gd/forward.php?format=json&shorturl=...`
- 错误码 1=链接问题 2=短链/后缀问题 3=频率限制 4=其他

## 功能

- **短链页**
  - 固定使用 v.gd
  - 长链接输入、剪贴板粘贴
  - 可选自定义后缀（5-30 位字母数字下划线，调用前本地校验）
  - 可选 `logstats=1`（提示会消耗双倍频率额度）
  - 结果卡片：复制短链、系统分享、浏览器打开、生成二维码
  - 同一长链已存在历史记录时直接复用（官方建议：缓存结果避免重复提交）
  - 遇到 errorcode 3 进入 60 秒冷却倒计时，按钮禁用，避免继续撞限流
- **历史页**
  - SharedPreferences 持久化，最新在前
  - 点击复制；菜单里可复制 / 分享短链 / 生成二维码 / 删除；右上角清空（带确认）
- **二维码页**
  - 任意文本/链接生成二维码（qr_flutter）
  - 一键粘贴剪贴板、复制文本、打开链接、系统分享
  - 历史记录里的「生成二维码」会带着短链跳到这里

## 目录

```
lib/
  main.dart                      入口，Material 3 明暗主题 + Provider
  models/shortener_service.dart  服务定义（仅 v.gd，域名、后缀规则）
  models/short_link.dart         短链数据模型 + JSON
  services/shortener_api.dart    HTTP 调用、URL 编码、错误码映射、校验
  data/history_repository.dart   SharedPreferences 存取历史
  state/app_state.dart           应用状态：缩短/展开/删除/清空/冷却
  screens/root_shell.dart        底部三 Tab
  screens/home_screen.dart       短链页
  screens/history_screen.dart    历史页
  screens/qr_screen.dart         二维码页
  widgets/short_link_card.dart   结果卡片
test/shortener_api_test.dart     接口单测（MockClient，不联网）
```

## 构建

```bash
# 需要 Flutter SDK (Dart ≥ 3.4) 和 Android SDK
flutter pub get
flutter test
flutter build apk --release          # 产出 build/app/outputs/flutter-apk/app-release.apk
# 或发布版
flutter build appbundle --release
```

Android 配置里 `minSdk` 设 24，targetSdk 36（与参考包一致）。

## 发布签名

GitHub Actions 在非 PR 构建时从仓库 Secrets 读取发布证书：

- `ANDROID_KEYSTORE_BASE64`：PKCS12 证书的 Base64
- `ANDROID_KEYSTORE_PASSWORD`：证书库密码
- `ANDROID_KEY_PASSWORD`：私钥密码
- `ANDROID_KEY_ALIAS`：私钥别名

工作流会在构建前生成临时的 `android/key.properties`，构建后用 `apksigner` 核对证书 SHA-256 指纹：
`10:9E:A2:2B:46:28:6B:A3:E7:43:9A:5D:B4:6A:E9:DA:2E:8F:09:AF:14:AA:AE:E6:B8:41:60:0E:1E:76:7C:8C`。
公开证书保存在 `android/signing-cert.pem`，密码和私钥不会进入仓库或构建产物。
本地没有配置 `android/key.properties` 时会回退到 debug 签名。

## 后续可加（参考原包，未做）

批量缩短、Google Drive 备份、UTM 生成、桌面小组件、应用锁、
TinyURL / iurl.tr 服务、链接安全检测、点击统计等。

## 本机（手机 Ubuntu proot）构建说明

本机是 aarch64，Flutter 官方 Linux SDK 和 Android build-tools 的 aapt2 都是 x86_64，
qemu-user 下 Dart VM 运行会崩，所以**没能在手机上直接打出 APK**。源码已完整，
把本目录拷到电脑（Windows/macOS/Linux 均可）后执行上面的构建命令即可。

## 在 GitHub 仓库自动构建（不用本地 Flutter）

仓库里带了一个 GitHub Actions 工作流 `.github/workflows/build-apk.yml`：
push / PR / 手动触发 / 打 `v*` tag 时，自动跑 `pub get → analyze → test → build apk --release`，
并把 `app-release.apk` 作为 artifact 上传；tag 触发时还会自动挂到 Release 上。

1. 在 GitHub 新建一个空仓库（不要勾选 README），然后：

```bash
git remote add origin https://github.com/<用户名>/<仓库名>.git
git push -u origin main
```

2. 打开仓库的 **Actions**，点「Build APK」→ **Run workflow**（push 也会自动跑）。
3. 跑完后进入该次运行，页面底部 **Artifacts → app-release-apk** 下载，解压即 `app-release.apk`。
   （artifact 下载需要登录 GitHub；公开仓库的 Release 附件不需要登录。）
4. 想要 Release 附件：

```bash
git tag v1.0.0
git push origin v1.0.0
```

构建在 GitHub 的 ubuntu-latest 上运行（x64），JDK 17 + Flutter 3.50.4 由工作流自动安装，
不需要自己的电脑装任何东西。公开仓库 Actions 免费；私有仓库每月有 2000 分钟免费额度。
