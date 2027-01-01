import {
  CommandType,
  Metric,
  Operator,
  Rule,
  RuleAction,
  RuleCondition
} from '../model/Models';
import {
  COMMANDS,
  METRICS,
  OPERATORS,
  commandLabel,
  formatNumber,
  metricLabel,
  operatorLabel
} from '../model/Catalog';
import { RuleEngine } from '../model/RuleEngine';

const PRIORITIES: number[] = [1, 2, 3, 4, 5];

function blankRule(): Rule {
  return {
    id: '',
    name: '',
    enabled: true,
    priority: 1,
    conditions: [],
    actions: []
  };
}

@Component
export struct RuleEditor {
  @Prop initialRule: Rule = blankRule();
  @Prop ruleId: string = '';
  @Prop isNew: boolean = true;
  onSave: (rule: Rule) => void = (rule: Rule) => {
  };
  onCancel: () => void = () => {
  };

  @State name: string = '';
  @State priority: number = 1;
  @State metric1Index: number = 0;
  @State operator1Index: number = 0;
  @State value1Text: string = '';
  @State hasSecond: boolean = false;
  @State metric2Index: number = 0;
  @State operator2Index: number = 0;
  @State value2Text: string = '';
  @State action1Index: number = 0;
  @State hasSecondAction: boolean = false;
  @State action2Index: number = 0;
  @State errorText: string = '';

  aboutToAppear(): void {
    const rule: Rule = this.initialRule;
    this.name = rule.name;
    this.priority = rule.priority;
    if (rule.conditions.length > 0) {
      this.metric1Index = this.indexOfMetric(rule.conditions[0].metric);
      this.operator1Index = this.indexOfOperator(rule.conditions[0].operator);
      this.value1Text = formatNumber(rule.conditions[0].value);
    }
    if (rule.conditions.length > 1) {
      this.hasSecond = true;
      this.metric2Index = this.indexOfMetric(rule.conditions[1].metric);
      this.operator2Index = this.indexOfOperator(rule.conditions[1].operator);
      this.value2Text = formatNumber(rule.conditions[1].value);
    }
    if (rule.actions.length > 0) {
      this.action1Index = this.indexOfCommand(rule.actions[0].command);
    }
    if (rule.actions.length > 1) {
      this.hasSecondAction = true;
      this.action2Index = this.indexOfCommand(rule.actions[1].command);
    }
  }

  private indexOfMetric(metric: Metric): number {
    for (let i = 0; i < METRICS.length; i++) {
      if (METRICS[i] === metric) {
        return i;
      }
    }
    return 0;
  }

  private indexOfOperator(operator: Operator): number {
    for (let i = 0; i < OPERATORS.length; i++) {
      if (OPERATORS[i] === operator) {
        return i;
      }
    }
    return 0;
  }

  private indexOfCommand(command: CommandType): number {
    for (let i = 0; i < COMMANDS.length; i++) {
      if (COMMANDS[i] === command) {
        return i;
      }
    }
    return 0;
  }

  private threshold(text: string): number {
    const trimmed: string = text.trim();
    if (trimmed.length === 0) {
      return Number.NaN;
    }
    return Number(trimmed);
  }

  private submit(): void {
    const conditions: RuleCondition[] = [];
    conditions.push({
      metric: METRICS[this.metric1Index],
      operator: OPERATORS[this.operator1Index],
      value: this.threshold(this.value1Text)
    });
    if (this.hasSecond) {
      conditions.push({
        metric: METRICS[this.metric2Index],
        operator: OPERATORS[this.operator2Index],
        value: this.threshold(this.value2Text)
      });
    }
    const actions: RuleAction[] = [];
    actions.push({ command: COMMANDS[this.action1Index] });
    if (this.hasSecondAction) {
      actions.push({ command: COMMANDS[this.action2Index] });
    }
    const draft: Rule = {
      id: this.initialRule.id.length > 0 ? this.initialRule.id : this.ruleId,
      name: this.name.trim(),
      enabled: this.initialRule.enabled,
      priority: this.priority,
      conditions: conditions,
      actions: actions
    };
    const message: string = RuleEngine.validateRule(draft);
    if (message.length > 0) {
      this.errorText = message;
      return;
    }
    this.onSave(draft);
  }

  @Builder
  conditionBlock(slot: number) {
    Column({ space: 8 }) {
      Row() {
        Text(slot === 1 ? '当' : '且')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .width(28)
          .height(28)
          .textAlign(TextAlign.Center)
          .backgroundColor(slot === 1 ? '#1F8A70' : '#F59E0B')
          .borderRadius(9)
        Text(slot === 1 ? '第一条条件' : '第二条条件')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor('#53635D')
          .margin({ left: 8 })
        Blank()
        if (slot === 1) {
          Text('必需')
            .fontSize(10)
            .fontColor('#1F8A70')
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor('#EBF6F0')
            .borderRadius(8)
        }
      }
      .width('100%')

      Row({ space: 8 }) {
        Select([
          { value: '温度' },
          { value: '湿度' },
          { value: '光照' },
          { value: '宿舍有人' }
        ])
          .selected(slot === 1 ? this.metric1Index : this.metric2Index)
          .value(metricLabel(METRICS[slot === 1 ? this.metric1Index : this.metric2Index]))
          .font({ size: 13, weight: FontWeight.Medium })
          .fontColor('#10251F')
          .backgroundColor('#F1F5F0')
          .borderRadius(12)
          .height(44)
          .width(104)
          .onSelect((index: number) => {
            if (slot === 1) {
              this.metric1Index = index;
            } else {
              this.metric2Index = index;
            }
          })

        Select([
          { value: '≥' },
          { value: '≤' },
          { value: '>' },
          { value: '<' },
          { value: '=' },
          { value: '≠' }
        ])
          .selected(slot === 1 ? this.operator1Index : this.operator2Index)
          .value(operatorLabel(OPERATORS[slot === 1 ? this.operator1Index : this.operator2Index]))
          .font({ size: 15, weight: FontWeight.Bold })
          .fontColor('#10251F')
          .backgroundColor('#F1F5F0')
          .borderRadius(12)
          .height(44)
          .width(68)
          .onSelect((index: number) => {
            if (slot === 1) {
              this.operator1Index = index;
            } else {
              this.operator2Index = index;
            }
          })

        TextInput({
          text: slot === 1 ? this.value1Text : this.value2Text,
          placeholder: '阈值'
        })
          .type(InputType.Number)
          .maxLength(4)
          .fontSize(15)
          .fontColor('#10251F')
          .placeholderColor('#9CA8A2')
          .textAlign(TextAlign.Center)
          .backgroundColor('#F1F5F0')
          .borderRadius(12)
          .height(44)
          .layoutWeight(1)
          .onChange((value: string) => {
            if (slot === 1) {
              this.value1Text = value;
            } else {
              this.value2Text = value;
            }
            this.errorText = '';
          })
      }
      .width('100%')

      if (METRICS[slot === 1 ? this.metric1Index : this.metric2Index] === Metric.OCCUPIED) {
        Text('宿舍有人条件：1 = 是（有人），0 = 否（无人）')
          .fontSize(11)
          .fontColor('#B45309')
          .width('100%')
      }
    }
  }

  @Builder
  actionSelect(label: string, slot: number) {
    Column({ space: 7 }) {
      Text(label)
        .fontSize(12)
        .fontColor('#6A7871')
        .width('100%')
      Select([
        { value: '主灯 · 开启' },
        { value: '主灯 · 关闭' },
        { value: '空调 · 24°C 制冷' },
        { value: '空调 · 26°C 制冷' },
        { value: '空调 · 关闭' },
        { value: '排气扇 · 1 档' },
        { value: '排气扇 · 2 档' },
        { value: '排气扇 · 关闭' },
        { value: '窗帘 · 拉开' },
        { value: '窗帘 · 闭合' }
      ])
        .selected(slot === 1 ? this.action1Index : this.action2Index)
        .value(commandLabel(COMMANDS[slot === 1 ? this.action1Index : this.action2Index]))
        .font({ size: 14, weight: FontWeight.Medium })
        .fontColor('#10251F')
        .backgroundColor('#F1F5F0')
        .borderRadius(12)
        .height(46)
        .width('100%')
        .onSelect((index: number) => {
          if (slot === 1) {
            this.action1Index = index;
          } else {
            this.action2Index = index;
          }
        })
    }
    .width('100%')
  }

  build() {
    Column() {
      Row() {
        Text('‹')
          .fontSize(34)
          .fontColor('#10251F')
          .width(44)
          .height(44)
          .textAlign(TextAlign.Center)
          .backgroundColor('#FFFFFF')
          .borderRadius(14)
          .onClick(() => {
            this.onCancel();
          })
        Column({ space: 2 }) {
          Text(this.isNew ? '新建联动规则' : '编辑联动规则')
            .fontSize(23)
            .fontWeight(FontWeight.Bold)
            .fontColor('#10251F')
          Text('本地保存 · 所有动作均为 Mock 设备')
            .fontSize(11)
            .fontColor('#7A8882')
        }
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 12 })
        .layoutWeight(1)

        Text(this.isNew ? '新建' : this.initialRule.id)
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1F8A70')
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .backgroundColor('#E8F4ED')
          .borderRadius(10)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 10, bottom: 10 })
      .backgroundColor('#F4F6F1')

      Scroll() {
        Column({ space: 14 }) {
          // 规则名称
          Column({ space: 8 }) {
            Text('规则名称')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor('#6A7871')
              .width('100%')
            TextInput({ text: this.name, placeholder: '例如：夜间静音降温' })
              .maxLength(24)
              .fontSize(16)
              .fontColor('#10251F')
              .placeholderColor('#9CA8A2')
              .backgroundColor('#F1F5F0')
              .borderRadius(14)
              .height(48)
              .onChange((value: string) => {
                this.name = value;
                this.errorText = '';
              })
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(20)

          // 优先级
          Column({ space: 10 }) {
            Row() {
              Text('执行优先级')
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor('#10251F')
              Blank()
              Text('P1 最高，数字越小越先执行')
                .fontSize(11)
                .fontColor('#7A8882')
            }
            .width('100%')

            Row({ space: 8 }) {
              ForEach(PRIORITIES, (item: number) => {
                Text(`P${item}`)
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.priority === item ? '#FFFFFF' : '#53635D')
                  .textAlign(TextAlign.Center)
                  .height(40)
                  .layoutWeight(1)
                  .backgroundColor(this.priority === item ? '#103A32' : '#F1F5F0')
                  .borderRadius(12)
                  .onClick(() => {
                    this.priority = item;
                  })
              }, (item: number) => item.toString())
            }
            .width('100%')
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(20)

          // 条件
          Column({ space: 12 }) {
            Row() {
              Text('触发条件')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor('#10251F')
              Blank()
              Text('最多 2 条 · 同时满足')
                .fontSize(11)
                .fontColor('#7A8882')
            }
            .width('100%')

            this.conditionBlock(1)

            Row() {
              Column({ space: 2 }) {
                Text('叠加第二条条件（且）')
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#2F423B')
                Text('两条条件需同时成立，规则才会触发')
                  .fontSize(10)
                  .fontColor('#8B9892')
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Toggle({ type: ToggleType.Switch, isOn: this.hasSecond })
                .selectedColor('#1F8A70')
                .onChange((isOn: boolean) => {
                  this.hasSecond = isOn;
                  this.errorText = '';
                })
            }
            .width('100%')
            .padding({ left: 12, right: 4, top: 8, bottom: 8 })
            .backgroundColor('#F7F9F5')
            .borderRadius(14)

            if (this.hasSecond) {
              this.conditionBlock(2)
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(20)

          // 动作
          Column({ space: 12 }) {
            Row() {
              Text('执行动作')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor('#10251F')
              Blank()
              Text('最多 2 个 · 按设备顺序执行')
                .fontSize(11)
                .fontColor('#7A8882')
            }
            .width('100%')

            this.actionSelect('动作 1', 1)

            Row() {
              Column({ space: 2 }) {
                Text('叠加第二个设备动作')
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#2F423B')
                Text('例如：降温的同时打开排气扇')
                  .fontSize(10)
                  .fontColor('#8B9892')
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Toggle({ type: ToggleType.Switch, isOn: this.hasSecondAction })
                .selectedColor('#1F8A70')
                .onChange((isOn: boolean) => {
                  this.hasSecondAction = isOn;
                  this.errorText = '';
                })
            }
            .width('100%')
            .padding({ left: 12, right: 4, top: 8, bottom: 8 })
            .backgroundColor('#F7F9F5')
            .borderRadius(14)

            if (this.hasSecondAction) {
              this.actionSelect('动作 2', 2)
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(20)

          // 规则冲突说明
          Row({ space: 10 }) {
            Text('!')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#B45309')
              .width(26)
              .height(26)
              .textAlign(TextAlign.Center)
              .backgroundColor('#FFF1D8')
              .borderRadius(9)
            Text('同一设备被多条规则同时控制时，高优先级规则先生效并锁定该设备，低优先级动作会在演练日志中标记为冲突跳过。')
              .fontSize(11)
              .fontColor('#7C5A20')
              .lineHeight(17)
              .layoutWeight(1)
          }
          .width('100%')
          .padding(14)
          .backgroundColor('#FFF8EA')
          .borderRadius(16)
          .alignItems(VerticalAlign.Top)

          Blank().height(8)
        }
        .width('100%')
        .padding({ left: 18, right: 18, top: 4, bottom: 18 })
      }
      .scrollBar(BarState.Off)
      .layoutWeight(1)

      Column({ space: 8 }) {
        if (this.errorText.length > 0) {
          Text(this.errorText)
            .fontSize(12)
            .fontColor('#B91C1C')
            .width('100%')
            .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            .backgroundColor('#FEF2F2')
            .borderRadius(10)
        }
        Row({ space: 10 }) {
          Button('取消')
            .fontSize(15)
            .fontColor('#33463F')
            .backgroundColor('#FFFFFF')
            .border({ width: 1, color: '#DDE6DF' })
            .height(50)
            .layoutWeight(1)
            .onClick(() => {
              this.onCancel();
            })
          Button(this.isNew ? '创建规则' : '保存修改')
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor('#103A32')
            .height(50)
            .layoutWeight(1.3)
            .onClick(() => {
              this.submit();
            })
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 10, bottom: 14 })
      .backgroundColor('#F4F6F1')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F4F6F1')
  }
}
