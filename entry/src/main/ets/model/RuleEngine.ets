import {
  ActionOutcome,
  DeviceKind,
  DeviceState,
  Environment,
  Metric,
  Operator,
  Rule,
  RuleAction,
  RuleCondition,
  RuleStep,
  RunRecord
} from './Models';
import {
  applyCommand,
  cloneDevices,
  cloneEnvironment,
  commandDevice,
  describeConditions,
  describeDeviceState,
  deviceKindName,
  formatNumber,
  isKnownCommand,
  metricMax,
  metricMin,
  metricValue
} from './Catalog';

let runSequence: number = 0;

export class RuleEngine {
  /**
   * 排序即执行顺序：priority 数值越小优先级越高；同优先级按规则编号升序。
   */
  static sortRules(rules: Rule[]): Rule[] {
    const sorted: Rule[] = rules.slice();
    sorted.sort((left: Rule, right: Rule): number => {
      if (left.priority !== right.priority) {
        return left.priority - right.priority;
      }
      if (left.id < right.id) {
        return -1;
      }
      if (left.id > right.id) {
        return 1;
      }
      return 0;
    });
    return sorted;
  }

  static isKnownMetric(metric: Metric): boolean {
    return metric === Metric.TEMPERATURE || metric === Metric.HUMIDITY ||
      metric === Metric.LIGHT || metric === Metric.OCCUPIED;
  }

  static isKnownOperator(operator: Operator): boolean {
    return operator === Operator.GTE || operator === Operator.LTE ||
      operator === Operator.GT || operator === Operator.LT ||
      operator === Operator.EQ || operator === Operator.NE;
  }

  static evaluateCondition(condition: RuleCondition, environment: Environment): boolean {
    if (!RuleEngine.isKnownMetric(condition.metric) || !RuleEngine.isKnownOperator(condition.operator)) {
      return false;
    }
    const actual: number = metricValue(environment, condition.metric);
    const expected: number = condition.value;
    switch (condition.operator) {
      case Operator.GTE:
        return actual >= expected;
      case Operator.LTE:
        return actual <= expected;
      case Operator.GT:
        return actual > expected;
      case Operator.LT:
        return actual < expected;
      case Operator.EQ:
        return actual === expected;
      case Operator.NE:
        return actual !== expected;
      default:
        return false;
    }
  }

  static evaluateRule(rule: Rule, environment: Environment): boolean {
    if (rule.conditions.length === 0) {
      return false;
    }
    for (let i = 0; i < rule.conditions.length; i++) {
      if (!RuleEngine.evaluateCondition(rule.conditions[i], environment)) {
        return false;
      }
    }
    return true;
  }

  static validateRule(rule: Rule): string {
    if (rule.name.trim().length === 0) {
      return '请填写规则名称';
    }
    if (rule.name.trim().length > 24) {
      return '规则名称不能超过 24 个字';
    }
    if (!Number.isInteger(rule.priority) || rule.priority < 1 || rule.priority > 5) {
      return '优先级必须是 1–5 的整数';
    }
    if (rule.conditions.length < 1) {
      return '至少设置一个触发条件';
    }
    if (rule.conditions.length > 2) {
      return '最多设置两个触发条件';
    }
    for (let i = 0; i < rule.conditions.length; i++) {
      const condition: RuleCondition = rule.conditions[i];
      if (!RuleEngine.isKnownMetric(condition.metric)) {
        return '存在无法识别的条件类型';
      }
      if (!RuleEngine.isKnownOperator(condition.operator)) {
        return '存在无法识别的比较关系';
      }
      if (!Number.isFinite(condition.value)) {
        return '阈值必须是有效数字';
      }
      if (condition.metric === Metric.OCCUPIED) {
        if (condition.value !== 0 && condition.value !== 1) {
          return '宿舍有人条件只能填 1（是）或 0（否）';
        }
      } else if (condition.value < metricMin(condition.metric) ||
        condition.value > metricMax(condition.metric)) {
        return `${metricNameForError(condition.metric)}阈值需在 ` +
          `${formatNumber(metricMin(condition.metric))}–${formatNumber(metricMax(condition.metric))} 之间`;
      }
    }
    if (rule.actions.length < 1) {
      return '至少设置一个设备动作';
    }
    if (rule.actions.length > 2) {
      return '最多设置两个设备动作';
    }
    for (let i = 0; i < rule.actions.length; i++) {
      if (!isKnownCommand(rule.actions[i].command)) {
        return '存在无法识别的设备动作';
      }
    }
    return '';
  }

  /**
   * 运行一次完整演练。
   *
   * 冲突规则：
   * 1. 按 priority 升序执行，同优先级按规则编号升序；
   * 2. 一台设备第一次被某条触发规则写入后，由该规则锁定；
   * 3. 后续低优先级规则对同一设备的动作不再写入，记录为 conflict 并跳过。
   */
  static run(rules: Rule[], environment: Environment, devices: DeviceState,
    scenarioName: string, now: Date): RunRecord {
    const working: DeviceState = cloneDevices(devices);
    const sortedRules: Rule[] = RuleEngine.sortRules(rules.filter((rule: Rule): boolean => rule.enabled));
    const owners: Map<DeviceKind, string> = new Map<DeviceKind, string>();
    const ownerNames: Map<DeviceKind, string> = new Map<DeviceKind, string>();
    const steps: RuleStep[] = [];
    let triggeredCount: number = 0;
    let conflictCount: number = 0;
    let changedCount: number = 0;

    for (let i = 0; i < sortedRules.length; i++) {
      const rule: Rule = sortedRules[i];
      const matched: boolean = RuleEngine.evaluateRule(rule, environment);
      if (matched) {
        triggeredCount++;
      }
      const step: RuleStep = {
        order: matched ? triggeredCount : 0,
        ruleId: rule.id,
        ruleName: rule.name,
        priority: rule.priority,
        conditionText: describeConditions(rule.conditions),
        matched: matched,
        actions: [],
        conflictCount: 0
      };

      if (matched) {
        for (let actionIndex = 0; actionIndex < rule.actions.length; actionIndex++) {
          const action: RuleAction = rule.actions[actionIndex];
          const device: DeviceKind = commandDevice(action.command);
          const before: string = describeDeviceState(working, device);
          const ownerId: string | undefined = owners.get(device);

          if (ownerId !== undefined && ownerId !== rule.id) {
            const ownerName: string | undefined = ownerNames.get(device);
            const blocked: ActionOutcome = {
              command: action.command,
              device: device,
              deviceName: deviceKindName(device),
              before: before,
              after: before,
              applied: false,
              changed: false,
              blockedByRuleId: ownerId,
              blockedByRuleName: ownerName === undefined ? '更高优先级规则' : ownerName
            };
            step.actions.push(blocked);
            step.conflictCount++;
            conflictCount++;
            continue;
          }

          if (ownerId === undefined) {
            owners.set(device, rule.id);
            ownerNames.set(device, rule.name);
          }
          const isKnown: boolean = isKnownCommand(action.command);
          if (isKnown) {
            applyCommand(working, action.command);
          }
          const after: string = describeDeviceState(working, device);
          const changed: boolean = before !== after;
          if (changed) {
            changedCount++;
          }
          const outcome: ActionOutcome = {
            command: action.command,
            device: device,
            deviceName: deviceKindName(device),
            before: before,
            after: after,
            applied: isKnown,
            changed: changed,
            blockedByRuleId: '',
            blockedByRuleName: ''
          };
          step.actions.push(outcome);
        }
      }
      steps.push(step);
    }

    const timestamp: number = now.getTime();
    runSequence++;
    const record: RunRecord = {
      id: `run-${timestamp}-${runSequence}`,
      timestamp: timestamp,
      timeLabel: formatRunTime(now),
      scenarioName: scenarioName.trim().length === 0 ? '自定义环境' : scenarioName,
      environment: cloneEnvironment(environment),
      steps: steps,
      finalDevices: cloneDevices(working),
      triggeredCount: triggeredCount,
      conflictCount: conflictCount,
      changedCount: changedCount
    };
    return record;
  }
}

function metricNameForError(metric: Metric): string {
  switch (metric) {
    case Metric.TEMPERATURE:
      return '温度';
    case Metric.HUMIDITY:
      return '湿度';
    case Metric.LIGHT:
      return '光照';
    default:
      return '条件';
  }
}

export function formatRunTime(date: Date): string {
  const month: number = date.getMonth() + 1;
  const day: number = date.getDate();
  const hour: string = pad2(date.getHours());
  const minute: string = pad2(date.getMinutes());
  return `${month}月${day}日 ${hour}:${minute}`;
}

function pad2(value: number): string {
  return value < 10 ? `0${value}` : value.toString();
}

export function countEnabledRules(rules: Rule[]): number {
  let count: number = 0;
  for (let i = 0; i < rules.length; i++) {
    if (rules[i].enabled) {
      count++;
    }
  }
  return count;
}

