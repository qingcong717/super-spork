import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { PersistedState } from './Models';
import { encodePersistedState } from './StateCodec';

const STORE_NAME: string = 'linklab_preferences';
const STATE_KEY: string = 'linklab_state_v1';

/**
 * Preferences 只承担一个 JSON 文档的存取；业务数据、规则、设备和日志均由上层统一建模。
 */
export class StorageService {
  private store?: preferences.Preferences;

  async open(context: common.UIAbilityContext): Promise<void> {
    if (this.store !== undefined) {
      return;
    }
    this.store = await preferences.getPreferences(context, { name: STORE_NAME });
  }

  async readRaw(): Promise<string> {
    const store = this.store;
    if (store === undefined) {
      return '';
    }
    const value = await store.get(STATE_KEY, '');
    return typeof value === 'string' ? value : '';
  }

  async writeState(state: PersistedState): Promise<void> {
    const store = this.store;
    if (store === undefined) {
      throw new Error('Preferences 尚未初始化');
    }
    await store.put(STATE_KEY, encodePersistedState(state));
    await store.flush();
  }
}
