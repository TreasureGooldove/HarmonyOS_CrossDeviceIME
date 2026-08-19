import { ClipboardDevice, ClipboardItem, ClipboardRepository } from '../common/ClipboardRepository';

const COLOR_BACKGROUND: string = '#F4F6FB';
const COLOR_PRIMARY: string = '#5B5CE2';
const COLOR_PRIMARY_DARK: string = '#1B2352';
const COLOR_TEAL: string = '#0F9F9A';
const COLOR_TEXT: string = '#18233A';
const COLOR_MUTED: string = '#667085';
const COLOR_SUBTLE: string = '#98A2B3';
const COLOR_SURFACE: string = '#FFFFFF';
const COLOR_SOFT: string = '#F7F8FC';

@Entry
@Component
struct Index {
  @State selectedTab: number = 0;
  @State testText: string = '';
  @State statusText: string = '等待读取系统剪贴板';
  @State clipboardItems: Array<ClipboardItem> = [];
  @State localClipboardItems: Array<ClipboardItem> = [];
  @State remoteDevices: Array<ClipboardDevice> = [];
  @State selectedDevice: ClipboardDevice | undefined = undefined;
  @State selectedDeviceItems: Array<ClipboardItem> = [];
  @State clipboardPage: string = 'root';

  private remoteUpdateListener = (): void => {
    this.refreshClipboard(true);
  };

  aboutToAppear(): void {
    ClipboardRepository.subscribeRemoteUpdates(this.remoteUpdateListener);
    void ClipboardRepository.refresh();
    void this.refreshClipboard(false);
  }

  aboutToDisappear(): void {
    ClipboardRepository.unsubscribeRemoteUpdates(this.remoteUpdateListener);
  }

  build() {
    Column() {
      Row() {
        Text('C')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .textAlign(TextAlign.Center)
          .width(40)
          .height(40)
          .backgroundColor(COLOR_PRIMARY)
          .borderRadius(14)
        Column() {
          Text('CrossDeviceIME')
            .fontSize(19)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT)
          Text('跨设备剪贴板输入法')
            .fontSize(13)
            .fontColor(COLOR_MUTED)
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('输入法')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_PRIMARY)
          .backgroundColor('#EEEDFF')
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .borderRadius(16)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 16, bottom: 12 })

      Tabs({ barPosition: BarPosition.End, index: this.selectedTab }) {
        TabContent() {
          this.buildHome()
        }
        .tabBar('键盘')
        TabContent() {
          this.buildClipboard()
        }
        .tabBar('其他设备剪贴板')
        TabContent() {
          this.buildSettings()
        }
        .tabBar('设置')
      }
      .barHeight(56)
      .layoutWeight(1)
      .onChange((index: number): void => {
        this.selectedTab = index;
        if (index === 1) {
          this.openClipboardRoot();
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_BACKGROUND)
  }

  @Builder
  private buildHome() {
    Scroll() {
      Column({ space: 16 }) {
        Column({ space: 12 }) {
          Row() {
            Column({ space: 7 }) {
              Text('跨设备，随手粘贴')
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)
              Text('标准输入体验，剪贴板随设备流转')
                .fontSize(13)
                .fontColor('#D8DBFF')
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            Column({ space: 3 }) {
              Text(`${this.remoteDevices.length}`)
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)
              Text('台设备')
                .fontSize(11)
                .fontColor('#D8DBFF')
            }
            .alignItems(HorizontalAlign.End)
          }
          .width('100%')
          Row() {
            Text('●')
              .fontSize(12)
              .fontColor('#62D6B4')
            Text(this.remoteDevices.length > 0 ? '已发现可用设备' : '正在等待设备发现')
              .fontSize(12)
              .fontColor('#E7E9FF')
              .margin({ left: 6 })
          }
          .width('100%')
        }
        .width('100%')
        .padding(20)
        .backgroundColor(COLOR_PRIMARY_DARK)
        .borderRadius(24)

        Column({ space: 8 }) {
          Text('正常输入法')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT)
          Text('安装并启用后，在任意输入框中使用标准字母、空格、回车和删除键。点击键盘上的“其他设备剪贴板”即可插入系统同步内容。')
            .fontSize(14)
            .fontColor(COLOR_MUTED)
            .lineHeight(22)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        Column({ space: 12 }) {
          Row() {
            Text('快速验证')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT)
            Text('本机')
              .fontSize(11)
              .fontColor(COLOR_TEAL)
              .backgroundColor('#E7F8F4')
              .padding({ left: 8, right: 8, top: 5, bottom: 5 })
              .borderRadius(10)
              .margin({ left: 8 })
          }
          .width('100%')
          Text('测试输入框')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#344054')
          TextInput({ placeholder: '在这里输入，验证键盘安装效果', text: this.testText })
            .height(52)
            .backgroundColor(Color.White)
            .borderRadius(14)
            .onChange((value: string): void => {
              this.testText = value;
            })
          Button('复制测试文本到跨设备剪贴板')
            .width('100%')
            .height(48)
            .backgroundColor(COLOR_PRIMARY)
            .fontColor(Color.White)
            .onClick((): void => {
              this.copyTestText();
            })
          Text(this.statusText)
            .fontSize(13)
            .fontColor(COLOR_MUTED)
            .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(Color.White)
        .borderRadius(18)

        Column({ space: 10 }) {
          Row() {
            Text('设备协同')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT)
            Text('系统能力')
              .fontSize(11)
              .fontColor(COLOR_PRIMARY)
              .backgroundColor('#EEEDFF')
              .padding({ left: 8, right: 8, top: 5, bottom: 5 })
              .borderRadius(10)
              .margin({ left: 8 })
          }
          .width('100%')
          Text('系统自动发现当前华为账号下、已开启跨设备剪贴板的全部设备，不区分只有两台还是多台设备。应用接收远端剪贴板变化，不自行保存账号或建立蓝牙/星闪连接。')
            .fontSize(14)
            .fontColor(COLOR_MUTED)
            .lineHeight(22)
          Text('●  Wi‑Fi / 蓝牙 / 跨设备剪贴板开关由系统管理')
            .fontSize(13)
            .fontColor(COLOR_TEAL)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding(16)
        .backgroundColor('#EEF4FF')
        .borderRadius(18)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 8, bottom: 20 })
    }
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder
  private buildClipboard() {
    if (this.clipboardPage === 'root') {
      this.buildClipboardRoot()
    } else if (this.clipboardPage === 'local') {
      this.buildLocalClipboard()
    } else if (this.clipboardPage === 'devices') {
      this.buildRemoteDevices()
    } else {
      this.buildDeviceClipboard()
    }
  }

  @Builder
  private buildClipboardRoot() {
    Scroll() {
      Column({ space: 14 }) {
        this.buildClipboardHeader('剪贴板', '先选择本地剪贴板，或进入其他设备后再查看该设备的全部历史记录。', false)
        Button('刷新设备与剪贴板')
          .width('100%')
          .height(44)
          .backgroundColor(COLOR_PRIMARY_DARK)
          .fontColor(Color.White)
          .onClick((): void => {
            this.refreshClipboardRoot();
          })
        Column({ space: 12 }) {
          this.buildClipboardEntry('本', '本地剪贴板', '查看当前设备已由本应用采集的全部历史记录', '当前设备', '#F2F4F7', '#344054', (): void => {
            this.openLocalClipboard();
          })
          this.buildClipboardEntry('远', '读取其他设备剪贴板', '按设备名称和 IP 进入，再查看该设备的全部剪贴板', `${this.remoteDevices.length} 台可用设备`, '#EEEDFF', COLOR_PRIMARY, (): void => {
            this.openRemoteDevices();
          })
        }
        .width('100%')
        .padding(14)
        .backgroundColor(COLOR_SURFACE)
        .borderRadius(20)
        Row({ space: 10 }) {
          this.buildClipboardMetric('本地记录', `${this.localClipboardItems.length} 条`, '#F2F4F7', COLOR_TEXT)
          this.buildClipboardMetric('可用设备', `${this.remoteDevices.length} 台`, '#E7F8F4', COLOR_TEAL)
        }
        .width('100%')
        Text(this.statusText)
          .fontSize(13)
          .fontColor(COLOR_MUTED)
          .width('100%')
          .lineHeight(20)
        Text('说明：系统不会向应用开放系统级历史剪贴板数据库。本应用从安装并运行后开始采集文本，并通过 HarmonyOS 分布式数据服务同步到同一应用的其他设备。')
          .fontSize(12)
          .fontColor(COLOR_SUBTLE)
          .width('100%')
          .lineHeight(18)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 8, bottom: 20 })
    }
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder
  private buildLocalClipboard() {
    Scroll() {
      Column({ space: 14 }) {
        this.buildClipboardHeader('本地剪贴板', '当前设备的剪贴板历史，点击记录可写回系统剪贴板。', true)
        if (this.localClipboardItems.length === 0) {
          this.buildClipboardEmpty('还没有本地历史', '复制文本后，本应用会从现在开始保存本地剪贴板记录。')
        } else {
          ForEach(this.localClipboardItems, (item: ClipboardItem): void => {
            this.buildClipboardItem(item);
          }, (item: ClipboardItem): string => item.id)
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 8, bottom: 20 })
    }
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder
  private buildRemoteDevices() {
    Scroll() {
      Column({ space: 14 }) {
        this.buildClipboardHeader('读取其他设备剪贴板', '选择设备名称和 IP；进入后可以访问该设备同步到本应用的全部剪贴板历史。', true)
        if (this.remoteDevices.length === 0) {
          this.buildClipboardEmpty('没有发现其他设备', '请确认设备登录同一华为账号，并开启跨设备数据同步、Wi‑Fi 或蓝牙。')
        } else {
          ForEach(this.remoteDevices, (device: ClipboardDevice): void => {
            this.buildDeviceEntry(device);
          }, (device: ClipboardDevice): string => device.networkId)
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 8, bottom: 20 })
    }
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder
  private buildDeviceClipboard() {
    Scroll() {
      Column({ space: 14 }) {
        this.buildClipboardHeader(
          this.selectedDevice ? this.selectedDevice.deviceName : '设备剪贴板',
          this.selectedDevice ? `${this.selectedDevice.address} · 全部历史记录` : '设备剪贴板历史',
          true
        )
        if (this.selectedDeviceItems.length === 0) {
          this.buildClipboardEmpty('该设备还没有可用历史', '只有该设备安装并运行本应用后采集的记录，才能同步并在这里访问。')
        } else {
          ForEach(this.selectedDeviceItems, (item: ClipboardItem): void => {
            this.buildClipboardItem(item);
          }, (item: ClipboardItem): string => item.id)
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 8, bottom: 20 })
    }
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder
  private buildClipboardHeader(title: string, detail: string, showBack: boolean) {
    Column({ space: 8 }) {
      Row() {
        if (showBack) {
          Button('‹')
            .width(38)
            .height(34)
            .fontSize(24)
            .fontColor(COLOR_TEXT)
            .backgroundColor('#F2F4F7')
            .borderRadius(12)
            .onClick((): void => {
              this.navigateClipboardBack();
            })
        }
        Text(title)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT)
          .margin({ left: showBack ? 10 : 0 })
      }
      .width('100%')
      Text(detail)
        .fontSize(13)
        .fontColor(COLOR_MUTED)
        .lineHeight(20)
        .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }

  @Builder
  private buildClipboardMetric(title: string, value: string, background: string, valueColor: string) {
    Column({ space: 4 }) {
      Text(title)
        .fontSize(11)
        .fontColor(COLOR_MUTED)
      Text(value)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(valueColor)
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    .padding({ left: 14, right: 14, top: 12, bottom: 12 })
    .backgroundColor(background)
    .borderRadius(14)
  }

  @Builder
  private buildClipboardEntry(mark: string, title: string, detail: string, badge: string, badgeBackground: string,
    badgeColor: string, action: () => void) {
    Button() {
      Row() {
        Text(mark)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(badgeColor)
          .textAlign(TextAlign.Center)
          .width(34)
          .height(34)
          .backgroundColor(badgeBackground)
          .borderRadius(12)
          .margin({ right: 12 })
        Column({ space: 5 }) {
          Text(title)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(COLOR_TEXT)
          Text(detail)
            .fontSize(12)
            .fontColor(COLOR_MUTED)
            .lineHeight(18)
            .textAlign(TextAlign.Start)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(badge)
          .fontSize(11)
          .fontColor(badgeColor)
          .backgroundColor(badgeBackground)
          .padding({ left: 8, right: 8, top: 6, bottom: 6 })
          .borderRadius(10)
      }
      .width('100%')
    }
    .width('100%')
    .height(82)
    .backgroundColor(COLOR_SOFT)
    .borderRadius(16)
    .onClick(action)
  }

  @Builder
  private buildDeviceEntry(device: ClipboardDevice) {
    Button() {
      Row() {
        Column({ space: 5 }) {
          Text(device.deviceName)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(COLOR_TEXT)
          Text(device.address)
            .fontSize(12)
            .fontColor(COLOR_MUTED)
          Text('HarmonyOS 分布式设备')
            .fontSize(11)
            .fontColor(COLOR_SUBTLE)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('进入 ›')
          .fontSize(13)
          .fontColor(COLOR_PRIMARY)
      }
      .width('100%')
    }
    .width('100%')
    .height(90)
    .backgroundColor(COLOR_SURFACE)
    .borderRadius(16)
    .onClick((): void => {
      this.openDeviceClipboard(device);
    })
  }

  @Builder
  private buildClipboardEmpty(title: string, detail: string) {
    Column({ space: 8 }) {
      Text(title)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLOR_TEXT)
      Text(detail)
        .fontSize(13)
        .fontColor(COLOR_MUTED)
        .textAlign(TextAlign.Center)
        .lineHeight(20)
    }
    .width('100%')
    .padding(24)
    .backgroundColor(Color.White)
    .borderRadius(18)
  }

  @Builder
  private buildClipboardItem(item: ClipboardItem) {
    Column({ space: 10 }) {
      Row() {
      Text(item.deviceName || (item.remote ? '其他设备' : '当前设备'))
        .fontSize(12)
          .fontColor(item.remote ? COLOR_PRIMARY : COLOR_MUTED)
          .backgroundColor(item.remote ? '#EEEDFF' : '#F2F4F7')
          .padding({ left: 8, right: 8, top: 5, bottom: 5 })
          .borderRadius(10)
      Text(item.source)
        .fontSize(12)
        .fontColor(COLOR_SUBTLE)
          .margin({ left: 8 })
      }
      .width('100%')
      Text(item.address.length > 0 ? item.address : '系统分布式网络')
        .fontSize(11)
        .fontColor(COLOR_SUBTLE)
        .width('100%')
      Text(item.text)
        .fontSize(16)
        .fontColor(COLOR_TEXT)
        .width('100%')
        .maxLines(4)
      Button('写入当前设备剪贴板')
        .height(38)
        .fontSize(13)
        .backgroundColor('#EEEDFF')
        .fontColor(COLOR_PRIMARY)
        .onClick((): void => {
          this.writeItemToClipboard(item.text);
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor(COLOR_SURFACE)
    .borderRadius(18)
  }

  @Builder
  private buildSettings() {
    Scroll() {
      Column({ space: 14 }) {
        Text('使用前检查')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT)
          .width('100%')
        this.buildSettingCard('1', '在系统设置中启用 CrossDeviceIME', '设置 > 系统和更新 > 语言和输入法 > 默认输入法')
        this.buildSettingCard('2', '切换输入法安全模式', '要读取跨设备剪贴板，请将本输入法切换到完整体验模式。基础访问模式按系统规则禁止剪贴板和分布式能力。')
        this.buildSettingCard('3', '打开系统跨设备剪贴板', '同一华为账号登录多台设备，并打开跨设备剪贴板、Wi‑Fi 和蓝牙；设备需解锁并保持亮屏。')
        Text('安全说明：CrossDeviceIME 不建立自己的网络、蓝牙或星闪通道；多设备发现和剪贴板传输由 HarmonyOS 系统完成。')
          .fontSize(13)
          .fontColor(COLOR_MUTED)
          .lineHeight(20)
          .width('100%')
          .padding(16)
          .backgroundColor('#FFF7ED')
          .borderRadius(16)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 8, bottom: 20 })
    }
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder
  private buildSettingCard(number: string, title: string, detail: string) {
    Row({ space: 12 }) {
      Text(number)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(Color.White)
        .width(28)
        .height(28)
        .textAlign(TextAlign.Center)
        .backgroundColor(COLOR_PRIMARY)
        .borderRadius(14)
      Column({ space: 5 }) {
        Text(title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT)
        Text(detail)
          .fontSize(13)
          .fontColor(COLOR_MUTED)
          .lineHeight(20)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .padding(16)
    .backgroundColor(COLOR_SURFACE)
    .borderRadius(18)
  }

  private async refreshClipboard(remote: boolean): Promise<void> {
    const item: ClipboardItem | undefined = await ClipboardRepository.readLatest(remote);
    this.clipboardItems = ClipboardRepository.getHistory();
    this.statusText = item ? `${item.source}已更新` : ClipboardRepository.getLastError();
    await this.refreshClipboardRoot();
  }

  private async copyTestText(): Promise<void> {
    const text: string = this.testText.trim().length > 0 ? this.testText : 'CrossDeviceIME 多设备剪贴板测试';
    const success: boolean = await ClipboardRepository.writeText(text);
    this.clipboardItems = ClipboardRepository.getHistory();
    this.statusText = success ? '已写入系统剪贴板，可在其他设备粘贴' : ClipboardRepository.getLastError();
    this.localClipboardItems = await ClipboardRepository.getLocalHistory();
  }

  private async writeItemToClipboard(text: string): Promise<void> {
    const success: boolean = await ClipboardRepository.writeText(text);
    this.statusText = success ? '已写入当前设备剪贴板' : ClipboardRepository.getLastError();
  }

  private async refreshClipboardRoot(): Promise<void> {
    await ClipboardRepository.refresh();
    const devices: Array<ClipboardDevice> = await ClipboardRepository.getDevices();
    this.remoteDevices = devices.filter((device: ClipboardDevice): boolean => !device.isLocal);
    this.localClipboardItems = await ClipboardRepository.getLocalHistory();
    this.clipboardItems = ClipboardRepository.getHistory();
    if (ClipboardRepository.getLastError().length > 0) {
      this.statusText = ClipboardRepository.getLastError();
    }
  }

  private openClipboardRoot(): void {
    this.clipboardPage = 'root';
    void this.refreshClipboardRoot();
  }

  private openLocalClipboard(): void {
    this.clipboardPage = 'local';
    void this.loadLocalClipboard();
  }

  private openRemoteDevices(): void {
    this.clipboardPage = 'devices';
    void this.refreshClipboardRoot();
  }

  private openDeviceClipboard(device: ClipboardDevice): void {
    this.selectedDevice = device;
    this.clipboardPage = 'device';
    this.selectedDeviceItems = [];
    void this.loadDeviceClipboard(device.networkId);
  }

  private async loadLocalClipboard(): Promise<void> {
    this.localClipboardItems = await ClipboardRepository.getLocalHistory();
  }

  private async loadDeviceClipboard(networkId: string): Promise<void> {
    this.selectedDeviceItems = await ClipboardRepository.getDeviceHistory(networkId);
    if (this.selectedDeviceItems.length === 0 && ClipboardRepository.getLastError().length > 0) {
      this.statusText = ClipboardRepository.getLastError();
    }
  }

  private navigateClipboardBack(): void {
    if (this.clipboardPage === 'device') {
      this.clipboardPage = 'devices';
      return;
    }
    this.clipboardPage = 'root';
  }
}
