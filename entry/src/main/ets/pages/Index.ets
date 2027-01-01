import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import {
  ActionOutcome,
  DeviceState,
  Environment,
  MAX_HISTORY,
  PersistedState,
  Rule,
  RuleStep,
  RunRecord,
  Scenario,
  STATE_VERSION
} from '../model/Models';
import {
  acLevel,
  cloneDevices,
  cloneEnvironment,
  cloneRule,
  commandLabel,
  curtainLevel,
  describeActions,
  describeConditions,
  describeEnvironment,
  describeScenarioEnv,
  fanLevel,
  lightLevel,
  priorityTint
} from '../model/Catalog';
import {
  createDefaultDevices,
  createDefaultEnvironment,
  createDefaultPersistedState,
  createDefaultRules,
  createDefaultScenarios,
  nextRuleId
} from '../model/Defaults';
import { countEnabledRules, RuleEngine } from '../model/RuleEngine';
import { decodePersistedState } from '../model/StateCodec';
import { StorageService } from '../model/StorageService';
import { DeviceTile } from '../components/DeviceTile';
import { EnvSlider } from '../components/EnvSlider';
import { RuleEditor } from '../components/RuleEditor';

const PLACEHOLDER_RULE: Rule = {
  id: '',
  name: '',
  enabled: true,
  priority: 1,
  conditions: [],
  actions: []
};

@Entry
@Component
struct Index {
  @State loading: boolean = true;
  @State activeTab: number = 0;
  @State environment: Environment = createDefaultEnvironment();
  @State devices: DeviceState = createDefaultDevices();
  @State rules: Rule[] = createDefaultRules();
  @State history: RunRecord[] = [];
  @State activeScenario: string = '夏夜回寝';
  @State detailIndex: number = 0;
  @State showEditor: boolean = false;
  @State editorRule: Rule = PLACEHOLDER_RULE;
  @State editorRuleId: string = '';
  @State editorIsNew: boolean = true;
  @State loadNotice: string = '';
  @State lastFeedback: string = '';
  @State lastHadConflict: boolean = false;

  private storage: StorageService = new StorageService();
  private scenarios: Scenario[] = createDefaultScenarios();

  aboutToAppear(): void {
    this.bootstrap();
  }

  onBackPress(): boolean {
    if (this.showEditor) {
      this.showEditor = false;
      return true;
    }
    if (this.activeTab !== 0) {
      this.activeTab = 0;
      return true;
    }
    return false;
  }

  private async bootstrap(): Promise<void> {
    let raw: string = '';
    try {
      await this.storage.open(getContext(this) as common.UIAbilityContext);
      raw = await this.storage.readRaw();
      const decoded: PersistedState | null = decodePersistedState(raw);
      if (decoded !== null) {
        this.applyPersistedState(decoded);
      } else {
        const fresh: PersistedState = createDefaultPersistedState();
        this.applyPersistedState(fresh);
        await this.storage.writeState(this.buildPersistedState());
        if (raw.trim().length > 0) {
          this.loadNotice = '检测到不完整或不兼容的本地数据，已恢复默认演示场景。';
        }
      }
    } catch (error) {
      this.loadNotice = '本地存储暂时不可用，当前以内存模式运行，重启后可能无法恢复。';
    } finally {
      this.loading = false;
    }
  }

  private applyPersistedState(state: PersistedState): void {
    this.environment = state.environment;
    this.devices = state.devices;
    this.rules = RuleEngine.sortRules(state.rules);
    this.history = state.history;
    this.activeScenario = state.activeScenario;
    this.detailIndex = 0;
    this.lastFeedback = '';
    this.lastHadConflict = false;
  }

  private buildPersistedState(): PersistedState {
    return {
      version: STATE_VERSION,
      environment: cloneEnvironment(this.environment),
      devices: cloneDevices(this.devices),
      rules: this.rules,
      history: this.history,
      activeScenario: this.activeScenario
    };
  }

  private persist(): void {
    this.saveCurrentState();
  }

  private async saveCurrentState(): Promise<void> {
    try {
      await this.storage.writeState(this.buildPersistedState());
      if (this.loadNotice.startsWith('保存失败')) {
        this.loadNotice = '';
      }
    } catch (error) {
      this.loadNotice = '保存失败：本机存储不可用，请检查后重试。';
    }
  }

  private showToast(message: string): void {
    promptAction.showToast({
      message: message,
      duration: 2200
    });
  }

  private enabledCount(): number {
    return countEnabledRules(this.rules);
  }

  private runNow(): void {
    if (this.enabledCount() === 0) {
      this.showToast('请先启用至少一条规则');
      return;
    }
    const record: RunRecord = RuleEngine.run(
      this.rules,
      this.environment,
      this.devices,
      this.activeScenario,
      new Date()
    );
    this.devices = record.finalDevices;
    this.history = [record, ...this.history].slice(0, MAX_HISTORY);
    this.detailIndex = 0;
    this.lastHadConflict = record.conflictCount > 0;
    if (record.triggeredCount === 0) {
      this.lastFeedback = '本次没有规则命中，设备保持不变。';
    } else if (record.conflictCount > 0) {
      this.lastFeedback = `命中 ${record.triggeredCount} 条规则，${record.conflictCount} 项动作因优先级冲突被跳过。`;
    } else {
      this.lastFeedback = `命中 ${record.triggeredCount} 条规则，所有动作按顺序执行完成。`;
    }
    this.persist();
    this.showToast('演练完成，执行日志已保存');
  }

  private loadScenario(scenario: Scenario): void {
    this.environment = cloneEnvironment(scenario.env);
    this.activeScenario = scenario.name;
    this.lastFeedback = '';
    this.lastHadConflict = false;
    this.persist();
    this.showToast(`已载入场景：${scenario.name}`);
  }

  private setOccupied(occupied: boolean): void {
    if (this.environment.occupied === occupied) {
      return;
    }
    const next: Environment = cloneEnvironment(this.environment);
    next.occupied = occupied;
    this.environment = next;
    this.activeScenario = '自定义环境';
    this.lastFeedback = '';
    this.lastHadConflict = false;
    this.persist();
  }

  private setTemperature(value: number): void {
    const next: Environment = cloneEnvironment(this.environment);
    next.temperature = value;
    this.environment = next;
    this.activeScenario = '自定义环境';
    this.lastFeedback = '';
    this.lastHadConflict = false;
  }

  private setHumidity(value: number): void {
    const next: Environment = cloneEnvironment(this.environment);
    next.humidity = value;
    this.environment = next;
    this.activeScenario = '自定义环境';
    this.lastFeedback = '';
    this.lastHadConflict = false;
  }

  private setLight(value: number): void {
    const next: Environment = cloneEnvironment(this.environment);
    next.light = value;
    this.environment = next;
    this.activeScenario = '自定义环境';
    this.lastFeedback = '';
    this.lastHadConflict = false;
  }

  private commitEnvironment(): void {
    this.persist();
  }

  private toggleRule(ruleId: string, enabled: boolean): void {
    const next: Rule[] = [];
    for (let i = 0; i < this.rules.length; i++) {
      const copy: Rule = cloneRule(this.rules[i]);
      if (copy.id === ruleId) {
        copy.enabled = enabled;
      }
      next.push(copy);
    }
    this.rules = next;
    this.persist();
    this.showToast(enabled ? '规则已启用' : '规则已停用');
  }

  private openNewRule(): void {
    this.editorRule = PLACEHOLDER_RULE;
    this.editorRuleId = nextRuleId(this.rules);
    this.editorIsNew = true;
    this.showEditor = true;
  }

  private openEditRule(rule: Rule): void {
    this.editorRule = cloneRule(rule);
    this.editorRuleId = rule.id;
    this.editorIsNew = false;
    this.showEditor = true;
  }

  private saveRule(rule: Rule): void {
    const wasNew: boolean = this.editorIsNew;
    const next: Rule[] = [];
    let replaced: boolean = false;
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].id === rule.id) {
        next.push(cloneRule(rule));
        replaced = true;
      } else {
        next.push(cloneRule(this.rules[i]));
      }
    }
    if (!replaced) {
      next.push(cloneRule(rule));
    }
    this.rules = RuleEngine.sortRules(next);
    this.showEditor = false;
    this.persist();
    this.showToast(wasNew ? '规则已创建并保存' : '规则已修改并保存');
  }

  private resetAll(): void {
    const fresh: PersistedState = createDefaultPersistedState();
    this.applyPersistedState(fresh);
    this.activeTab = 0;
    this.loadNotice = '';
    this.persist();
    this.showToast('已恢复初始演示状态');
  }

  private confirmClearHistory(): void {
    AlertDialog.show({
      title: '清空演练记录？',
      message: '规则、设备和当前环境会保留，仅移除全部历史演练记录。',
      autoCancel: true,
      alignment: DialogAlignment.Center,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '确认清空',
        fontColor: '#B45309',
        action: () => {
          this.history = [];
          this.detailIndex = 0;
          this.lastFeedback = '';
          this.lastHadConflict = false;
          this.persist();
          this.showToast('演练记录已清空');
        }
      }
    });
  }

  private confirmResetAll(): void {
    AlertDialog.show({
      title: '恢复初始演示状态？',
      message: '将重置 Mock 环境、设备状态、全部规则和演练记录，用于重新演示完整流程。',
      autoCancel: true,
      alignment: DialogAlignment.Center,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '确认恢复',
        fontColor: '#B45309',
        action: () => {
          this.resetAll();
        }
      }
    });
  }

  private lightValue(): string {
    return this.devices.lightOn ? `${this.devices.lightBrightness}%` : '关闭';
  }

  private acValue(): string {
    return this.devices.acOn ? `${this.devices.acTarget}°C` : '关闭';
  }

  private fanValue(): string {
    return this.devices.fanOn ? `${this.devices.fanSpeed} 档` : '关闭';
  }

  private curtainValue(): string {
    return this.devices.curtainOpen ? '拉开' : '闭合';
  }

  private outcomeTitle(outcome: ActionOutcome): string {
    if (!outcome.applied) {
      return `跳过 ${commandLabel(outcome.command)}`;
    }
    return `${outcome.deviceName}  ${outcome.before} → ${outcome.after}`;
  }

  private outcomeDetail(outcome: ActionOutcome): string {
    if (!outcome.applied) {
      return `设备已由优先级更高的「${outcome.blockedByRuleName}」锁定，本次不覆盖`;
    }
    if (outcome.changed) {
      return '设备状态已更新并写入本次演练快照';
    }
    return '动作执行成功，设备状态保持不变';
  }

  private outcomeBadge(outcome: ActionOutcome): string {
    if (!outcome.applied) {
      return '冲突跳过';
    }
    return outcome.changed ? '已执行' : '无变化';
  }

  private stepBadge(step: RuleStep): string {
    if (!step.matched) {
      return '未触发';
    }
    return step.conflictCount > 0 ? '触发 · 有冲突' : '已触发';
  }

  private padTwo(value: number): string {
    return value < 10 ? `0${value}` : value.toString();
  }

  @Builder
  appHeader() {
    Row() {
      Stack({ alignContent: Alignment.TopEnd }) {
        Text('联')
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .width(42)
          .height(42)
          .textAlign(TextAlign.Center)
          .backgroundColor('#103A32')
          .borderRadius(14)
        Circle({ width: 8, height: 8 })
          .fill('#F5B64A')
          .margin({ top: -2, right: -2 })
      }

      Column({ space: 1 }) {
        Text('栖居智联')
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor('#10251F')
        Text('智能宿舍 · 联动实验室')
          .fontSize(11)
          .fontColor('#7A8882')
      }
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 10 })
      .layoutWeight(1)

      Row({ space: 5 }) {
        Circle({ width: 6, height: 6 })
          .fill('#1F8A70')
        Text('本地 Mock')
          .fontSize(10)
          .fontWeight(FontWeight.Medium)
          .fontColor('#416057')
      }
      .padding({ left: 9, right: 9, top: 6, bottom: 6 })
      .backgroundColor('#E9F3ED')
      .borderRadius(12)
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 10, bottom: 8 })
  }

  @Builder
  tabItem(label: string, index: number) {
    Text(label)
      .fontSize(13)
      .fontWeight(this.activeTab === index ? FontWeight.Bold : FontWeight.Medium)
      .fontColor(this.activeTab === index ? '#FFFFFF' : '#5E6D67')
      .textAlign(TextAlign.Center)
      .height(38)
      .layoutWeight(1)
      .backgroundColor(this.activeTab === index ? '#103A32' : '#00000000')
      .borderRadius(12)
      .onClick(() => {
        this.activeTab = index;
      })
  }

  @Builder
  tabBar() {
    Row() {
      Row({ space: 2 }) {
        this.tabItem('控制台', 0)
        this.tabItem('规则库', 1)
        this.tabItem('演练记录', 2)
      }
      .width('100%')
      .padding(4)
      .backgroundColor('#E8EEE7')
      .borderRadius(16)
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 2, bottom: 8 })
  }

  @Builder
  heroCard() {
    Stack({ alignContent: Alignment.TopEnd }) {
      Circle({ width: 190, height: 190 })
        .fill('#F5B64A')
        .opacity(0.14)
        .offset({ x: 95, y: -95 })
      Circle({ width: 120, height: 120 })
        .fill('#67D7B6')
        .opacity(0.12)
        .offset({ x: -25, y: 170 })

      Column({ space: 12 }) {
        Row() {
          Text('SMART DORM / LINK LAB')
            .fontSize(9)
            .fontColor('#9CC5B9')
            .letterSpacing(1.4)
          Blank()
          Row({ space: 5 }) {
            Circle({ width: 5, height: 5 })
              .fill('#F5B64A')
            Text('Mock 运行中')
              .fontSize(9)
              .fontColor('#D6E8E2')
          }
        }
        .width('100%')

        Text('让宿舍，自己会响应。')
          .fontSize(27)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .width('100%')

        Text('把条件写成规则，把联动变成可验证的结果。')
          .fontSize(12)
          .fontColor('#BDD7CF')
          .width('100%')
          .lineHeight(19)

        Row({ space: 12 }) {
          Column({ space: 2 }) {
            Text('当前场景')
              .fontSize(9)
              .fontColor('#8FB8AC')
            Text(this.activeScenario)
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor('#FFFFFF')
              .maxLines(1)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Button() {
            Row({ space: 6 }) {
              Text('▶')
                .fontSize(11)
                .fontColor('#17342D')
              Text('运行演练')
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor('#17342D')
            }
          }
          .height(44)
          .padding({ left: 17, right: 17 })
          .backgroundColor('#F5B64A')
          .borderRadius(15)
          .onClick(() => {
            this.runNow();
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Bottom)

        Row() {
          Column({ space: 2 }) {
            Text('4 类')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
            Text('可控设备')
              .fontSize(9)
              .fontColor('#9CC5B9')
          }
          .alignItems(HorizontalAlign.Start)

          Divider()
            .vertical(true)
            .height(26)
            .color('#355E53')

          Column({ space: 2 }) {
            Text(`${this.rules.length} 条`)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
            Text('规则')
              .fontSize(9)
              .fontColor('#9CC5B9')
          }
          .alignItems(HorizontalAlign.Start)

          Divider()
            .vertical(true)
            .height(26)
            .color('#355E53')

          Column({ space: 2 }) {
            Text(`${this.enabledCount()} 条`)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
            Text('已启用')
              .fontSize(9)
              .fontColor('#9CC5B9')
          }
          .alignItems(HorizontalAlign.Start)

          Divider()
            .vertical(true)
            .height(26)
            .color('#355E53')

          Column({ space: 2 }) {
            Text(`${this.history.length} 次`)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
            Text('演练记录')
              .fontSize(9)
              .fontColor('#9CC5B9')
          }
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(20)
    }
    .width('100%')
    .borderRadius(28)
    .clip(true)
    .linearGradient({
      angle: 135,
      colors: [['#0D2E27', 0.0], ['#1B5144', 1.0]]
    })
  }

  @Builder
  noticeBanner() {
    Row({ space: 10 }) {
      Text('!')
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor('#B45309')
        .width(26)
        .height(26)
        .textAlign(TextAlign.Center)
        .backgroundColor('#FFF0D5')
        .borderRadius(9)
      Text(this.loadNotice)
        .fontSize(11)
        .fontColor('#7C5A20')
        .lineHeight(16)
        .layoutWeight(1)
      Text('×')
        .fontSize(18)
        .fontColor('#9A7B44')
        .padding({ left: 6, right: 2 })
        .onClick(() => {
          this.loadNotice = '';
        })
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#FFF8E9')
    .borderRadius(16)
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  feedbackCard() {
    Row({ space: 8 }) {
      Column({ space: 2 }) {
        Text('演练完成')
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.lastHadConflict ? '#A6530B' : '#126342')
        Text(this.lastFeedback)
          .fontSize(11)
          .fontColor(this.lastHadConflict ? '#7C5A20' : '#315849')
          .lineHeight(16)
          .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text('查看日志 ›')
        .fontSize(11)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.lastHadConflict ? '#B45309' : '#1F8A70')
        .onClick(() => {
          this.activeTab = 2;
          this.detailIndex = 0;
        })
    }
    .width('100%')
    .padding(13)
    .backgroundColor(this.lastHadConflict ? '#FFF5E4' : '#EAF6EF')
    .borderRadius(16)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  scenarioSection() {
    Column({ space: 8 }) {
      Row() {
        Text('模拟场景')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#10251F')
        Blank()
        Text('点选载入，再运行演练')
          .fontSize(10)
          .fontColor('#89968F')
      }
      .width('100%')

      Scroll() {
        Row({ space: 10 }) {
          ForEach(this.scenarios, (scenario: Scenario) => {
            Column({ space: 4 }) {
              Row({ space: 5 }) {
                Text(scenario.name)
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.activeScenario === scenario.name ? '#FFFFFF' : '#10251F')
                Blank()
                Circle({ width: 7, height: 7 })
                  .fill(this.activeScenario === scenario.name ? '#F5B64A' : scenario.accent)
              }
              .width('100%')

              Text(scenario.tag)
                .fontSize(10)
                .fontColor(this.activeScenario === scenario.name ? '#B9D8CE' : '#7B8982')
                .width('100%')

              Text(describeScenarioEnv(scenario.env))
                .fontSize(10)
                .fontColor(this.activeScenario === scenario.name ? '#D6E8E2' : '#556660')
                .width('100%')
            }
            .width(154)
            .height(92)
            .padding(12)
            .alignItems(HorizontalAlign.Start)
            .justifyContent(FlexAlign.Center)
            .backgroundColor(this.activeScenario === scenario.name ? '#103A32' : '#FFFFFF')
            .borderRadius(18)
            .border({
              width: 1,
              color: this.activeScenario === scenario.name ? '#103A32' : '#E4EAE3'
            })
            .onClick(() => {
              this.loadScenario(scenario);
            })
          }, (scenario: Scenario) => scenario.id)
        }
        .padding({ right: 10 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .height(94)
    }
    .width('100%')
  }

  @Builder
  environmentCard() {
    Column({ space: 13 }) {
      Row() {
        Column({ space: 2 }) {
          Text('Mock 环境')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#10251F')
          Text('拖动滑块，调整三项环境数据')
            .fontSize(10)
            .fontColor('#89968F')
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        Text('实时可调')
          .fontSize(10)
          .fontWeight(FontWeight.Medium)
          .fontColor('#1F8A70')
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .backgroundColor('#EAF5EF')
          .borderRadius(10)
      }
      .width('100%')

      Row() {
        Text('宿舍状态')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor('#33463F')
        Blank()
        Row({ space: 2 }) {
          Text('有人在寝')
            .fontSize(12)
            .fontWeight(this.environment.occupied ? FontWeight.Bold : FontWeight.Medium)
            .fontColor(this.environment.occupied ? '#FFFFFF' : '#5D6C66')
            .textAlign(TextAlign.Center)
            .height(36)
            .layoutWeight(1)
            .backgroundColor(this.environment.occupied ? '#103A32' : '#00000000')
            .borderRadius(11)
            .onClick(() => {
              this.setOccupied(true);
            })
          Text('宿舍无人')
            .fontSize(12)
            .fontWeight(!this.environment.occupied ? FontWeight.Bold : FontWeight.Medium)
            .fontColor(!this.environment.occupied ? '#FFFFFF' : '#5D6C66')
            .textAlign(TextAlign.Center)
            .height(36)
            .layoutWeight(1)
            .backgroundColor(!this.environment.occupied ? '#103A32' : '#00000000')
            .borderRadius(11)
            .onClick(() => {
              this.setOccupied(false);
            })
        }
        .width(178)
        .padding(3)
        .backgroundColor('#F1F5F0')
        .borderRadius(14)
      }
      .width('100%')

      EnvSlider({
        label: '温度',
        value: this.environment.temperature,
        unit: '°C',
        minValue: 16,
        maxValue: 38,
        stepValue: 1,
        accent: '#F59E0B',
        onValueChange: (value: number) => {
          this.setTemperature(value);
        },
        onValueCommitted: (value: number) => {
          this.commitEnvironment();
        }
      })

      EnvSlider({
        label: '湿度',
        value: this.environment.humidity,
        unit: '%',
        minValue: 20,
        maxValue: 90,
        stepValue: 1,
        accent: '#0D9488',
        onValueChange: (value: number) => {
          this.setHumidity(value);
        },
        onValueCommitted: (value: number) => {
          this.commitEnvironment();
        }
      })

      EnvSlider({
        label: '光照',
        value: this.environment.light,
        unit: ' lux',
        minValue: 0,
        maxValue: 1000,
        stepValue: 10,
        accent: '#6366F1',
        onValueChange: (value: number) => {
          this.setLight(value);
        },
        onValueCommitted: (value: number) => {
          this.commitEnvironment();
        }
      })

      Row({ space: 8 }) {
        Text('i')
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1F8A70')
          .width(20)
          .height(20)
          .textAlign(TextAlign.Center)
          .backgroundColor('#EAF5EF')
          .borderRadius(7)
        Text('环境调整不会直接改变设备；点击“运行演练”后才进行规则计算。')
          .fontSize(10)
          .fontColor('#6D7C75')
          .lineHeight(15)
          .layoutWeight(1)
      }
      .width('100%')
      .padding(10)
      .backgroundColor('#F6F9F5')
      .borderRadius(12)
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .borderRadius(24)
    .border({ width: 1, color: '#E4EAE3' })
  }

  @Builder
  deviceSection() {
    Column({ space: 10 }) {
      Row() {
        Text('联动设备')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#10251F')
        Blank()
        Text('4 类 Mock 设备')
          .fontSize(10)
          .fontColor('#89968F')
      }
      .width('100%')

      Row({ space: 12 }) {
        Column() {
          DeviceTile({
            code: '灯',
            name: '主灯',
            value: this.lightValue(),
            hint: this.devices.lightOn ? '亮度' : '未点亮',
            accent: '#F59E0B',
            level: lightLevel(this.devices),
            active: this.devices.lightOn,
            statusText: this.devices.lightOn ? '运行中' : '待机'
          })
        }
        .layoutWeight(1)

        Column() {
          DeviceTile({
            code: '空',
            name: '空调',
            value: this.acValue(),
            hint: this.devices.acOn ? '制冷' : '未开启',
            accent: '#38BDF8',
            level: acLevel(this.devices),
            active: this.devices.acOn,
            statusText: this.devices.acOn ? '运行中' : '待机'
          })
        }
        .layoutWeight(1)
      }
      .width('100%')

      Row({ space: 12 }) {
        Column() {
          DeviceTile({
            code: '风',
            name: '排气扇',
            value: this.fanValue(),
            hint: this.devices.fanOn ? '送风' : '未送风',
            accent: '#10B981',
            level: fanLevel(this.devices),
            active: this.devices.fanOn,
            statusText: this.devices.fanOn ? '运行中' : '待机'
          })
        }
        .layoutWeight(1)

        Column() {
          DeviceTile({
            code: '帘',
            name: '窗帘',
            value: this.curtainValue(),
            hint: this.devices.curtainOpen ? '采光' : '遮光',
            accent: '#6366F1',
            level: curtainLevel(this.devices),
            active: this.devices.curtainOpen,
            statusText: this.devices.curtainOpen ? '已拉开' : '已闭合'
          })
        }
        .layoutWeight(1)
      }
      .width('100%')
    }
    .width('100%')
  }

  @Builder
  storageNote() {
    Row({ space: 10 }) {
      Text('存')
        .fontSize(12)
        .fontWeight(FontWeight.Bold)
        .fontColor('#1F8A70')
        .width(28)
        .height(28)
        .textAlign(TextAlign.Center)
        .backgroundColor('#E7F4ED')
        .borderRadius(10)
      Column({ space: 2 }) {
        Text('本地持久化已开启')
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor('#33463F')
        Text('规则、设备、环境和最近 20 次演练自动保存在 Preferences。')
          .fontSize(10)
          .fontColor('#74837C')
          .lineHeight(15)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#EEF5EF')
    .borderRadius(16)
  }

  @Builder
  dashboardPage() {
    Scroll() {
      Column({ space: 13 }) {
        if (this.loadNotice.length > 0) {
          this.noticeBanner()
        }
        this.heroCard()
        if (this.lastFeedback.length > 0) {
          this.feedbackCard()
        }
        this.scenarioSection()
        this.environmentCard()
        this.deviceSection()
        this.storageNote()
        Blank().height(8)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 6, bottom: 22 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  ruleCard(rule: Rule) {
    Column({ space: 10 }) {
      Row({ space: 9 }) {
        Text(`P${rule.priority}`)
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(priorityTint(rule.priority))
          .padding({ left: 8, right: 8, top: 6, bottom: 6 })
          .backgroundColor('#F1F5F0')
          .borderRadius(9)
          .margin({ top: 2 })

        Column({ space: 3 }) {
          Row({ space: 6 }) {
            Text(rule.name)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#10251F')
              .maxLines(1)
            if (!rule.enabled) {
              Text('已停用')
                .fontSize(9)
                .fontColor('#7A8882')
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .backgroundColor('#EEF1ED')
                .borderRadius(6)
            }
          }
          Text(`规则编号 ${rule.id}`)
            .fontSize(10)
            .fontColor('#8D9A94')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: rule.enabled })
          .selectedColor('#1F8A70')
          .onChange((isOn: boolean) => {
            this.toggleRule(rule.id, isOn);
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Text(describeConditions(rule.conditions))
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(rule.enabled ? '#2D423A' : '#6E7B75')
        .lineHeight(20)
        .width('100%')

      Row({ space: 8 }) {
        Text('执行')
          .fontSize(9)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1F8A70')
          .padding({ left: 7, right: 7, top: 4, bottom: 4 })
          .backgroundColor('#EAF5EF')
          .borderRadius(7)
          .margin({ top: 1 })
        Text(describeActions(rule.actions))
          .fontSize(12)
          .fontColor('#3B5148')
          .lineHeight(17)
          .layoutWeight(1)
      }
      .width('100%')
      .padding(10)
      .backgroundColor('#F6F9F5')
      .borderRadius(13)
      .alignItems(VerticalAlign.Top)

      Row() {
        Text('最多 2 个条件 · 2 个动作')
          .fontSize(9)
          .fontColor('#9BA8A2')
        Blank()
        Text('编辑规则参数 ›')
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor('#1F8A70')
          .onClick(() => {
            this.openEditRule(rule);
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(15)
    .backgroundColor('#FFFFFF')
    .borderRadius(22)
    .border({ width: 1, color: rule.enabled ? '#E3EAE3' : '#ECF0EB' })
    .opacity(rule.enabled ? 1 : 0.65)
  }

  @Builder
  rulesPage() {
    Scroll() {
      Column({ space: 12 }) {
        Row({ space: 10 }) {
          Column({ space: 3 }) {
            Text('编排你的联动逻辑')
              .fontSize(21)
              .fontWeight(FontWeight.Bold)
              .fontColor('#10251F')
            Text(`${this.enabledCount()} 条启用 · 共 ${this.rules.length} 条规则 · 本地保存`)
              .fontSize(10)
              .fontColor('#7D8B85')
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Button('+ 新建规则')
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor('#103A32')
            .height(40)
            .padding({ left: 13, right: 13 })
            .borderRadius(14)
            .onClick(() => {
              this.openNewRule();
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Row({ space: 10 }) {
          Text('P')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor('#B45309')
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .backgroundColor('#FFF0D5')
            .borderRadius(9)
          Text('数字越小优先级越高；同一设备由先执行的高优先级规则锁定，后续冲突动作会记录并跳过。')
            .fontSize(10)
            .fontColor('#805B1D')
            .lineHeight(16)
            .layoutWeight(1)
        }
        .width('100%')
        .padding(12)
        .backgroundColor('#FFF8EA')
        .borderRadius(16)
        .alignItems(VerticalAlign.Top)

        if (this.rules.length === 0) {
          Column({ space: 8 }) {
            Text('还没有规则')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#33463F')
            Text('点击右上角“新建规则”，从一条条件和一个设备动作开始。')
              .fontSize(11)
              .fontColor('#7D8B85')
              .textAlign(TextAlign.Center)
          }
          .width('100%')
          .padding(28)
          .backgroundColor('#FFFFFF')
          .borderRadius(20)
        } else {
          ForEach(this.rules, (rule: Rule) => {
            this.ruleCard(rule)
          }, (rule: Rule) => JSON.stringify(rule))
        }

        Row({ space: 8 }) {
          Text('i')
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1F8A70')
            .width(20)
            .height(20)
            .textAlign(TextAlign.Center)
            .backgroundColor('#EAF5EF')
            .borderRadius(7)
          Text('启用或停用、新建或修改后都会立即写入本机；重启后规则和优先级保持不变。')
            .fontSize(10)
            .fontColor('#6D7C75')
            .lineHeight(15)
            .layoutWeight(1)
        }
        .width('100%')
        .padding(12)
        .backgroundColor('#F1F7F1')
        .borderRadius(14)
        .alignItems(VerticalAlign.Top)

        Blank().height(8)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 8, bottom: 22 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  historyChip(record: RunRecord, index: number) {
    Column({ space: 3 }) {
      Text(record.scenarioName)
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(index === this.detailIndex ? '#FFFFFF' : '#2D423A')
        .maxLines(1)
      Text(record.timeLabel)
        .fontSize(9)
        .fontColor(index === this.detailIndex ? '#B7D7CC' : '#89968F')
      Text(`${record.triggeredCount} 命中 · ${record.conflictCount} 冲突`)
        .fontSize(9)
        .fontColor(index === this.detailIndex ? '#F0C987' : '#6D7C75')
    }
    .width(128)
    .height(66)
    .padding({ left: 11, right: 10, top: 8, bottom: 8 })
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(index === this.detailIndex ? '#103A32' : '#FFFFFF')
    .borderRadius(14)
    .border({
      width: 1,
      color: index === this.detailIndex ? '#103A32' : '#E1E8E0'
    })
    .onClick(() => {
      this.detailIndex = index;
    })
  }

  @Builder
  runHistoryRail() {
    Column({ space: 7 }) {
      Row() {
        Text('历史演练快照')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor('#33463F')
        Blank()
        Text(`最近 ${this.history.length} 次 · 均在本机`)
          .fontSize(9)
          .fontColor('#8D9A94')
      }
      .width('100%')

      Scroll() {
        Row({ space: 8 }) {
          ForEach(this.history, (record: RunRecord, index: number) => {
            this.historyChip(record, index)
          }, (record: RunRecord) => record.id)
        }
        .padding({ right: 8 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .height(68)
    }
    .width('100%')
  }

  @Builder
  runDetail() {
    Column({ space: 11 }) {
      Row({ space: 8 }) {
        Column({ space: 2 }) {
          Text(this.history[this.detailIndex].scenarioName)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#10251F')
          Text(`${this.history[this.detailIndex].timeLabel} · 本地保存`)
            .fontSize(10)
            .fontColor('#7D8B85')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(this.history[this.detailIndex].conflictCount > 0 ? '存在冲突' : '无冲突')
          .fontSize(10)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.history[this.detailIndex].conflictCount > 0 ? '#B45309' : '#1F8A70')
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .backgroundColor(this.history[this.detailIndex].conflictCount > 0 ? '#FFF0D5' : '#EAF5EF')
          .borderRadius(9)
      }
      .width('100%')

      Text(describeEnvironment(this.history[this.detailIndex].environment))
        .fontSize(11)
        .fontColor('#5E6D67')
        .lineHeight(16)
        .width('100%')

      Row({ space: 8 }) {
        Column({ space: 2 }) {
          Text(`${this.history[this.detailIndex].triggeredCount}`)
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#10251F')
          Text('命中规则')
            .fontSize(9)
            .fontColor('#7D8B85')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .padding(10)
        .backgroundColor('#F5F8F4')
        .borderRadius(12)

        Column({ space: 2 }) {
          Text(`${this.history[this.detailIndex].conflictCount}`)
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#B45309')
          Text('冲突跳过')
            .fontSize(9)
            .fontColor('#7D8B85')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .padding(10)
        .backgroundColor('#FFF8EA')
        .borderRadius(12)

        Column({ space: 2 }) {
          Text(`${this.history[this.detailIndex].changedCount}`)
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1F8A70')
          Text('设备变化')
            .fontSize(9)
            .fontColor('#7D8B85')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .padding(10)
        .backgroundColor('#F0F8F2')
        .borderRadius(12)
      }
      .width('100%')
    }
    .width('100%')
    .padding(15)
    .backgroundColor('#FFFFFF')
    .borderRadius(22)
    .border({ width: 1, color: '#E3EAE3' })
  }

  @Builder
  actionOutcome(outcome: ActionOutcome, index: number) {
    Row({ space: 7 }) {
      Text(outcome.applied ? (outcome.changed ? '✓' : '·') : '!')
        .fontSize(11)
        .fontWeight(FontWeight.Bold)
        .fontColor(outcome.applied ? (outcome.changed ? '#1F8A70' : '#7D8B85') : '#B45309')
        .width(22)
        .height(22)
        .textAlign(TextAlign.Center)
        .backgroundColor(outcome.applied ? (outcome.changed ? '#EAF5EF' : '#F1F5F0') : '#FFF0D5')
        .borderRadius(8)

      Column({ space: 2 }) {
        Text(this.outcomeTitle(outcome))
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor('#2D423A')
          .lineHeight(16)
          .width('100%')
        Text(this.outcomeDetail(outcome))
          .fontSize(9)
          .fontColor(outcome.applied ? '#8A9791' : '#A56A1C')
          .lineHeight(14)
          .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text(this.outcomeBadge(outcome))
        .fontSize(9)
        .fontWeight(FontWeight.Medium)
        .fontColor(outcome.applied ? (outcome.changed ? '#1F8A70' : '#7D8B85') : '#B45309')
    }
    .width('100%')
    .padding(9)
    .backgroundColor(outcome.applied ? '#FAFCF9' : '#FFF9EE')
    .borderRadius(11)
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  ruleStepCard(step: RuleStep) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Text(step.matched ? this.padTwo(step.order) : '–')
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(step.matched ? '#FFFFFF' : '#7D8B85')
          .width(28)
          .height(28)
          .textAlign(TextAlign.Center)
          .backgroundColor(step.matched ? '#103A32' : '#EDF1EC')
          .borderRadius(9)

        Column({ space: 2 }) {
          Text(step.ruleName)
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(step.matched ? '#10251F' : '#6D7B75')
            .maxLines(1)
          Text(`P${step.priority} · ${step.ruleId}`)
            .fontSize(9)
            .fontColor('#94A19B')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(this.stepBadge(step))
          .fontSize(9)
          .fontWeight(FontWeight.Medium)
          .fontColor(step.matched ? (step.conflictCount > 0 ? '#B45309' : '#1F8A70') : '#7D8B85')
          .padding({ left: 7, right: 7, top: 4, bottom: 4 })
          .backgroundColor(step.matched
            ? (step.conflictCount > 0 ? '#FFF0D5' : '#EAF5EF')
            : '#F0F3EF')
          .borderRadius(8)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Text(step.conditionText)
        .fontSize(10)
        .fontColor(step.matched ? '#576760' : '#8D9A94')
        .lineHeight(15)
        .width('100%')

      if (step.matched) {
        if (step.actions.length === 0) {
          Text('规则已触发，但没有可执行动作。')
            .fontSize(10)
            .fontColor('#B45309')
        } else {
          ForEach(step.actions, (outcome: ActionOutcome, index: number) => {
            this.actionOutcome(outcome, index)
          }, (outcome: ActionOutcome, index: number) => `${outcome.device}-${index}`)
        }
      } else {
        Text('条件未满足，未执行动作。')
          .fontSize(10)
          .fontColor('#94A19B')
      }
    }
    .width('100%')
    .padding(13)
    .backgroundColor(step.matched ? '#FFFFFF' : '#F7F9F5')
    .borderRadius(18)
    .border({ width: 1, color: step.matched ? '#E3EAE3' : '#EDF1EC' })
  }

  @Builder
  logsPage() {
    Scroll() {
      Column({ space: 12 }) {
        Row() {
          Column({ space: 3 }) {
            Text('演练记录')
              .fontSize(21)
              .fontWeight(FontWeight.Bold)
              .fontColor('#10251F')
            Text('环境、执行顺序与冲突结果都会固化到本地')
              .fontSize(10)
              .fontColor('#7D8B85')
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text(this.history.length > 0 ? `${this.history.length} 次` : '暂无')
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor('#1F8A70')
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .backgroundColor('#EAF5EF')
            .borderRadius(10)
        }
        .width('100%')

        if (this.history.length === 0) {
          Column({ space: 10 }) {
            Text('◌')
              .fontSize(38)
              .fontColor('#99B4A9')
            Text('还没有演练记录')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor('#33463F')
            Text('到控制台选一个场景，确认环境后点击“运行演练”。')
              .fontSize(11)
              .fontColor('#7D8B85')
              .textAlign(TextAlign.Center)
              .lineHeight(17)
            Button('去控制台')
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .backgroundColor('#103A32')
              .height(40)
              .borderRadius(13)
              .margin({ top: 2 })
              .onClick(() => {
                this.activeTab = 0;
              })
          }
          .width('100%')
          .padding({ top: 38, bottom: 34, left: 24, right: 24 })
          .backgroundColor('#FFFFFF')
          .borderRadius(22)
          .border({ width: 1, color: '#E3EAE3' })
        } else {
          this.runHistoryRail()
          this.runDetail()

          Row() {
            Text('执行顺序')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#10251F')
            Blank()
            Text('只按启用规则计算')
              .fontSize(9)
              .fontColor('#89968F')
          }
          .width('100%')
          .margin({ top: 2 })

          ForEach(this.history[this.detailIndex].steps, (step: RuleStep) => {
            this.ruleStepCard(step)
          }, (step: RuleStep) => `${this.history[this.detailIndex].id}-${step.ruleId}`)

          Text('说明：日志包含本次所有已启用规则的评估结果；未触发的规则用浅色卡片保留，便于对照。')
            .fontSize(10)
            .fontColor('#7D8B85')
            .lineHeight(15)
            .width('100%')
            .padding(12)
            .backgroundColor('#F1F6F1')
            .borderRadius(13)
        }

        Row({ space: 10 }) {
          Button('清空演练记录')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor('#5E6D67')
            .backgroundColor('#FFFFFF')
            .border({ width: 1, color: '#DCE5DD' })
            .height(42)
            .layoutWeight(1)
            .enabled(this.history.length > 0)
            .onClick(() => {
              this.confirmClearHistory();
            })
          Button('恢复初始演示')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor('#B45309')
            .backgroundColor('#FFF7E8')
            .border({ width: 1, color: '#F2DDB7' })
            .height(42)
            .layoutWeight(1)
            .onClick(() => {
              this.confirmResetAll();
            })
        }
        .width('100%')
        .margin({ top: 6 })

        Text('本地数据会随应用进程退出保留，重新打开后直接从 Preferences 恢复。')
          .fontSize(10)
          .fontColor('#8D9A94')
          .textAlign(TextAlign.Center)
          .width('100%')

        Blank().height(8)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 8, bottom: 22 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  build() {
    Stack() {
      Column() {
        this.appHeader()
        this.tabBar()
        Stack() {
          if (this.activeTab === 0) {
            this.dashboardPage()
          } else if (this.activeTab === 1) {
            this.rulesPage()
          } else {
            this.logsPage()
          }
        }
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F4F6F1')

      if (this.showEditor) {
        RuleEditor({
          initialRule: this.editorRule,
          ruleId: this.editorRuleId,
          isNew: this.editorIsNew,
          onSave: (rule: Rule) => {
            this.saveRule(rule);
          },
          onCancel: () => {
            this.showEditor = false;
          }
        })
      }

      if (this.loading) {
        Column({ space: 14 }) {
          Text('联')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .width(66)
            .height(66)
            .textAlign(TextAlign.Center)
            .backgroundColor('#103A32')
            .borderRadius(22)
          LoadingProgress()
            .width(28)
            .height(28)
            .color('#1F8A70')
          Text('正在读取本机规则与设备状态…')
            .fontSize(12)
            .fontColor('#6D7C75')
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#F4F6F1')
      }
    }
    .width('100%')
    .height('100%')
  }
}
