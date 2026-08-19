import { Want } from '@kit.AbilityKit';
import { InputMethodExtensionAbility } from '@kit.IMEKit';
import { keyboardController } from './model/KeyboardController';

export default class InputMethodService extends InputMethodExtensionAbility {
  onCreate(want: Want): void {
    console.info(`CrossDeviceIME input method created: ${want.abilityName}`);
    keyboardController.onCreate(this.context);
  }

  onDestroy(): void {
    keyboardController.onDestroy();
    console.info('CrossDeviceIME input method destroyed');
  }
}
