# 存根 iOS 版（Cungen iOS）

原生 **SwiftUI + Metal + iOS 26 Liquid Glass** 订阅与周期账单管理应用。

## 核心功能与视觉特性

1. **概览（Overview）**
   - 随当前焦点票根品牌色丝滑切换的动态氛围渐变背景
   - 纵向半圆撕口**扇形票根轮播** + 底部**红针刻度尺滑块**（带触感反馈）
   - 撕口样式**已扣 / 待扣斜纹进度条**
   - 钱包余额卡片与扣款日期**余额不足缺口预警**
   - 右上角液态玻璃圆钮：支持**自然语言智能速记**与手动新增订阅
2. **日历（Calendar）**
   - **Metal Shader 水波日历**：水面微澜轻晃 + 触碰荡开同心水波
   - **长按约 0.2 秒拖动选日**，切换日期触发轻震反馈
   - 支持**月视图 / 年视图**切换
   - 横向撕口票根列表，点击票根可加盖/撤销复古红色**「已扣」印章**
3. **报告（Reports）**
   - 原生 Swift Charts 分类环形图、近 6 个月支出趋势柱状图、Top 5 订阅排行
   - 支持月度 / 年度口径切换
4. **钱包（Wallet）**
   - 多币种银行卡、虚拟卡与外区 App Store 账户管理
   - **随卡面配色的可斜撕保护膜**：从卡片右侧中间向左下斜撕揭膜，支持随时一键重新贴膜
5. **系统能力**
   - iOS 26 原生 `.glassEffect()` 液态玻璃悬浮底栏（支持按住横向滑动切页）与独立搜索按钮
   - 每次回到前台自动核对系统本地通知，补齐缺失的扣款前提醒

---

## 编译与安装到 iPhone（iOS 26）

### 方式 A：在 Windows 上通过 GitHub Actions 云端自动出包（推荐）

1. 在 GitHub 创建一个新的仓库（公开或私有均可）。
2. 在本目录执行以下命令推送代码：
   ```powershell
   git init
   git add .
   git commit -m "feat: initial Cungen iOS SwiftUI + Metal app"
   git branch -M main
   git remote add origin https://github.com/<你的用户名>/<仓库名>.git
   git push -u origin main
   ```
3. 打开 GitHub 仓库的 **Actions** 页面，等待 `Build iOS IPA (Unsigned)` 运行完成。
4. 在底部 **Artifacts** 中下载 `Cungen-iOS-IPA`，解压得到 `Cungen-iOS-unsigned.ipa`。
5. 使用 **AltStore / SideStore / Sideloadly / TrollStore** 安装到你的 iPhone（iOS 26）。

### 方式 B：在 macOS 上使用 Xcode 26 直接真机运行

```bash
brew install xcodegen
xcodegen generate
open Cungen.xcodeproj
```
在 Xcode 中选择你的 Apple ID Team 与真机设备，点击 Run 即可安装运行。
