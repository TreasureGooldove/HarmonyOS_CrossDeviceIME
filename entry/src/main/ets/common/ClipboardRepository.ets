import { BusinessError, pasteboard } from '@kit.BasicServicesKit';

export interface ClipboardItem {
  id: string;
  text: string;
  source: string;
  remote: boolean;
  timestamp: number;
}

type RemoteUpdateListener = () => void;

class ClipboardRepositoryImpl {
  private systemPasteboard: pasteboard.SystemPasteboard = pasteboard.getSystemPasteboard();
  private remoteListeners: Array<RemoteUpdateListener> = [];
  private history: Array<ClipboardItem> = [];
  private lastError: string = '';

  private dispatchRemoteUpdate: RemoteUpdateListener = (): void => {
    this.remoteListeners.forEach((listener: RemoteUpdateListener): void => {
      listener();
    });
  };

  public subscribeRemoteUpdates(listener: RemoteUpdateListener): void {
    if (this.remoteListeners.length === 0) {
      try {
        this.systemPasteboard.onRemoteUpdate(this.dispatchRemoteUpdate);
      } catch (error) {
        const err = error as BusinessError;
        this.lastError = `跨设备监听不可用：${err.message}`;
      }
    }
    if (this.remoteListeners.indexOf(listener) === -1) {
      this.remoteListeners.push(listener);
    }
  }

  public unsubscribeRemoteUpdates(listener: RemoteUpdateListener): void {
    const index: number = this.remoteListeners.indexOf(listener);
    if (index >= 0) {
      this.remoteListeners.splice(index, 1);
    }
    if (this.remoteListeners.length === 0) {
      try {
        this.systemPasteboard.offRemoteUpdate(this.dispatchRemoteUpdate);
      } catch (error) {
        console.info(`Cross-device clipboard listener cleanup skipped: ${JSON.stringify(error)}`);
      }
    }
  }

  public async readLatest(remote: boolean): Promise<ClipboardItem | undefined> {
    try {
      const data: pasteboard.PasteData = await this.systemPasteboard.getData();
      data.pasteStart();
      const text: string = data.getPrimaryText() || '';
      data.pasteComplete();
      if (text.length === 0) {
        this.lastError = '剪贴板中没有可插入的文本';
        return undefined;
      }
      this.lastError = '';
      const item: ClipboardItem = {
        id: `${Date.now()}-${remote ? 'remote' : 'local'}`,
        text: text,
        source: remote ? '其他设备 · 系统跨设备剪贴板' : '当前设备 · 系统剪贴板',
        remote: remote,
        timestamp: Date.now()
      };
      this.remember(item);
      return item;
    } catch (error) {
      const err = error as BusinessError;
      this.lastError = err.code === 201
        ? '剪贴板访问被拒绝，请在输入法设置中开启完整体验模式'
        : `读取剪贴板失败：${err.message}`;
      console.error(`Failed to read clipboard. Code: ${err.code}, message: ${err.message}`);
      return undefined;
    }
  }

  public async writeText(text: string): Promise<boolean> {
    if (text.trim().length === 0) {
      this.lastError = '请输入要同步的文本';
      return false;
    }
    try {
      const data: pasteboard.PasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      const property: pasteboard.PasteDataProperty = data.getProperty();
      property.shareOption = pasteboard.ShareOption.LOCALDEVICE;
      data.setProperty(property);
      await this.systemPasteboard.setData(data);
      this.lastError = '';
      this.remember({
        id: `${Date.now()}-local`,
        text: text,
        source: '当前设备 · 已写入跨设备剪贴板',
        remote: false,
        timestamp: Date.now()
      });
      return true;
    } catch (error) {
      const err = error as BusinessError;
      this.lastError = `写入剪贴板失败：${err.message}`;
      console.error(`Failed to write clipboard. Code: ${err.code}, message: ${err.message}`);
      return false;
    }
  }

  public getHistory(): Array<ClipboardItem> {
    return this.history.slice();
  }

  public getLastError(): string {
    return this.lastError;
  }

  private remember(item: ClipboardItem): void {
    const existingIndex: number = this.history.findIndex((oldItem: ClipboardItem): boolean => {
      return oldItem.text === item.text && oldItem.remote === item.remote;
    });
    if (existingIndex >= 0) {
      this.history.splice(existingIndex, 1);
    }
    this.history.unshift(item);
    if (this.history.length > 20) {
      this.history.pop();
    }
  }
}

export const ClipboardRepository: ClipboardRepositoryImpl = new ClipboardRepositoryImpl();
