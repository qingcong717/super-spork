import {
  CommandType,
  DeviceState,
  Environment,
  Metric,
  Operator,
  PersistedState,
  Rule,
  Scenario,
  STATE_VERSION
} from './Models';

export function createDefaultEnvironment(): Environment {
  return {
    temperature: 30,
    humidity: 78,
    light: 60,
    occupied: true
  };
}

export function createDefaultDevices(): DeviceState {
  return {
    lightOn: false,
    lightBrightness: 80,
    acOn: false,
    acTarget: 24,
    fanOn: false,
    fanSpeed: 1,
    curtainOpen: true
  };
}

export function createDefaultScenarios(): Scenario[] {
  return [
    {
      id: 'summer-night',
      name: '夏夜回寝',
      tag: '闷热 · 潮湿',
      description: '有人回到宿舍，温湿度同时偏高，观察双条件规则与冲突如何发生。',
      env: { temperature: 30, humidity: 78, light: 60, occupied: true },
      accent: '#F59E0B'
    },
    {
      id: 'plum-rain',
      name: '梅雨午后',
      tag: '潮湿 · 凉爽',
      description: '温度不高但湿度很高，除湿规则单独生效，不会触发高温制冷。',
      env: { temperature: 25, humidity: 86, light: 320, occupied: true },
      accent: '#0D9488'
    },
    {
      id: 'weekend-away',
      name: '周末离宿',
      tag: '无人 · 强光',
      description: '宿舍无人且光照充足，节能清场与自动遮阳同时执行。',
      env: { temperature: 23, humidity: 52, light: 720, occupied: false },
      accent: '#6366F1'
    }
  ];
}

export function createDefaultRules(): Rule[] {
  return [
    {
      id: 'R1',
      name: '闷热双控降温',
      enabled: true,
      priority: 1,
      conditions: [
        { metric: Metric.TEMPERATURE, operator: Operator.GTE, value: 28 },
        { metric: Metric.HUMIDITY, operator: Operator.GTE, value: 60 }
      ],
      actions: [
        { command: CommandType.AC_ON_24 },
        { command: CommandType.FAN_ON_2 }
      ]
    },
    {
      id: 'R2',
      name: '暗光自动补光',
      enabled: true,
      priority: 2,
      conditions: [
        { metric: Metric.LIGHT, operator: Operator.LT, value: 80 },
        { metric: Metric.OCCUPIED, operator: Operator.EQ, value: 1 }
      ],
      actions: [
        { command: CommandType.LIGHT_ON }
      ]
    },
    {
      id: 'R3',
      name: '强光自动遮阳',
      enabled: true,
      priority: 3,
      conditions: [
        { metric: Metric.LIGHT, operator: Operator.GTE, value: 600 }
      ],
      actions: [
        { command: CommandType.CURTAIN_CLOSE }
      ]
    },
    {
      id: 'R4',
      name: '回南天轻柔除湿',
      enabled: true,
      priority: 4,
      conditions: [
        { metric: Metric.HUMIDITY, operator: Operator.GTE, value: 75 }
      ],
      actions: [
        { command: CommandType.AC_ON_26 },
        { command: CommandType.FAN_ON_1 }
      ]
    },
    {
      id: 'R5',
      name: '离宿节能清场',
      enabled: true,
      priority: 5,
      conditions: [
        { metric: Metric.OCCUPIED, operator: Operator.EQ, value: 0 }
      ],
      actions: [
        { command: CommandType.LIGHT_OFF },
        { command: CommandType.AC_OFF }
      ]
    }
  ];
}

export function createDefaultPersistedState(): PersistedState {
  return {
    version: STATE_VERSION,
    environment: createDefaultEnvironment(),
    devices: createDefaultDevices(),
    rules: createDefaultRules(),
    history: [],
    activeScenario: '夏夜回寝'
  };
}

export function nextRuleId(rules: Rule[]): string {
  let maximum: number = 0;
  for (let i = 0; i < rules.length; i++) {
    const id: string = rules[i].id;
    if (id.startsWith('R') && id.length > 1) {
      const numeric: number = parseInt(id.substring(1));
      if (Number.isInteger(numeric) && numeric > maximum) {
        maximum = numeric;
      }
    }
  }
  return `R${maximum + 1}`;
}

