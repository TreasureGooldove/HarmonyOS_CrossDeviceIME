import { BusinessError } from '@kit.BasicServicesKit';
import { InputMethodExtensionContext, inputMethodEngine } from '@kit.IMEKit';
import display from '@ohos.display';
import { ClipboardItem, ClipboardRepository } from '../../common/ClipboardRepository';

class KeyboardControllerImpl {
  private context: InputMethodExtensionContext | undefined;
  private inputMethodAbility: inputMethodEngine.InputMethodAbility | undefined;
  private panel: inputMethodEngine.Panel | undefined;
  private inputClient: inputMethodEngine.InputClient | undefined;

  private inputStartCallback = (
    keyboardController: inputMethodEngine.KeyboardController,
    client: inputMethodEngine.InputClient
  ): void => {
    this.inputClient = client;
    console.info(`CrossDeviceIME inputStart, controller=${JSON.stringify(keyboardController)}`);
  };

  private inputStopCallback = (): void => {
    this.inputClient = undefined;
  };

  public onCreate(context: InputMethodExtensionContext): void {
    this.context = context;
    this.inputMethodAbility = inputMethodEngine.getInputMethodAbility();
    this.inputMethodAbility.on('inputStart', this.inputStartCallback);
    this.inputMethodAbility.on('inputStop', this.inputStopCallback);
    this.createPanel();
  }

  public onDestroy(): void {
    if (this.inputMethodAbility) {
      this.inputMethodAbility.off('inputStart', this.inputStartCallback);
      this.inputMethodAbility.off('inputStop', this.inputStopCallback);
    }
    if (this.panel && this.inputMethodAbility) {
      this.inputMethodAbility.destroyPanel(this.panel).catch((error: BusinessError): void => {
        console.error(`Failed to destroy keyboard panel: ${error.message}`);
      });
    }
    this.panel = undefined;
    this.inputClient = undefined;
    this.inputMethodAbility = undefined;
    this.context = undefined;
  }

  public async insertText(text: string): Promise<boolean> {
    if (!this.inputClient) {
      return false;
    }
    try {
      return await this.inputClient.insertText(text);
    } catch (error) {
      const err = error as BusinessError;
      console.error(`Failed to insert text. Code: ${err.code}, message: ${err.message}`);
      return false;
    }
  }

  public async deleteBackward(): Promise<boolean> {
    if (!this.inputClient) {
      return false;
    }
    try {
      return await this.inputClient.deleteForward(1);
    } catch (error) {
      const err = error as BusinessError;
      console.error(`Failed to delete text. Code: ${err.code}, message: ${err.message}`);
      return false;
    }
  }

  public async insertRemoteClipboard(): Promise<ClipboardItem | undefined> {
    const item: ClipboardItem | undefined = await ClipboardRepository.readLatest(true);
    if (item) {
      await this.insertText(item.text);
    }
    return item;
  }

  private async createPanel(): Promise<void> {
    if (!this.context || !this.inputMethodAbility || this.panel) {
      return;
    }
    const panelInfo: inputMethodEngine.PanelInfo = {
      type: inputMethodEngine.PanelType.SOFT_KEYBOARD,
      flag: inputMethodEngine.PanelFlag.FLG_FIXED
    };
    try {
      const panel: inputMethodEngine.Panel = await this.inputMethodAbility.createPanel(this.context, panelInfo);
      this.panel = panel;
      const displayInfo: display.Display = display.getDefaultDisplaySync();
      const panelWidth: number = displayInfo.width;
      const panelHeight: number = Math.max(320, Math.min(520, Math.floor(displayInfo.height * 0.42)));
      await panel.resize(panelWidth, panelHeight);
      await panel.setUiContent('InputMethodExtensionAbility/pages/Keyboard');
    } catch (error) {
      const err = error as BusinessError;
      console.error(`Failed to create keyboard panel. Code: ${err.code}, message: ${err.message}`);
    }
  }
}

export const keyboardController: KeyboardControllerImpl = new KeyboardControllerImpl();
