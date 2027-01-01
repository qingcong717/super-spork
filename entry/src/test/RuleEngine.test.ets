import { describe, it, expect } from '@ohos/hypium';
import {
  CommandType,
  DeviceState,
  Environment,
  Metric,
  Operator,
  Rule,
  RuleAction,
  RuleCondition
} from '../main/ets/model/Models';
import {
  createDefaultDevices,
  createDefaultPersistedState,
  createDefaultRules
} from '../main/ets/model/Defaults';
import { RuleEngine } from '../main/ets/model/RuleEngine';
import {
  decodePersistedState,
  encodePersistedState,
  normalizeEnvironment
} from '../main/ets/model/StateCodec';

function env(temperature: number, humidity: number, light: number, occupied: boolean): Environment {
  return {
    temperature: temperature,
    humidity: humidity,
    light: light,
    occupied: occupied
  };
}

function offDevices(): DeviceState {
  return createDefaultDevices();
}

function fixedDate(): Date {
  return new Date(2026, 11, 24, 20, 30, 0);
}

function ruleById(rules: Rule[], id: string): Rule {
  for (let i = 0; i < rules.length; i++) {
    if (rules[i].id === id) {
      return rules[i];
    }
  }
  return rules[0];
}

function condition(metric: Metric, operator: Operator, value: number): RuleCondition {
  return {
    metric: metric,
    operator: operator,
    value: value
  };
}

function action(command: CommandType): RuleAction {
  return { command: command };
}

function makeRule(id: string, priority: number, metric: Metric, operator: Operator,
  value: number, command: CommandType): Rule {
  return {
    id: id,
    name: `测试规则${id}`,
    enabled: true,
    priority: priority,
    conditions: [condition(metric, operator, value)],
    actions: [action(command)]
  };
}

export default function ruleEngineTest() {
  describe('栖居智联规则引擎单元测试', () => {

    it('N01 默认夏夜场景：命中3条规则，2项低优先级动作被冲突跳过', 0, () => {
      const run = RuleEngine.run(
        createDefaultRules(),
        env(30, 78, 60, true),
        offDevices(),
        '夏夜回寝',
        fixedDate()
      );
      expect(run.triggeredCount).assertEqual(3);
      expect(run.conflictCount).assertEqual(2);
      expect(run.changedCount).assertEqual(3);
      expect(run.steps.length).assertEqual(5);
      const triggeredIds: string[] = [];
      for (let i = 0; i < run.steps.length; i++) {
        if (run.steps[i].matched) {
          triggeredIds.push(run.steps[i].ruleId);
        }
      }
      expect(triggeredIds.join(',')).assertEqual('R1,R2,R4');
      expect(run.finalDevices.lightOn).assertEqual(true);
      expect(run.finalDevices.acOn).assertEqual(true);
      expect(run.finalDevices.acTarget).assertEqual(24);
      expect(run.finalDevices.fanOn).assertEqual(true);
      expect(run.finalDevices.fanSpeed).assertEqual(2);
      // R4 的两项动作都应被 R1 锁定并标记为冲突
      expect(run.steps[3].ruleId).assertEqual('R4');
      expect(run.steps[3].actions[0].applied).assertEqual(false);
      expect(run.steps[3].actions[0].blockedByRuleId).assertEqual('R1');
      expect(run.steps[3].actions[1].applied).assertEqual(false);
      expect(run.steps[3].conflictCount).assertEqual(2);
    });

    it('N02 双条件AND：温度和湿度都满足时触发降温动作', 0, () => {
      const rules: Rule[] = [ruleById(createDefaultRules(), 'R1')];
      const run = RuleEngine.run(rules, env(30, 70, 100, true), offDevices(), '双条件命中', fixedDate());
      expect(run.triggeredCount).assertEqual(1);
      expect(run.steps[0].matched).assertEqual(true);
      expect(run.steps[0].order).assertEqual(1);
      expect(run.finalDevices.acOn).assertEqual(true);
      expect(run.finalDevices.acTarget).assertEqual(24);
      expect(run.finalDevices.fanSpeed).assertEqual(2);
    });

    it('N03 双条件AND：只满足温度、不满足湿度时不触发', 0, () => {
      const rules: Rule[] = [ruleById(createDefaultRules(), 'R1')];
      const run = RuleEngine.run(rules, env(30, 59, 100, true), offDevices(), '单条件不满足', fixedDate());
      expect(run.triggeredCount).assertEqual(0);
      expect(run.steps[0].matched).assertEqual(false);
      expect(run.finalDevices.acOn).assertEqual(false);
      expect(run.finalDevices.fanOn).assertEqual(false);
    });

    it('N04 停用规则不参与演练，不执行也不计入顺位', 0, () => {
      const rule: Rule = ruleById(createDefaultRules(), 'R1');
      rule.enabled = false;
      const run = RuleEngine.run([rule], env(30, 70, 100, true), offDevices(), '停用规则', fixedDate());
      expect(run.triggeredCount).assertEqual(0);
      expect(run.steps.length).assertEqual(0);
      expect(run.finalDevices.acOn).assertEqual(false);
    });

    it('N05 冲突处理：R1优先级更高，锁定空调和风扇，R4动作被跳过', 0, () => {
      const defaults: Rule[] = createDefaultRules();
      // 故意逆序传入：引擎必须自己按 priority 排序
      const rules: Rule[] = [ruleById(defaults, 'R4'), ruleById(defaults, 'R1')];
      const run = RuleEngine.run(rules, env(30, 80, 100, true), offDevices(), '冲突测试', fixedDate());
      expect(run.steps[0].ruleId).assertEqual('R1');
      expect(run.steps[1].ruleId).assertEqual('R4');
      expect(run.conflictCount).assertEqual(2);
      expect(run.finalDevices.acTarget).assertEqual(24);
      expect(run.finalDevices.fanSpeed).assertEqual(2);
      expect(run.steps[1].actions[0].blockedByRuleName).assertEqual('闷热双控降温');
    });

    it('N06 同优先级按规则编号升序，先执行的高优先级规则保持设备控制权', 0, () => {
      const ruleB: Rule = makeRule('B', 2, Metric.TEMPERATURE, Operator.GTE, 20, CommandType.AC_ON_26);
      const ruleA: Rule = makeRule('A', 2, Metric.TEMPERATURE, Operator.GTE, 20, CommandType.AC_ON_24);
      const run = RuleEngine.run([ruleB, ruleA], env(25, 50, 100, true), offDevices(), '同优先级', fixedDate());
      expect(run.steps[0].ruleId).assertEqual('A');
      expect(run.finalDevices.acTarget).assertEqual(24);
      expect(run.steps[1].ruleId).assertEqual('B');
      expect(run.steps[1].actions[0].applied).assertEqual(false);
      expect(run.conflictCount).assertEqual(1);
    });

    it('N07 没有规则命中时设备保持不变，日志仍保留每条规则的评估', 0, () => {
      const run = RuleEngine.run(
        createDefaultRules(),
        env(22, 40, 200, true),
        offDevices(),
        '完全未命中',
        fixedDate()
      );
      expect(run.triggeredCount).assertEqual(0);
      expect(run.steps.length).assertEqual(5);
      expect(run.conflictCount).assertEqual(0);
      expect(run.changedCount).assertEqual(0);
      for (let i = 0; i < run.steps.length; i++) {
        expect(run.steps[i].matched).assertEqual(false);
      }
      expect(run.finalDevices.acOn).assertEqual(false);
      expect(run.finalDevices.lightOn).assertEqual(false);
      expect(run.finalDevices.curtainOpen).assertEqual(true);
    });

    it('B01 阈值边界：温度等于28、湿度等于60时 >= 条件应触发', 0, () => {
      const rules: Rule[] = [ruleById(createDefaultRules(), 'R1')];
      const run = RuleEngine.run(rules, env(28, 60, 100, true), offDevices(), '阈值相等', fixedDate());
      expect(run.triggeredCount).assertEqual(1);
      expect(run.steps[0].matched).assertEqual(true);
    });

    it('B02 阈值边界：温度低于阈值1度时不触发', 0, () => {
      const rules: Rule[] = [ruleById(createDefaultRules(), 'R1')];
      const run = RuleEngine.run(rules, env(27, 60, 100, true), offDevices(), '阈值以下', fixedDate());
      expect(run.triggeredCount).assertEqual(0);
      expect(run.steps[0].matched).assertEqual(false);
    });

    it('B03 边界值：光照为0且有人在寝时补光，无人时不补光', 0, () => {
      const rules: Rule[] = [ruleById(createDefaultRules(), 'R2')];
      const occupied = RuleEngine.run(rules, env(24, 50, 0, true), offDevices(), '全黑有人', fixedDate());
      expect(occupied.triggeredCount).assertEqual(1);
      expect(occupied.finalDevices.lightOn).assertEqual(true);
      const empty = RuleEngine.run(rules, env(24, 50, 0, false), offDevices(), '全黑无人', fixedDate());
      expect(empty.triggeredCount).assertEqual(0);
      expect(empty.finalDevices.lightOn).assertEqual(false);
    });

    it('B04 环境越界值会被归一到可调范围', 0, () => {
      const high = normalizeEnvironment(env(50, 5, -10, true));
      expect(high.temperature).assertEqual(38);
      expect(high.humidity).assertEqual(20);
      expect(high.light).assertEqual(0);
      const low = normalizeEnvironment(env(10, 95, 2000, false));
      expect(low.temperature).assertEqual(16);
      expect(low.humidity).assertEqual(90);
      expect(low.light).assertEqual(1000);
    });

    it('B05 极端环境：38度、90%湿度同时命中高温与高湿规则，冲突仍由R1裁定', 0, () => {
      const run = RuleEngine.run(
        createDefaultRules(),
        env(38, 90, 1000, true),
        offDevices(),
        '极端环境',
        fixedDate()
      );
      // R1 命中；R3 命中（光照≥600）；R4 命中但与 R1 冲突；R2/R5 不命中
      expect(run.triggeredCount).assertEqual(3);
      expect(run.finalDevices.acTarget).assertEqual(24);
      expect(run.finalDevices.fanSpeed).assertEqual(2);
      expect(run.finalDevices.curtainOpen).assertEqual(false);
      expect(run.conflictCount).assertEqual(2);
    });

    it('E01 异常输入：空规则名称无法通过校验', 0, () => {
      const rule: Rule = makeRule('E1', 1, Metric.TEMPERATURE, Operator.GTE, 28, CommandType.AC_ON_24);
      rule.name = '   ';
      expect(RuleEngine.validateRule(rule)).assertContain('名称');
    });

    it('E02 异常输入：温度阈值超出16到38范围被拒绝', 0, () => {
      const rule: Rule = makeRule('E2', 1, Metric.TEMPERATURE, Operator.GTE, 39, CommandType.AC_ON_24);
      expect(RuleEngine.validateRule(rule)).assertContain('阈值');
      expect(RuleEngine.validateRule(rule)).assertContain('16–38');
    });

    it('E03 异常输入：有人条件填2被拒绝，只接受1或0', 0, () => {
      const rule: Rule = makeRule('E3', 1, Metric.OCCUPIED, Operator.EQ, 2, CommandType.LIGHT_ON);
      const message: string = RuleEngine.validateRule(rule);
      expect(message).assertContain('1');
      expect(message).assertContain('0');
    });

    it('E04 异常输入：没有条件或没有动作的规则均被校验拒绝', 0, () => {
      const noCondition: Rule = makeRule('E4', 1, Metric.LIGHT, Operator.GTE, 0, CommandType.CURTAIN_OPEN);
      noCondition.conditions = [];
      expect(RuleEngine.validateRule(noCondition)).assertContain('至少设置一个触发条件');
      const noAction: Rule = makeRule('E5', 1, Metric.LIGHT, Operator.GTE, 0, CommandType.CURTAIN_OPEN);
      noAction.actions = [];
      expect(RuleEngine.validateRule(noAction)).assertContain('至少设置一个设备动作');
    });

    it('E05 异常数据：空条件规则进入引擎不会崩溃，也不会命中', 0, () => {
      const broken: Rule = makeRule('E6', 1, Metric.LIGHT, Operator.GTE, 0, CommandType.LIGHT_ON);
      broken.conditions = [];
      const run = RuleEngine.run([broken], env(25, 50, 100, true), offDevices(), '损坏规则', fixedDate());
      expect(run.triggeredCount).assertEqual(0);
      expect(run.steps.length).assertEqual(1);
      expect(run.steps[0].matched).assertEqual(false);
      expect(run.finalDevices.lightOn).assertEqual(false);
    });

    it('E06 异常输入：损坏的JSON存档返回null', 0, () => {
      expect(decodePersistedState('{"version":1,') === null).assertEqual(true);
      expect(decodePersistedState('') === null).assertEqual(true);
      expect(decodePersistedState('not json') === null).assertEqual(true);
    });

    it('E07 异常输入：版本不匹配的存档返回null', 0, () => {
      const state = createDefaultPersistedState();
      state.version = 99;
      expect(decodePersistedState(encodePersistedState(state)) === null).assertEqual(true);
    });

    it('E08 异常输入：缺少rules字段的存档返回null', 0, () => {
      const malformed: string =
        '{"version":1,"environment":{"temperature":25,"humidity":50,"light":100,"occupied":true},' +
          '"devices":{"lightOn":false,"lightBrightness":80,"acOn":false,"acTarget":24,' +
          '"fanOn":false,"fanSpeed":1,"curtainOpen":true},"history":[],"activeScenario":"x"}';
      expect(decodePersistedState(malformed) === null).assertEqual(true);
    });

    it('P01 持久化回环：规则启停、设备、环境和演练记录可完整编码再解码', 0, () => {
      const state = createDefaultPersistedState();
      const run = RuleEngine.run(
        createDefaultRules(),
        env(30, 78, 60, true),
        offDevices(),
        '夏夜回寝',
        fixedDate()
      );
      state.devices = run.finalDevices;
      state.history = [run];
      state.rules[0].enabled = false;
      state.activeScenario = '夏夜回寝';
      const decoded = decodePersistedState(encodePersistedState(state));
      expect(decoded !== null).assertEqual(true);
      if (decoded !== null) {
        expect(decoded.rules.length).assertEqual(5);
        expect(decoded.rules[0].enabled).assertEqual(false);
        expect(decoded.history.length).assertEqual(1);
        expect(decoded.history[0].steps.length).assertEqual(5);
        expect(decoded.devices.acOn).assertEqual(true);
        expect(decoded.devices.acTarget).assertEqual(24);
        expect(decoded.activeScenario).assertEqual('夏夜回寝');
      }
    });
  });
}
