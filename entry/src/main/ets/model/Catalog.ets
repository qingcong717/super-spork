import {
  CommandType,
  DeviceKind,
  DeviceState,
  Environment,
  Metric,
  Operator,
  Rule,
  RuleAction,
  RuleCondition
} from './Models';

export const METRICS: Metric[] = [
  Metric.TEMPERATURE,
  Metric.HUMIDITY,
  Metric.LIGHT,
  Metric.OCCUPIED
];

export const OPERATORS: Operator[] = [
  Operator.GTE,
  Operator.LTE,
  Operator.GT,
  Operator.LT,
  Operator.EQ,
  Operator.NE
];

export const COMMANDS: CommandType[] = [
  CommandType.LIGHT_ON,
  CommandType.LIGHT_OFF,
  CommandType.AC_ON_24,
  CommandType.AC_ON_26,
  CommandType.AC_OFF,
  CommandType.FAN_ON_1,
  CommandType.FAN_ON_2,
  CommandType.FAN_OFF,
  CommandType.CURTAIN_OPEN,
  CommandType.CURTAIN_CLOSE
];

export const DEFAULT_LIGHT_BRIGHTNESS: number = 80;

export function metricLabel(metric: Metric): string {
  switch (metric) {
    case Metric.TEMPERATURE:
      return '温度';
    case Metric.HUMIDITY:
      return '湿度';
    case Metric.LIGHT:
      return '光照';
    case Metric.OCCUPIED:
      return '宿舍有人';
    default:
      return '未知条件';
  }
}

export function metricUnit(metric: Metric): string {
  switch (metric) {
    case Metric.TEMPERATURE:
      return '°C';
    case Metric.HUMIDITY:
      return '%';
    case Metric.LIGHT:
      return ' lux';
    default:
      return '';
  }
}

export function metricMin(metric: Metric): number {
  switch (metric) {
    case Metric.TEMPERATURE:
      return 16;
    case Metric.HUMIDITY:
      return 20;
    case Metric.LIGHT:
      return 0;
    default:
      return 0;
  }
}

export function metricMax(metric: Metric): number {
  switch (metric) {
    case Metric.TEMPERATURE:
      return 38;
    case Metric.HUMIDITY:
      return 90;
    case Metric.LIGHT:
      return 1000;
    default:
      return 1;
  }
}

export function metricStep(metric: Metric): number {
  switch (metric) {
    case Metric.TEMPERATURE:
      return 1;
    case Metric.HUMIDITY:
      return 1;
    case Metric.LIGHT:
      return 10;
    default:
      return 1;
  }
}

export function operatorLabel(operator: Operator): string {
  switch (operator) {
    case Operator.GTE:
      return '≥';
    case Operator.LTE:
      return '≤';
    case Operator.GT:
      return '>';
    case Operator.LT:
      return '<';
    case Operator.EQ:
      return '=';
    case Operator.NE:
      return '≠';
    default:
      return '?';
  }
}

export function metricValue(environment: Environment, metric: Metric): number {
  switch (metric) {
    case Metric.TEMPERATURE:
      return environment.temperature;
    case Metric.HUMIDITY:
      return environment.humidity;
    case Metric.LIGHT:
      return environment.light;
    case Metric.OCCUPIED:
      return environment.occupied ? 1 : 0;
    default:
      return 0;
  }
}

export function formatNumber(value: number): string {
  if (!Number.isFinite(value)) {
    return '–';
  }
  if (Math.abs(value - Math.round(value)) < 0.001) {
    return Math.round(value).toString();
  }
  return value.toFixed(1);
}

export function formatCondition(condition: RuleCondition): string {
  let valueText: string = formatNumber(condition.value);
  if (condition.metric === Metric.OCCUPIED) {
    valueText = condition.value === 1 ? '是' : (condition.value === 0 ? '否' : valueText);
  } else {
    valueText += metricUnit(condition.metric);
  }
  return `${metricLabel(condition.metric)} ${operatorLabel(condition.operator)} ${valueText}`;
}

export function describeConditions(conditions: RuleCondition[]): string {
  if (conditions.length === 0) {
    return '尚未设置条件';
  }
  const parts: string[] = [];
  for (let i = 0; i < conditions.length; i++) {
    parts.push(formatCondition(conditions[i]));
  }
  return parts.join(' 且 ');
}

export function commandDevice(command: CommandType): DeviceKind {
  switch (command) {
    case CommandType.LIGHT_ON:
    case CommandType.LIGHT_OFF:
      return DeviceKind.LIGHT;
    case CommandType.AC_ON_24:
    case CommandType.AC_ON_26:
    case CommandType.AC_OFF:
      return DeviceKind.AC;
    case CommandType.FAN_ON_1:
    case CommandType.FAN_ON_2:
    case CommandType.FAN_OFF:
      return DeviceKind.FAN;
    default:
      return DeviceKind.CURTAIN;
  }
}

export function commandLabel(command: CommandType): string {
  switch (command) {
    case CommandType.LIGHT_ON:
      return '主灯 · 开启';
    case CommandType.LIGHT_OFF:
      return '主灯 · 关闭';
    case CommandType.AC_ON_24:
      return '空调 · 24°C 制冷';
    case CommandType.AC_ON_26:
      return '空调 · 26°C 制冷';
    case CommandType.AC_OFF:
      return '空调 · 关闭';
    case CommandType.FAN_ON_1:
      return '排气扇 · 1 档';
    case CommandType.FAN_ON_2:
      return '排气扇 · 2 档';
    case CommandType.FAN_OFF:
      return '排气扇 · 关闭';
    case CommandType.CURTAIN_OPEN:
      return '窗帘 · 拉开';
    case CommandType.CURTAIN_CLOSE:
      return '窗帘 · 闭合';
    default:
      return '未知动作';
  }
}

export function deviceKindName(device: DeviceKind): string {
  switch (device) {
    case DeviceKind.LIGHT:
      return '主灯';
    case DeviceKind.AC:
      return '空调';
    case DeviceKind.FAN:
      return '排气扇';
    case DeviceKind.CURTAIN:
      return '窗帘';
    default:
      return '设备';
  }
}

/**
 * 判断命令是否是当前版本支持的合法命令，避免损坏的存档执行未知动作。
 */
export function isKnownCommand(command: CommandType): boolean {
  for (let i = 0; i < COMMANDS.length; i++) {
    if (COMMANDS[i] === command) {
      return true;
    }
  }
  return false;
}

export function applyCommand(devices: DeviceState, command: CommandType): void {
  switch (command) {
    case CommandType.LIGHT_ON:
      devices.lightOn = true;
      devices.lightBrightness = DEFAULT_LIGHT_BRIGHTNESS;
      break;
    case CommandType.LIGHT_OFF:
      devices.lightOn = false;
      break;
    case CommandType.AC_ON_24:
      devices.acOn = true;
      devices.acTarget = 24;
      break;
    case CommandType.AC_ON_26:
      devices.acOn = true;
      devices.acTarget = 26;
      break;
    case CommandType.AC_OFF:
      devices.acOn = false;
      break;
    case CommandType.FAN_ON_1:
      devices.fanOn = true;
      devices.fanSpeed = 1;
      break;
    case CommandType.FAN_ON_2:
      devices.fanOn = true;
      devices.fanSpeed = 2;
      break;
    case CommandType.FAN_OFF:
      devices.fanOn = false;
      break;
    case CommandType.CURTAIN_OPEN:
      devices.curtainOpen = true;
      break;
    case CommandType.CURTAIN_CLOSE:
      devices.curtainOpen = false;
      break;
    default:
      break;
  }
}

export function describeDeviceState(devices: DeviceState, device: DeviceKind): string {
  switch (device) {
    case DeviceKind.LIGHT:
      return devices.lightOn ? `已开启 · ${devices.lightBrightness}% 亮度` : '已关闭';
    case DeviceKind.AC:
      return devices.acOn ? `${devices.acTarget}°C 制冷` : '已关闭';
    case DeviceKind.FAN:
      return devices.fanOn ? `${devices.fanSpeed} 档送风` : '已关闭';
    case DeviceKind.CURTAIN:
      return devices.curtainOpen ? '已拉开' : '已闭合';
    default:
      return '未知状态';
  }
}

export function describeActions(actions: RuleAction[]): string {
  if (actions.length === 0) {
    return '尚未设置动作';
  }
  const parts: string[] = [];
  for (let i = 0; i < actions.length; i++) {
    parts.push(commandLabel(actions[i].command));
  }
  return parts.join('；');
}

export function describeEnvironment(environment: Environment): string {
  const occupancy: string = environment.occupied ? '有人在寝' : '宿舍无人';
  return `${environment.temperature}°C · 湿度 ${environment.humidity}% · 光照 ${environment.light} lux · ${occupancy}`;
}

export function describeScenarioEnv(environment: Environment): string {
  return `${environment.temperature}°C / ${environment.humidity}% / ${environment.light} lux`;
}

export function cloneDevices(devices: DeviceState): DeviceState {
  return {
    lightOn: devices.lightOn,
    lightBrightness: devices.lightBrightness,
    acOn: devices.acOn,
    acTarget: devices.acTarget,
    fanOn: devices.fanOn,
    fanSpeed: devices.fanSpeed,
    curtainOpen: devices.curtainOpen
  };
}

export function cloneEnvironment(environment: Environment): Environment {
  return {
    temperature: environment.temperature,
    humidity: environment.humidity,
    light: environment.light,
    occupied: environment.occupied
  };
}

export function cloneRule(rule: Rule): Rule {
  const conditions: RuleCondition[] = [];
  for (let i = 0; i < rule.conditions.length && i < 2; i++) {
    conditions.push({
      metric: rule.conditions[i].metric,
      operator: rule.conditions[i].operator,
      value: rule.conditions[i].value
    });
  }
  const actions: RuleAction[] = [];
  for (let i = 0; i < rule.actions.length && i < 2; i++) {
    actions.push({ command: rule.actions[i].command });
  }
  return {
    id: rule.id,
    name: rule.name,
    enabled: rule.enabled,
    priority: rule.priority,
    conditions: conditions,
    actions: actions
  };
}

export function lightLevel(devices: DeviceState): number {
  return devices.lightOn ? devices.lightBrightness : 0;
}

export function acLevel(devices: DeviceState): number {
  if (!devices.acOn) {
    return 0;
  }
  return devices.acTarget === 26 ? 0.55 : 1;
}

export function fanLevel(devices: DeviceState): number {
  if (!devices.fanOn) {
    return 0;
  }
  return devices.fanSpeed === 2 ? 1 : 0.55;
}

export function curtainLevel(devices: DeviceState): number {
  return devices.curtainOpen ? 1 : 0;
}

export function priorityTint(priority: number): string {
  switch (priority) {
    case 1:
      return '#C2410C';
    case 2:
      return '#0F766E';
    case 3:
      return '#1D4ED8';
    case 4:
      return '#6D28D9';
    default:
      return '#475569';
  }
}
