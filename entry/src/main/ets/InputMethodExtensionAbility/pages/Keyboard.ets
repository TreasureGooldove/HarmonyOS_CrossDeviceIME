import { ClipboardDevice, ClipboardItem, ClipboardRepository } from '../../common/ClipboardRepository';
import { keyboardController } from '../model/KeyboardController';

const KEYBOARD_BACKGROUND: string = '#101A31';
const KEYBOARD_SURFACE: string = '#1E2A46';
const KEYBOARD_KEY: string = '#F8FAFC';
const KEYBOARD_TEXT: string = '#172033';
const KEYBOARD_MUTED: string = '#AEB8D0';

interface KeyItem {
  id: string;
  label: string;
  action: string;
}

const LETTER_ROWS: Array<Array<KeyItem>> = [
  [
    { id: 'q', label: 'q', action: 'text' }, { id: 'w', label: 'w', action: 'text' },
    { id: 'e', label: 'e', action: 'text' }, { id: 'r', label: 'r', action: 'text' },
    { id: 't', label: 't', action: 'text' }, { id: 'y', label: 'y', action: 'text' },
    { id: 'u', label: 'u', action: 'text' }, { id: 'i', label: 'i', action: 'text' },
    { id: 'o', label: 'o', action: 'text' }, { id: 'p', label: 'p', action: 'text' }
  ],
  [
    { id: 'a', label: 'a', action: 'text' }, { id: 's', label: 's', action: 'text' },
    { id: 'd', label: 'd', action: 'text' }, { id: 'f', label: 'f', action: 'text' },
    { id: 'g', label: 'g', action: 'text' }, { id: 'h', label: 'h', action: 'text' },
    { id: 'j', label: 'j', action: 'text' }, { id: 'k', label: 'k', action: 'text' },
    { id: 'l', label: 'l', action: 'text' }
  ],
  [
    { id: 'shift', label: '⇧', action: 'shift' },
    { id: 'z', label: 'z', action: 'text' }, { id: 'x', label: 'x', action: 'text' },
    { id: 'c', label: 'c', action: 'text' }, { id: 'v', label: 'v', action: 'text' },
    { id: 'b', label: 'b', action: 'text' }, { id: 'n', label: 'n', action: 'text' },
    { id: 'm', label: 'm', action: 'text' },
    { id: 'backspace', label: '⌫', action: 'backspace' }
  ]
];

@Entry
@Component
struct Keyboard {
  @State isClipboardVisible: boolean = false;
  @State isShift: boolean = false;
  @State clipboardItems: Array<ClipboardItem> = [];
  @State localClipboardItems: Array<ClipboardItem> = [];
  @State remoteDevices: Array<ClipboardDevice> = [];
  @State selectedDevice: ClipboardDevice | undefined = undefined;
  @State selectedDeviceItems: Array<ClipboardItem> = [];
  @State clipboardPage: string = 'root';
  @State statusText: string = '标准键盘';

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
    Column({ space: 4 }) {
      Row() {
        Text(this.isClipboardVisible ? '其他设备剪贴板' : 'CrossDeviceIME')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#E5E7EB')
          .layoutWeight(1)
        Text(this.remoteDevices.length > 0 ? `${this.remoteDevices.length} 台已连接` : '标准模式')
          .fontSize(10)
          .fontColor(this.remoteDevices.length > 0 ? '#8DE0C8' : KEYBOARD_MUTED)
          .backgroundColor(KEYBOARD_SURFACE)
          .padding({ left: 8, right: 8, top: 5, bottom: 5 })
          .borderRadius(10)
          .margin({ right: 8 })
        Button(this.isClipboardVisible ? '返回键盘' : '剪贴板')
          .height(32)
          .fontSize(12)
          .backgroundColor(KEYBOARD_SURFACE)
          .fontColor('#E5E7EB')
          .onClick((): void => {
            this.isClipboardVisible = !this.isClipboardVisible;
            if (this.isClipboardVisible) {
              this.openClipboardRoot();
            }
          })
      }
      .width('100%')
      .padding({ left: 10, right: 10, top: 6, bottom: 2 })

      if (this.isClipboardVisible) {
        this.buildClipboardPanel()
      } else {
        this.buildKeyboardPanel()
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 6, right: 6, top: 3, bottom: 4 })
    .backgroundColor(KEYBOARD_BACKGROUND)
  }

  @Builder
  private buildKeyboardPanel() {
    ForEach(LETTER_ROWS, (row: Array<KeyItem>): void => {
      Row({ space: 4 }) {
        ForEach(row, (item: KeyItem): void => {
          Button() {
            Text(item.action === 'text' && this.isShift ? item.label.toUpperCase() : item.label)
              .fontSize(item.action === 'text' ? 16 : 15)
              .fontColor(KEYBOARD_TEXT)
              .fontWeight(FontWeight.Medium)
              .textAlign(TextAlign.Center)
              .width('100%')
              .height('100%')
          }
            .layoutWeight(1)
            .height(38)
            .backgroundColor(item.action === 'shift' && this.isShift ? '#B7B9FF' : KEYBOARD_KEY)
            .borderRadius(10)
            .onClick((): void => {
              this.handleKey(item);
            })
        }, (item: KeyItem): string => item.id)
      }
      .width('100%')
    }, (row: Array<KeyItem>): string => row[0].id)

    Row({ space: 4 }) {
      Button() {
        Text('123')
        .fontSize(13)
          .fontColor('#D9E0F2')
          .fontWeight(FontWeight.Medium)
      }
        .width(52)
        .height(38)
        .backgroundColor(KEYBOARD_SURFACE)
        .borderRadius(10)
      Button() {
        Text('空格')
          .fontSize(13)
          .fontColor(KEYBOARD_TEXT)
          .fontWeight(FontWeight.Medium)
      }
        .layoutWeight(1)
        .height(38)
        .backgroundColor(KEYBOARD_KEY)
        .borderRadius(10)
        .onClick((): void => {
          keyboardController.insertText(' ');
        })
      Button() {
        Text('回车')
          .fontSize(13)
          .fontColor(KEYBOARD_TEXT)
          .fontWeight(FontWeight.Medium)
      }
        .width(60)
        .height(38)
        .backgroundColor('#B7B9FF')
        .borderRadius(10)
        .onClick((): void => {
          keyboardController.insertText('\n');
        })
    }
    .width('100%')
  }

  @Builder
  private buildClipboardPanel() {
    Column({ space: 8 }) {
      Row() {
        if (this.clipboardPage !== 'root') {
          Button('‹')
            .width(28)
            .height(28)
            .fontSize(21)
            .fontColor('#E5E7EB')
            .backgroundColor(KEYBOARD_SURFACE)
            .borderRadius(9)
            .onClick((): void => {
              this.navigateClipboardBack();
            })
        }
        Text(this.getClipboardTitle())
          .fontSize(13)
          .fontColor('#E5E7EB')
          .margin({ left: this.clipboardPage === 'root' ? 0 : 8 })
      }
      .width('100%')

      if (this.clipboardPage === 'root') {
        this.buildClipboardRootPanel()
      } else if (this.clipboardPage === 'local') {
        this.buildClipboardHistoryPanel(this.localClipboardItems, '暂无本地历史')
      } else if (this.clipboardPage === 'devices') {
        this.buildClipboardDevicePanel()
      } else {
        this.buildClipboardHistoryPanel(this.selectedDeviceItems, '该设备暂无已同步历史')
      }

      Text(this.statusText)
        .fontSize(11)
        .fontColor(KEYBOARD_MUTED)
        .width('100%')
        .textAlign(TextAlign.Center)
    }
    .layoutWeight(1)
    .width('100%')
  }

  @Builder
  private buildClipboardRootPanel() {
    Column({ space: 8 }) {
      this.buildClipboardEntryPanel('本地剪贴板', '当前设备历史', (): void => {
        this.clipboardPage = 'local';
        void this.loadLocalClipboard();
      })
      this.buildClipboardEntryPanel('读取其他设备剪贴板', `${this.remoteDevices.length} 台已安装设备`, (): void => {
        this.clipboardPage = 'devices';
        void this.refreshAllClipboard();
      })
      Text('选择设备后可查看该设备全部历史，点击内容即可插入当前输入框')
        .fontSize(11)
        .fontColor(KEYBOARD_MUTED)
        .width('100%')
        .textAlign(TextAlign.Center)
        .lineHeight(16)
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  private buildClipboardEntryPanel(title: string, detail: string, action: () => void) {
    Button() {
      Row() {
        Column({ space: 3 }) {
          Text(title)
            .fontSize(14)
            .fontColor(KEYBOARD_TEXT)
          Text(detail)
            .fontSize(11)
            .fontColor('#667085')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('›')
          .fontSize(20)
          .fontColor('#5B5CE2')
      }
      .width('100%')
    }
    .width('100%')
    .height(54)
    .backgroundColor(KEYBOARD_KEY)
    .borderRadius(11)
    .onClick(action)
  }

  @Builder
  private buildClipboardDevicePanel() {
    if (this.remoteDevices.length === 0) {
      Column({ space: 6 }) {
        Text('暂无其他设备')
          .fontSize(15)
          .fontColor('#E5E7EB')
        Text('请检查同一华为账号和跨设备同步开关')
          .fontSize(11)
          .fontColor(KEYBOARD_MUTED)
          .textAlign(TextAlign.Center)
      }
      .layoutWeight(1)
      .width('100%')
      .justifyContent(FlexAlign.Center)
    } else {
      Scroll() {
        Column({ space: 7 }) {
          ForEach(this.remoteDevices, (device: ClipboardDevice): void => {
            Button() {
              Column({ space: 3 }) {
                Row() {
                  Text(device.deviceName)
                    .fontSize(13)
                    .fontColor(KEYBOARD_TEXT)
                    .layoutWeight(1)
                  Text('已安装')
                    .fontSize(9)
                    .fontColor('#0F8078')
                    .backgroundColor('#E7F8F4')
                    .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                    .borderRadius(8)
                }
                .width('100%')
                Text(device.address)
                  .fontSize(10)
                  .fontColor('#667085')
                  .width('100%')
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
            }
            .width('100%')
            .height(58)
            .backgroundColor(KEYBOARD_KEY)
            .borderRadius(11)
            .onClick((): void => {
              this.openDeviceClipboard(device);
            })
          }, (device: ClipboardDevice): string => device.networkId)
        }
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
    }
  }

  @Builder
  private buildClipboardHistoryPanel(items: Array<ClipboardItem>, emptyText: string) {
    if (items.length === 0) {
      Column({ space: 6 }) {
        Text(emptyText)
          .fontSize(15)
          .fontColor('#E5E7EB')
        Text('剪贴板记录会在应用运行后开始采集')
          .fontSize(11)
          .fontColor(KEYBOARD_MUTED)
          .textAlign(TextAlign.Center)
      }
      .layoutWeight(1)
      .width('100%')
      .justifyContent(FlexAlign.Center)
    } else {
      Scroll() {
        Column({ space: 7 }) {
          ForEach(items, (item: ClipboardItem): void => {
            Button() {
              Column({ space: 3 }) {
                Row() {
                  Text(item.deviceName || (item.remote ? '其他设备' : '当前设备'))
                    .fontSize(10)
                    .fontColor(item.remote ? '#5B5CE2' : '#667085')
                    .layoutWeight(1)
                  Text('点击插入')
                    .fontSize(9)
                    .fontColor('#5B5CE2')
                }
                .width('100%')
                Text(item.text)
                  .fontSize(13)
                  .fontColor(KEYBOARD_TEXT)
                  .width('100%')
                  .maxLines(2)
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
            }
            .width('100%')
            .height(58)
            .backgroundColor(KEYBOARD_KEY)
            .borderRadius(11)
            .onClick((): void => {
              this.useClipboardItem(item);
            })
          }, (item: ClipboardItem): string => item.id)
        }
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
    }
  }

  private handleKey(item: KeyItem): void {
    if (item.action === 'shift') {
      this.isShift = !this.isShift;
      return;
    }
    if (item.action === 'backspace') {
      keyboardController.deleteBackward();
      return;
    }
    const text: string = this.isShift ? item.label.toUpperCase() : item.label;
    keyboardController.insertText(text);
    this.isShift = false;
  }

  private async refreshClipboard(remote: boolean): Promise<void> {
    await ClipboardRepository.readLatest(remote);
    this.clipboardItems = ClipboardRepository.getHistory();
    this.statusText = ClipboardRepository.getLastError().length > 0
      ? ClipboardRepository.getLastError()
      : (remote ? '收到其他设备剪贴板更新' : '标准键盘');
    await this.refreshAllClipboard();
  }

  private async useClipboardItem(item: ClipboardItem): Promise<void> {
    const success: boolean = await keyboardController.insertText(item.text);
    this.statusText = success ? '已插入文本' : '当前没有可用的输入框';
    this.isClipboardVisible = false;
  }

  private getClipboardTitle(): string {
    if (this.clipboardPage === 'local') {
      return '本地剪贴板';
    }
    if (this.clipboardPage === 'devices') {
      return '其他设备';
    }
    if (this.clipboardPage === 'device') {
      return this.selectedDevice ? this.selectedDevice.deviceName : '设备历史';
    }
    return '剪贴板';
  }

  private async refreshAllClipboard(): Promise<void> {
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
    void this.refreshAllClipboard();
  }

  private openDeviceClipboard(device: ClipboardDevice): void {
    this.selectedDevice = device;
    this.selectedDeviceItems = [];
    this.clipboardPage = 'device';
    void this.loadDeviceClipboard(device.networkId);
  }

  private async loadLocalClipboard(): Promise<void> {
    this.localClipboardItems = await ClipboardRepository.getLocalHistory();
  }

  private async loadDeviceClipboard(networkId: string): Promise<void> {
    const items: Array<ClipboardItem> = await ClipboardRepository.getDeviceHistory(networkId);
    this.selectedDeviceItems = items.slice();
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
