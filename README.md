# MustDo

强迫症防漏打卡：玄关挂牌 + 朱红落章，点一下 / 右滑确认，精确到秒的时间戳「已确认 HH:MM:SS · 无需再回去看」。零后端、零账号、零追踪的 iOS 17+ SwiftUI 工具。

| | |
|---|---|
| Bundle ID | `com.qgg.mustdo` |
| 显示名称 | MustDo（ASC 记录名 `MustDo - 强迫症防漏打卡`） |
| 最低系统 | iOS 17.0 |
| Swift | 6.0（Xcode 26 / macos-15 runner） |
| 工程生成 | XcodeGen（`project.yml`） |
| 内购 | `com.qgg.mustdo.pro.lifetime` · ¥8.00 / $0.99 一次买断（NonConsumable，家人共享） |
| ASC App ID | `6848162808`（内购 ID `6848162815`） |
| 免费额度 | 基础清单 + 单次提醒 + 最多 2 项自定义 + 1 个周期闹钟 |
| 支持邮箱 | gegesuiyuan@gmail.com |
| 常驻入口 | `https://x.com/Qgg1688` |

## 构建状态

- 工程按 `ios-apps/BillPulse/` 同一套约定生成：`project.yml` + `GENERATE_INFOPLIST_FILE: NO` + `INFOPLIST_FILE: Resources/Info.plist`。
- `.github/workflows/build.yml` 只在本地保留（GitHub App 无 `workflows` 权限，未随库推送）；统一出包走 `ValuesCalc` 的 `release_all.sh` 云端编译链路。
- 交付前用 tree-sitter Swift 解析器做了全量语法检查（24 个 `.swift` 文件 0 错误），并逐项核对了 `Info.plist`、`project.yml`、`.storekit`、`PrivacyInfo.xcprivacy`、素材目录、图标通道与音频资源。
- GitHub Pages 已上线（`gh-pages` 分支根目录放 `docs/` 三页 + `.nojekyll`）：<https://qinjiasu.github.io/MustDo/>、[隐私政策](https://qinjiasu.github.io/MustDo/privacy-policy.html)、[技术支持](https://qinjiasu.github.io/MustDo/support.html)，三页实测 `HTTP 200`。

## 快速开始

```bash
brew install xcodegen
cd MustDo
xcodegen generate
open MustDo.xcodeproj
```

在 **Signing & Capabilities** 里选 Team，插上 iPhone 就能跑。模拟器里用本地 `MustDo.storekit` 走通买断流程；相机请用真机测试。

## 功能

- **玄关挂牌**：日期 + 连续天数 + 环形进度 + 实时时钟（每秒走）+ 近 14 天盖章条，一屏看完。
- **点 / 右滑落章**：点左侧空章或名称（右滑整行）盖章，朱红印章带旋入动画与「咚」的提示音；时间精确到秒。点已盖的章（或左滑）先询问再撤销。
- **四组清单**：出门检查 / 居家安全 / 每日必做 / 自定义；10 条预置核对项与 Mini-App 完全一致（反锁门、关燃气、拔插头 · 关电器、钥匙 · 钱包 · 手机、关水龙头、关窗 · 关灯、吃药、手机充电 · 定闹钟、抢单前核对、会议前准备）。
- **连环高密度本地通知（Pro）**：`UNUserNotificationCenter` 本地通知，每项按配置的间隔 1 / 3 / 5 / 10 分钟与次数 3 / 5 / 10 次（或「一直响」用重复触发）连环提醒；按时间先后最多排 60 条（iOS 上限 64）。勾选某项立刻撤销该项待发通知；全部确认或点「停止」则全部撤销。免费版每项只排 1 次。
- **拍照 / 时间水印留证（Pro）**：相机或相册选图（`UIImagePickerController` / `PhotosPicker`），压缩到长边 1000、JPEG 0.72 存沙盒；「生成时间水印凭证」用 `UIGraphicsImageRenderer` 画 760×560 的米纸凭证（双线朱框、精确到秒的时间与朱红圆章）。全部只存本机。
- **项级设置**：每项可单独设置提醒间隔、连环次数、是否参与连环提醒；基础项可隐藏、自定义项可删除，均可在设置里恢复隐藏项。
- **周期闹钟（21 天循环）**：固定间隔按日期循环的闹钟——换滤芯、浇花、对账、体检这类「每 21 天一次」的事。名称 + 起始日期 + 时分 + 间隔天数（默认 21，快捷 7 / 14 / 30 天，也可自填 1–365）；每一期用 `Calendar.date(byAdding: .day, value: k * intervalDays)` 算，不用秒数乘法，大小月、闰年、夏令时都不会错位。首页顶栏「今日打卡 / 周期闹钟」两档切换；卡片显示倒计时、下次响铃、可展开未来 5 期，支持「本期已确认」「撤销最近一期」「试听」「暂停开关」。通知用 `UNCalendarNotificationTrigger`，最多预排 24 条（iOS 每 App 64 条上限，其余额度留给打卡连环提醒），每个闹钟至少保住下一期；回到前台、新增 / 编辑 / 开关 / 确认后自动重排。免费版 1 个，Pro 不限个数。
- **白天 / 晚上**：顶栏右上角太阳 / 月亮一键切换，设置里可明确选「跟随系统 / 白天 / 晚上」；选择存 `UserDefaults`（`mustdo.appearance.v1`），整 App 通过 `preferredColorScheme` 生效，深浅两套米纸配色都已适配。
- **设置**：提示音 / 触感开关、外观（跟随系统 / 白天 / 晚上）、强提醒预览（全屏闪光 + 声音 + 触感）、系统通知状态与已排定条数、导出今日打卡记录（`ShareLink`）、重置今日、隐私政策 / 技术支持链接、常驻 `@Qgg1688`。
- **内购**：StoreKit 2，`Transaction.updates` 监听、恢复购买、本地 `MustDo.storekit` 配置；付费墙文案固定 `¥8.00 / $0.99 终身版 · 一次买断`。
- **隐私**：没有网络请求、没有分析 SDK、没有账号；状态写入 `UserDefaults`，凭证图片写入 `Application Support/MustDoProofs`。

## 工程结构

```
MustDo/
├─ project.yml                      # XcodeGen 工程定义
├─ Resources/
│  ├─ Info.plist                    # 相机 / 相册权限说明
│  ├─ MustDo.storekit               # 本地内购配置（$0.99 终身，无订阅组）
│  ├─ AppIcon-1024.png              # 1024×1024 RGB，无 alpha
│  ├─ PrivacyInfo.xcprivacy         # 隐私清单（UserDefaults 理由 CA92.1，不收集数据）
│  ├─ Assets.xcassets/              # AppIcon + AccentColor（朱红）
│  ├─ stamp.wav / alert.wav         # Mini-App 合成公式生成的提示音
│  ├─ zh-Hans.lproj/InfoPlist.strings
│  └─ en.lproj/InfoPlist.strings
├─ Sources/
│  ├─ MustDoApp.swift
│  ├─ Models/                       # CheckItem（分组 / 10 条预置项 / 提醒配置）/ DayStamp（汇总 / 凭证 / 设置）
│  ├─ Services/                     # MustDoStore / ReminderScheduler / StoreManager / ProofStore / SoundPlayer
│  ├─ Support/                      # Theme / ColorHex / DateText
│  └─ Views/                        # ContentView / Home / Item / Proof / Settings / Pro / Common
├─ docs/                            # GitHub Pages 源文件（已同步到 gh-pages 分支根目录）
├─ .github/workflows/build.yml      # 本地留存，未推送（缺 workflows 权限）
└─ APP_STORE_GUIDE.md
```

## 免费版与 Pro

| | 免费版 | Pro（`com.qgg.mustdo.pro.lifetime`，¥8.00 / $0.99 终身买断） |
|---|---|---|
| 基础清单（10 条）与盖章 | ✅ | ✅ |
| 自定义核对项 | 最多 2 项 | 无限 |
| 提醒 | 每项响 1 次（间隔 1 / 3 / 5 / 10 分钟可选） | 连环 3 / 5 / 10 次或一直响 |
| 拍照 / 时间水印留证 | — | ✅ |
| 家人共享 | — | ✅（开启） |

## 图标与提示音

- AppIcon：米色账本纸底纹 + 挂牌（黄铜气眼、衬线 `MD`、三行核对条）+ 右下角朱红圆章对勾；1024×1024、RGB、无 alpha、无圆角。两份副本内容一致。
- `stamp.wav`（落章「咚」）与 `alert.wav`（连环提醒「叮叮叮」）按 Mini-App 的合成参数用 Python 生成，22050Hz 单声道 16-bit PCM；通知声音使用 `alert.wav`。

## 上架前要做的三件事

1. App Store Connect 建 App（Bundle ID `com.qgg.mustdo`）、非消耗型内购 `com.qgg.mustdo.pro.lifetime`（$0.99，家人共享）——已在 2026-12-16 建好，App ID `6848162808`、内购 ID `6848162815`。
2. 把 `https://qinjiasu.github.io/MustDo/privacy-policy.html` 与 `https://qinjiasu.github.io/MustDo/support.html` 填进隐私政策网址与技术支持网址（GitHub Pages 已由 `gh-pages` 分支自动开启，三页 HTTP 200）。
3. 用开发者账号签名后 Archive 上传，先走 TestFlight 自查，再提交审核（审核备注见 `APP_STORE_GUIDE.md`）。描述文件：`downloads/profiles/mustdo.mobileprovision`（UUID `4af4b84d-3392-40c8-909f-e2cca7961bc4`）。

## 本地化

中文优先（`CFBundleDevelopmentRegion = zh_CN`，开发语言 `zh-Hans`），英文环境回落到中文文案；`zh-Hans.lproj` 与 `en.lproj` 各放一份 `InfoPlist.strings`，本地化显示名称、版权与相机 / 相册权限说明。
