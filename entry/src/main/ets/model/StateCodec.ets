import {
  DeviceState,
  Environment,
  MAX_HISTORY,
  PersistedState,
  STATE_VERSION
} from './Models';
import { DEFAULT_LIGHT_BRIGHTNESS } from './Catalog';

function clamp(value: number, minimum: number, maximum: number): number {
  if (!Number.isFinite(value)) {
    return minimum;
  }
  if (value < minimum) {
    return minimum;
  }
  if (value > maximum) {
    return maximum;
  }
  return value;
}

/**
 * 将环境数据限制在 Mock 面板允许的范围内，保证恢复后的界面与滑块一致。
 */
export function normalizeEnvironment(environment: Environment): Environment {
  return {
    temperature: clamp(Math.round(environment.temperature), 16, 38),
    humidity: clamp(Math.round(environment.humidity), 20, 90),
    light: clamp(Math.round(environment.light), 0, 1000),
    occupied: environment.occupied === true
  };
}

export function normalizeDeviceState(devices: DeviceState): DeviceState {
  const target: number = devices.acTarget === 26 ? 26 : 24;
  const speed: number = devices.fanSpeed === 2 ? 2 : 1;
  const brightness: number = clamp(Math.round(devices.lightBrightness), 1, 100);
  return {
    lightOn: devices.lightOn === true,
    lightBrightness: Number.isFinite(devices.lightBrightness) ? brightness : DEFAULT_LIGHT_BRIGHTNESS,
    acOn: devices.acOn === true,
    acTarget: target,
    fanOn: devices.fanOn === true,
    fanSpeed: speed,
    curtainOpen: devices.curtainOpen === true
  };
}

/**
 * 持久化格式只负责序列化一个带版本号的 JSON 字符串。
 */
export function encodePersistedState(state: PersistedState): string {
  return JSON.stringify(state);
}

/**
 * 反序列化。空字符串、损坏 JSON、版本不匹配或结构缺失都返回 null，
 * 由调用方决定是否恢复默认演示数据。
 */
export function decodePersistedState(raw: string): PersistedState | null {
  if (raw === undefined || raw === null || raw.trim().length === 0) {
    return null;
  }
  try {
    const parsed: PersistedState = JSON.parse(raw) as PersistedState;
    if (parsed.version !== STATE_VERSION) {
      return null;
    }
    if (parsed.environment === undefined || parsed.environment === null) {
      return null;
    }
    if (parsed.devices === undefined || parsed.devices === null) {
      return null;
    }
    if (!Array.isArray(parsed.rules) || !Array.isArray(parsed.history)) {
      return null;
    }
    const history = parsed.history.slice(0, MAX_HISTORY);
    return {
      version: STATE_VERSION,
      environment: normalizeEnvironment(parsed.environment),
      devices: normalizeDeviceState(parsed.devices),
      rules: parsed.rules,
      history: history,
      activeScenario: typeof parsed.activeScenario === 'string' && parsed.activeScenario.length > 0
        ? parsed.activeScenario : '自定义环境'
    };
  } catch (error) {
    return null;
  }
}
