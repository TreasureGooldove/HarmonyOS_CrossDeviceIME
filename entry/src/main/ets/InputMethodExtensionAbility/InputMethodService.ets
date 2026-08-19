import { abilityAccessCtrl, Want } from '@kit.AbilityKit';
import { InputMethodExtensionAbility } from '@kit.IMEKit';
import { ClipboardRepository } from '../common/ClipboardRepository';
import { keyboardController } from './model/KeyboardController';

export default class InputMethodService extends InputMethodExtensionAbility {
  onCreate(want: Want): void {
    console.info(`CrossDeviceIME input method created: ${want.abilityName}`);
    void this.prepareClipboardAccess();
    keyboardController.onCreate(this.context);
  }

  private async prepareClipboardAccess(): Promise<void> {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      await atManager.requestPermissionsFromUser(this.context, [
        'ohos.permission.READ_PASTEBOARD',
        'ohos.permission.DISTRIBUTED_DATASYNC',
        'ohos.permission.GET_NETWORK_INFO'
      ]);
    } catch (error) {
      console.info(`Input method permission request unavailable: ${JSON.stringify(error)}`);
    }
    await ClipboardRepository.initialize(this.context, false);
  }

  onDestroy(): void {
    keyboardController.onDestroy();
    console.info('CrossDeviceIME input method destroyed');
  }
}
