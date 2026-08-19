# CrossDeviceIME

HarmonyOS 输入法示例：标准英文键盘 + “其他设备剪贴板”入口。

## 功能

- 注册真实 `InputMethodExtensionAbility`，支持系统输入法设置与输入框绑定。
- 提供字母、大小写、空格、回车、删除等基础输入能力。
- 使用 HarmonyOS `SystemPasteboard.onRemoteUpdate()` 接收跨设备剪贴板变化。
- 支持在同一华为账号下的多台设备之间同步，不限制设备数量。
- 主界面提供剪贴板读取、写入和系统配置检查页。

## 构建

在 `CrossDeviceIME` 目录执行：

```text
devecocli build --build-mode debug
```

工程当前使用 API Level 22。模板创建脚本使用本机 SDK fallback，因此构建时以 DevEco CLI 实际 SDK 为准。

## 多设备测试前提

HarmonyOS 系统负责设备发现和剪贴板传输，应用不自行建立蓝牙、星闪或网络通道。测试前请在所有设备上：

1. 登录同一华为账号。
2. 打开 Wi‑Fi、蓝牙和系统“跨设备剪贴板”。
3. 保持设备解锁、亮屏。
4. 在设置中启用 CrossDeviceIME，并将输入法切换为完整体验模式；基础访问模式会禁止剪贴板和分布式能力。

输入法扩展可以收到远端变化事件，但系统 API 不提供远端设备列表或设备来源名称；因此应用展示“其他设备”标签，并由系统决定具体来源设备。
