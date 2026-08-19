import { ClipboardItem, ClipboardRepository } from '../common/ClipboardRepository';

@Entry
@Component
struct Index {
  @State selectedTab: number = 0;
  @State testText: string = '';
  @State statusText: string = '等待读取系统剪贴板';
  @State clipboardItems: Array<ClipboardItem> = [];

  private remoteUpdateListener = (): void => {
    this.refreshClipboard(true);
  };

  aboutToAppear(): void {
    ClipboardRepository.subscribeRemoteUpdates(this.remoteUpdateListener);
    this.refreshClipboard(false);
  }

  aboutToDisappear(): void {
    ClipboardRepository.unsubscribeRemoteUpdates(this.remoteUpdateListener);
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text('CrossDeviceIME')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#172033')
          Text('跨设备剪贴板输入法')
            .fontSize(13)
            .fontColor('#667085')
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('IME')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor('#2563EB')
          .backgroundColor('#E8F0FF')
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .borderRadius(16)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 18, bottom: 14 })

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
          this.refreshClipboard(false);
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F6F8FC')
  }

  @Builder
  private buildHome() {
    Scroll() {
      Column({ space: 16 }) {
        Column({ space: 8 }) {
          Text('正常输入法')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#172033')
          Text('安装并启用后，在任意输入框中使用标准字母、空格、回车和删除键。点击键盘上的“其他设备剪贴板”即可插入系统同步内容。')
            .fontSize(14)
            .fontColor('#667085')
            .lineHeight(22)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        Column({ space: 12 }) {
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
            .backgroundColor('#2563EB')
            .fontColor(Color.White)
            .onClick((): void => {
              this.copyTestText();
            })
          Text(this.statusText)
            .fontSize(13)
            .fontColor('#667085')
            .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(Color.White)
        .borderRadius(18)

        Column({ space: 10 }) {
          Text('多设备同步方式')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#172033')
          Text('系统自动发现当前华为账号下、已开启跨设备剪贴板的全部设备，不区分只有两台还是多台设备。应用接收远端剪贴板变化，不自行保存账号或建立蓝牙/星闪连接。')
            .fontSize(14)
            .fontColor('#667085')
            .lineHeight(22)
          Text('●  Wi‑Fi / 蓝牙 / 跨设备剪贴板开关由系统管理')
            .fontSize(13)
            .fontColor('#12B76A')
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
    Scroll() {
      Column({ space: 14 }) {
        Column({ space: 6 }) {
          Text('其他设备剪贴板')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#172033')
          Text('这里显示本次运行期间收到的远端剪贴板内容。系统剪贴板只提供当前内容，不提供设备来源列表。')
            .fontSize(13)
            .fontColor('#667085')
            .lineHeight(20)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        Button('刷新当前系统剪贴板')
          .width('100%')
          .height(46)
          .backgroundColor('#172033')
          .fontColor(Color.White)
          .onClick((): void => {
            this.refreshClipboard(false);
          })
        if (this.clipboardItems.length === 0) {
          Column({ space: 8 }) {
            Text('还没有收到剪贴板内容')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor('#344054')
            Text('请在另一台设备复制文本，然后保持本机解锁并打开跨设备剪贴板。')
              .fontSize(13)
              .fontColor('#667085')
              .textAlign(TextAlign.Center)
              .lineHeight(20)
          }
          .width('100%')
          .padding(24)
          .backgroundColor(Color.White)
          .borderRadius(18)
        } else {
          ForEach(this.clipboardItems, (item: ClipboardItem): void => {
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
  private buildClipboardItem(item: ClipboardItem) {
    Column({ space: 10 }) {
      Row() {
        Text(item.remote ? '其他设备' : '当前设备')
          .fontSize(12)
          .fontColor(item.remote ? '#2563EB' : '#667085')
          .backgroundColor(item.remote ? '#E8F0FF' : '#F2F4F7')
          .padding({ left: 8, right: 8, top: 5, bottom: 5 })
          .borderRadius(10)
        Text(item.source)
          .fontSize(12)
          .fontColor('#98A2B3')
          .margin({ left: 8 })
      }
      .width('100%')
      Text(item.text)
        .fontSize(16)
        .fontColor('#172033')
        .width('100%')
        .maxLines(4)
      Button('写入当前设备剪贴板')
        .height(38)
        .fontSize(13)
        .backgroundColor('#F2F4F7')
        .fontColor('#344054')
        .onClick((): void => {
          this.writeItemToClipboard(item.text);
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(18)
  }

  @Builder
  private buildSettings() {
    Scroll() {
      Column({ space: 14 }) {
        Text('使用前检查')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#172033')
          .width('100%')
        this.buildSettingCard('1', '在系统设置中启用 CrossDeviceIME', '设置 > 系统和更新 > 语言和输入法 > 默认输入法')
        this.buildSettingCard('2', '切换输入法安全模式', '要读取跨设备剪贴板，请将本输入法切换到完整体验模式。基础访问模式按系统规则禁止剪贴板和分布式能力。')
        this.buildSettingCard('3', '打开系统跨设备剪贴板', '同一华为账号登录多台设备，并打开跨设备剪贴板、Wi‑Fi 和蓝牙；设备需解锁并保持亮屏。')
        Text('安全说明：CrossDeviceIME 不建立自己的网络、蓝牙或星闪通道；多设备发现和剪贴板传输由 HarmonyOS 系统完成。')
          .fontSize(13)
          .fontColor('#667085')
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
        .backgroundColor('#2563EB')
        .borderRadius(14)
      Column({ space: 5 }) {
        Text(title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#172033')
        Text(detail)
          .fontSize(13)
          .fontColor('#667085')
          .lineHeight(20)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(18)
  }

  private async refreshClipboard(remote: boolean): Promise<void> {
    const item: ClipboardItem | undefined = await ClipboardRepository.readLatest(remote);
    this.clipboardItems = ClipboardRepository.getHistory();
    this.statusText = item ? `${item.source}已更新` : ClipboardRepository.getLastError();
  }

  private async copyTestText(): Promise<void> {
    const text: string = this.testText.trim().length > 0 ? this.testText : 'CrossDeviceIME 多设备剪贴板测试';
    const success: boolean = await ClipboardRepository.writeText(text);
    this.clipboardItems = ClipboardRepository.getHistory();
    this.statusText = success ? '已写入系统剪贴板，可在其他设备粘贴' : ClipboardRepository.getLastError();
  }

  private async writeItemToClipboard(text: string): Promise<void> {
    const success: boolean = await ClipboardRepository.writeText(text);
    this.statusText = success ? '已写入当前设备剪贴板' : ClipboardRepository.getLastError();
  }
}
