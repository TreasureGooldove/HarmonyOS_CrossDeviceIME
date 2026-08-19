import { ClipboardItem, ClipboardRepository } from '../../common/ClipboardRepository';
import { keyboardController } from '../model/KeyboardController';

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
  @State statusText: string = '标准键盘';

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
    Column({ space: 4 }) {
      Row() {
        Text(this.isClipboardVisible ? '其他设备剪贴板' : 'CrossDeviceIME')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#E5E7EB')
          .layoutWeight(1)
        Button(this.isClipboardVisible ? '返回键盘' : '剪贴板')
          .height(30)
          .fontSize(12)
          .backgroundColor('#2D3A53')
          .fontColor('#E5E7EB')
          .onClick((): void => {
            this.isClipboardVisible = !this.isClipboardVisible;
            if (this.isClipboardVisible) {
              this.refreshClipboard(false);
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
    .backgroundColor('#172033')
  }

  @Builder
  private buildKeyboardPanel() {
    ForEach(LETTER_ROWS, (row: Array<KeyItem>): void => {
      Row({ space: 4 }) {
        ForEach(row, (item: KeyItem): void => {
          Button() {
            Text(item.action === 'text' && this.isShift ? item.label.toUpperCase() : item.label)
              .fontSize(item.action === 'text' ? 16 : 15)
              .fontColor('#172033')
              .fontWeight(FontWeight.Medium)
              .textAlign(TextAlign.Center)
              .width('100%')
              .height('100%')
          }
            .layoutWeight(1)
            .height(36)
            .backgroundColor(item.action === 'shift' && this.isShift ? '#A8C7FA' : '#F8FAFC')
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
          .fontColor('#E5E7EB')
          .fontWeight(FontWeight.Medium)
      }
        .width(52)
        .height(36)
        .backgroundColor('#2D3A53')
        .borderRadius(10)
      Button() {
        Text('空格')
          .fontSize(13)
          .fontColor('#172033')
          .fontWeight(FontWeight.Medium)
      }
        .layoutWeight(1)
        .height(36)
        .backgroundColor('#F8FAFC')
        .borderRadius(10)
        .onClick((): void => {
          keyboardController.insertText(' ');
        })
      Button() {
        Text('回车')
          .fontSize(13)
          .fontColor('#172033')
          .fontWeight(FontWeight.Medium)
      }
        .width(60)
        .height(36)
        .backgroundColor('#A8C7FA')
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
      Text('系统会把同一华为账号下任意设备的远端剪贴板变化推送到这里')
        .fontSize(12)
        .fontColor('#98A2B3')
        .width('100%')
        .lineHeight(18)

      if (this.clipboardItems.length === 0) {
        Column({ space: 8 }) {
          Text('暂无远端内容')
            .fontSize(16)
            .fontColor('#E5E7EB')
          Text(this.statusText)
            .fontSize(12)
            .fontColor('#98A2B3')
            .textAlign(TextAlign.Center)
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 8 }) {
            ForEach(this.clipboardItems, (item: ClipboardItem): void => {
              Button() {
                Column({ space: 4 }) {
                  Text(item.remote ? '其他设备' : '当前设备')
                    .fontSize(11)
                    .fontColor(item.remote ? '#2563EB' : '#667085')
                    .width('100%')
                  Text(item.text)
                    .fontSize(15)
                    .fontColor('#172033')
                    .width('100%')
                    .maxLines(2)
                }
                .alignItems(HorizontalAlign.Start)
                .width('100%')
              }
              .width('100%')
              .height(70)
              .backgroundColor('#F8FAFC')
              .borderRadius(12)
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

      Text('点击内容即可插入当前输入框')
        .fontSize(11)
        .fontColor('#98A2B3')
        .width('100%')
        .textAlign(TextAlign.Center)
    }
    .layoutWeight(1)
    .width('100%')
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
  }

  private async useClipboardItem(item: ClipboardItem): Promise<void> {
    const success: boolean = await keyboardController.insertText(item.text);
    this.statusText = success ? '已插入文本' : '当前没有可用的输入框';
    this.isClipboardVisible = false;
  }
}
