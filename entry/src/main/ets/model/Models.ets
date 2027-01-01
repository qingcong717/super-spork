export const STATE_VERSION: number = 1;
export const MAX_HISTORY: number = 20;
export const MAX_CONDITIONS: number = 2;
export const MAX_ACTIONS: number = 2;

/**
 * 可控制的设备种类。Mock 设备只保存业务状态，不连接真实硬件。
 */
export enum DeviceKind {
  LIGHT = 'LIGHT',
  AC = 'AC',
  FAN = 'FAN',
  CURTAIN = 'CURTAIN'
}

/**
 * Mock 环境里可调整的输入项。
 */
export enum Metric {
  TEMPERATURE = 'temperature',
  HUMIDITY = 'humidity',
  LIGHT = 'light',
  OCCUPIED = 'occupied'
}

export enum Operator {
  GTE = '>=',
  LTE = '<=',
  GT = '>',
  LT = '<',
  EQ = '==',
  NE = '!='
}

/**
 * 设备动作是有限的命令集合。有限命令便于规则编辑器和单元测试保持同一语义。
 */
export enum CommandType {
  LIGHT_ON = 'LIGHT_ON',
  LIGHT_OFF = 'LIGHT_OFF',
  AC_ON_24 = 'AC_ON_24',
  AC_ON_26 = 'AC_ON_26',
  AC_OFF = 'AC_OFF',
  FAN_ON_1 = 'FAN_ON_1',
  FAN_ON_2 = 'FAN_ON_2',
  FAN_OFF = 'FAN_OFF',
  CURTAIN_OPEN = 'CURTAIN_OPEN',
  CURTAIN_CLOSE = 'CURTAIN_CLOSE'
}

export interface RuleCondition {
  metric: Metric;
  operator: Operator;
  value: number;
}

export interface RuleAction {
  command: CommandType;
}

export interface Rule {
  id: string;
  name: string;
  enabled: boolean;
  priority: number;
  conditions: RuleCondition[];
  actions: RuleAction[];
}

export interface Environment {
  temperature: number;
  humidity: number;
  light: number;
  occupied: boolean;
}

export interface DeviceState {
  lightOn: boolean;
  lightBrightness: number;
  acOn: boolean;
  acTarget: number;
  fanOn: boolean;
  fanSpeed: number;
  curtainOpen: boolean;
}

/**
 * 一次动作的审计记录。before / after 使用面向用户的文本，UI 可以直接展示。
 */
export interface ActionOutcome {
  command: CommandType;
  device: DeviceKind;
  deviceName: string;
  before: string;
  after: string;
  applied: boolean;
  changed: boolean;
  blockedByRuleId: string;
  blockedByRuleName: string;
}

/**
 * 一条规则在一次演练中的记录。未触发的规则也会入日志，matched=false。
 */
export interface RuleStep {
  order: number;
  ruleId: string;
  ruleName: string;
  priority: number;
  conditionText: string;
  matched: boolean;
  actions: ActionOutcome[];
  conflictCount: number;
}

export interface RunRecord {
  id: string;
  timestamp: number;
  timeLabel: string;
  scenarioName: string;
  environment: Environment;
  steps: RuleStep[];
  finalDevices: DeviceState;
  triggeredCount: number;
  conflictCount: number;
  changedCount: number;
}

export interface Scenario {
  id: string;
  name: string;
  tag: string;
  description: string;
  env: Environment;
  accent: string;
}

export interface PersistedState {
  version: number;
  environment: Environment;
  devices: DeviceState;
  rules: Rule[];
  history: RunRecord[];
  activeScenario: string;
}
