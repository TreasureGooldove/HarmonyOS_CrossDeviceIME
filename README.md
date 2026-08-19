# CrossDeviceIME

<p align="center">
  <img src="https://img.shields.io/badge/HarmonyOS-6.0.2-5B5CE2?style=flat" alt="HarmonyOS 6.0.2">
  <img src="https://img.shields.io/badge/API-22-0F9F9A?style=flat" alt="API 22">
  <a href="https://github.com/TreasureGooldove/HarmonyOS_CrossDeviceIME"><img src="https://img.shields.io/github/stars/TreasureGooldove/HarmonyOS_CrossDeviceIME?style=flat&label=%E2%98%85&color=08C" alt="GitHub stars"></a>
  <img src="https://img.shields.io/badge/version-1.0.0-4D6BFE?style=flat" alt="Version 1.0.0">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-2EA44F?style=flat" alt="MIT License"></a>
</p>

<p align="center">把“复制在另一台设备上”变成输入法里的一个入口。</p>

CrossDeviceIME 是一个 HarmonyOS 跨设备剪贴板输入法。它保留标准英文键盘体验，同时提供“其他设备剪贴板”，让用户按设备名称和 IP 进入目标设备，再查看并插入该设备同步到本应用的剪贴板历史。

版本 `1.0.0` · HarmonyOS API 22 · [MIT](LICENSE)

## 30 秒启动

1. 使用 DevEco Studio 打开本项目。
2. 连接 HarmonyOS 测试设备，或准备多个处于同一局域网/华为账号环境的设备。
3. 在项目根目录构建并安装：

```bash
devecocli build --build-mode debug
devecocli run --module entry --device <device-ip:port> --skip-build
```

4. 在每台参与设备上登录同一华为账号，开启系统跨设备剪贴板。
5. 在系统输入法管理中启用 CrossDeviceIME，并切换到完整体验模式。
6. 打开应用完成首次权限确认和设备握手，然后在任意输入框中切换到 CrossDeviceIME。

## 为什么需要它

系统跨设备剪贴板适合快速同步最近复制的内容，但在输入法场景中，用户通常还需要：

- 知道剪贴板内容来自哪台设备；
- 在多台设备之间选择明确的来源；
- 进入某台设备查看它同步到本应用的全部剪贴板历史；
- 不离开当前输入框，直接把历史内容插入当前位置。

CrossDeviceIME 将这些动作收进输入法的“其他设备剪贴板”入口，减少应用之间来回切换。

## 首版能力

### 标准输入法

- 注册真实的 `InputMethodExtensionAbility`，可在系统输入框中使用。
- 支持英文大小写、字母、空格、回车和删除。
- 支持从键盘页面打开本地剪贴板或其他设备剪贴板。
- 点击剪贴板记录后，直接提交文本到当前输入框。

### 本地与其他设备剪贴板

主应用和输入法都提供相同的两级入口：

```text
其他设备剪贴板
├── 本地剪贴板
│   └── 本机已采集的剪贴板记录
└── 读取其他设备剪贴板
    ├── 李艺泽的 Mate 70 Pro · 192.168.x.x
    │   └── 该设备同步到 CrossDeviceIME 的全部剪贴板历史
    ├── 谷鸽的 Pura 80 Pro+ · 192.168.x.x
    │   └── 该设备同步到 CrossDeviceIME 的全部剪贴板历史
    └── 更多已安装设备
```

- 设备列表按设备名称和 IP 展示，点击设备后进入下一级历史列表。
- 设备列表仅展示已安装 CrossDeviceIME 且完成应用握手的设备。
- 支持同一华为账号下的多台设备，不限制为两台。
- 剪贴板记录会在应用运行后开始采集；不会凭空读取安装前的系统历史。

### 多设备协同示例

| 操作 | 设备 A | 设备 B |
| --- | --- | --- |
| 复制 | 复制 `aaa` | 复制 `bbb` |
| 查看 | 进入“其他设备剪贴板” | 进入“其他设备剪贴板” |
| 选择 | 进入设备 B 后查看 `bbb` | 进入设备 A 后查看 `aaa` |
| 插入 | 点击记录，写入当前输入框 | 点击记录，写入当前输入框 |

增加设备 C、设备 D 后，流程保持不变：先选择设备，再查看该设备的历史。

## 从复制到插入

```text
每台设备安装并启用 CrossDeviceIME
              │
              ▼
登录同一华为账号，开启系统跨设备剪贴板
              │
              ▼
应用发布设备信息，系统发现已安装并完成握手的设备
              │
              ▼
本机剪贴板记录写入分布式键值数据
              │
              ▼
HarmonyOS 负责跨设备数据同步
              │
              ▼
主应用和输入法读取共享缓存，按设备展示历史
              │
              ▼
点击记录，插入当前输入框
```

输入法进程优先读取应用侧共享缓存，并以本地缓存和分布式数据作为回退来源。这样切换到“其他设备剪贴板”时，不需要依赖输入法进程重新等待整套同步流程。

## 安装与启用

### 设备侧准备

在每台参与同步的设备上完成以下设置：

1. 登录同一华为账号。
2. 打开 Wi-Fi、蓝牙和系统跨设备剪贴板相关开关。
3. 安装并首次运行 CrossDeviceIME，授予剪贴板、分布式数据和网络信息相关权限。
4. 在系统设置中启用 CrossDeviceIME。
5. 将输入法切换为完整体验模式。基础访问模式无法正常使用剪贴板和分布式能力。
6. 保持设备解锁、亮屏，并至少打开一次应用，让设备完成发现和握手。

不同 HarmonyOS 版本的设置名称可能略有差异，请以设备实际系统界面为准。

### DevEco Studio

使用 DevEco Studio 打开 `D:\DESKTOP\DEV\CrossDeviceIME`，选择 `entry` 模块，连接设备后执行运行即可。

### DevEco CLI

构建：

```bash
devecocli build --build-mode debug
```

安装到指定设备：

```bash
devecocli run --module entry --device <device-ip:port> --skip-build
```

将 `<device-ip:port>` 替换为 DevEco CLI 能识别的设备地址。多设备测试时，需要在每台设备上分别安装并启用该输入法。

## 多设备测试

以两台设备为例：

1. 设备 A 安装并运行 CrossDeviceIME，复制一段文本，例如 `aaa`。
2. 设备 B 安装并运行 CrossDeviceIME，复制另一段文本，例如 `bbb`。
3. 在设备 B 的输入法中打开“其他设备剪贴板”。
4. 进入设备 A 的设备卡片，确认可以看到 `aaa`。
5. 点击 `aaa`，确认文本被插入设备 B 当前的输入框。
6. 在设备 A 上重复操作，进入设备 B 的卡片并确认可以读取 `bbb`。

三台或更多设备的测试方式相同。列表只会出现已经安装 CrossDeviceIME 并完成握手的设备；未安装该输入法的设备不会被列出。

## 权限与系统能力

| 能力 | 用途 |
| --- | --- |
| `ohos.permission.READ_PASTEBOARD` | 读取和监听本地/跨设备剪贴板内容 |
| `ohos.permission.DISTRIBUTED_DATASYNC` | 保存并同步设备剪贴板历史 |
| `ohos.permission.GET_NETWORK_INFO` | 展示设备网络地址和连接状态 |
| `InputMethodExtensionAbility` | 注册系统输入法服务并向输入框提交文本 |
| `SystemPasteboard.onRemoteUpdate()` | 接收系统跨设备剪贴板更新 |
| `distributedDeviceManager` | 发现设备并展示设备名称、IP 和应用握手状态 |

应用不自建云端账户、服务器或传输协议，设备发现和跨设备传输由 HarmonyOS 系统能力负责。

## 它不会替你做什么

- 不会建立独立的云端剪贴板数据库。
- 不会自行实现蓝牙、星闪或 Wi-Fi 传输链路。
- 不会读取 CrossDeviceIME 安装前的系统剪贴板历史。
- 不会展示未安装该输入法或尚未完成应用握手的设备。
- 不会保存华为账号密码、账号令牌等敏感凭据。
- 不承诺同步任意类型的系统剪贴板对象；当前首版以文本输入和插入为主。

## 故障排查

### 设备列表为空

请依次确认：

1. 所有设备登录的是同一华为账号。
2. 系统跨设备剪贴板、Wi-Fi 和蓝牙均已开启。
3. 每台设备都已安装并启用 CrossDeviceIME。
4. 输入法处于完整体验模式。
5. 每台设备都至少打开过一次应用并完成首次权限确认。

### 主应用有记录，但输入法里暂时为空

退出当前剪贴板详情页，返回键盘根页面后重新进入“其他设备剪贴板”。设备发现、分布式数据同步和输入法共享缓存可能需要数秒完成。

### 设备能看到，但没有历史记录

CrossDeviceIME 只从应用运行后开始采集剪贴板。请在目标设备上重新复制一段文本，并保持应用或输入法运行片刻后再刷新。

## 开发

项目使用 ArkTS 和 ArkUI 开发，当前目标 SDK 为 HarmonyOS API 22（`6.0.2(22)`）。

```bash
devecocli build --build-mode debug
```

主要代码位于：

- `entry/src/main/ets/common/ClipboardRepository.ets`：剪贴板记录、设备发现和跨设备数据访问。
- `entry/src/main/ets/pages/Index.ets`：主应用页面。
- `entry/src/main/ets/InputMethodExtensionAbility/InputMethodService.ets`：输入法扩展服务。
- `entry/src/main/ets/InputMethodExtensionAbility/model/KeyboardController.ets`：键盘输入控制器。
- `entry/src/main/ets/InputMethodExtensionAbility/pages/Keyboard.ets`：输入法键盘与剪贴板页面。

## 项目结构

```text
CrossDeviceIME/
├── AppScope/
│   └── app.json5
├── entry/
│   └── src/main/
│       ├── ets/
│       │   ├── common/ClipboardRepository.ets
│       │   ├── pages/Index.ets
│       │   └── InputMethodExtensionAbility/
│       │       ├── InputMethodService.ets
│       │       ├── model/KeyboardController.ets
│       │       └── pages/Keyboard.ets
│       └── resources/base/
│           └── profile/
│               ├── input_method_config.json
│               └── main_pages.json
├── build-profile.json5
├── hvigorfile.ts
├── oh-package.json5
└── README.md
```

## 当前边界与路线图

当前版本已经覆盖：

- 可被系统启用的标准英文输入法；
- 本地剪贴板和其他设备剪贴板两级入口；
- 按设备名称/IP 选择来源设备；
- 仅展示已安装并完成握手的设备；
- 多设备历史读取和点击插入；
- 输入法进程共享缓存，降低跨进程读取延迟。

后续可以继续完善：

- 中文拼音及更多输入方案；
- 富文本、图片等更多剪贴板类型；
- 历史记录分页、搜索和删除；
- 更详细的同步状态、失败提示和设备管理；
- 更完整的多设备自动化测试。

## 许可证

本项目基于 [MIT License](LICENSE) 开源。

CrossDeviceIME 是独立开发项目，与华为官方无隶属或授权关系。
