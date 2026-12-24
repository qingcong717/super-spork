# 栖居智联 · 智能宿舍联动实验室

> 鸿蒙高级应用开发工程师认证 · 期末大作业  
> 选题：主题三「联动实验室」——智能宿舍自动化规则编排 App  
> 完成方式：**独立完成**（全部设计、编码、测试与文档均由本人负责）  
> 开发技术：HarmonyOS 5.0.5（API 17）· ArkTS · ArkUI · Preferences · Hypium

![应用主界面](docs/screenshots/01_控制台_初始状态.png)

## 1. 作品简介

「栖居智联」把一间宿舍抽象成可编排、可演练、可复查的自动化实验室。用户调整温度、湿度、光照和宿舍有人状态，启用或新建“条件 → 设备动作”规则，点击 **运行演练** 后，规则引擎会按优先级执行并给出每一次触发、设备变化和冲突处理结果。

应用不是数个互不相关功能的拼接：环境输入、规则排序、条件判断、设备锁冲突、执行日志、历史快照和 Preferences 持久化围绕同一条演练链路展开，形成“**创建规则 → 调整 Mock 环境 → 观察联动与日志 → 发现冲突并调整 → 重启恢复**”的完整闭环。

## 2. 功能清单

| 模块 | 功能 | 实现说明 |
| --- | --- | --- |
| 控制台 | 三类可调 Mock 环境 + 宿舍占用状态 | 温度 16–38°C、湿度 20–90%、光照 0–1000 lux；存在“有人在寝 / 宿舍无人”切换 |
| 控制台 | 4 类可控 Mock 设备 | 主灯（开关、亮度）、空调（24°C / 26°C 制冷、关闭）、排气扇（1 / 2 档、关闭）、窗帘（拉开 / 闭合） |
| 控制台 | 3 组预置环境场景 | 夏夜回寝、梅雨午后、周末离宿，可一键载入并再运行 |
| 控制台 | 运行演练与即时反馈 | 命中条数、冲突跳过数量、设备卡片状态与强度条同步变化；可跳转日志 |
| 规则库 | 5 条默认规则 | 含 2 条双条件规则；覆盖回南天除湿、暗光补光、强光遮阳、离宿清场 |
| 规则库 | 新增 / 修改 / 启停 | 表单支持 1–2 条 AND 条件、1–2 个动作、优先级 P1–P5；即时校验错误输入 |
| 规则库 | 优先级与冲突说明 | `priority` 数值越小优先级越高；同优先级按规则编号升序；高优先级先锁定设备 |
| 演练记录 | 执行顺序与逐动作日志 | 记录命中/未命中、条件文本、before → after、冲突来源和 skipped 原因 |
| 演练记录 | 历史快照 | 最多保留最近 20 次演练；可切换查看历史，全部随应用重启恢复 |
| 持久化 | 本地 Preferences | 规则、启停状态、设备、Mock 环境、当前场景和演练历史统一保存为一个带版本号的 JSON 文档 |
| 异常恢复 | 损坏存档回退 | 存档 JSON 损坏、缺字段或版本不匹配时回退默认演示场景，不阻止应用启动 |
| 测试 | 21 项 Hypium 本地单元测试 | 正常 7 项、边界 5 项、异常 8 项、持久化回环 1 项，全部通过 |

## 3. 运行截图

所有原图保存在工作区 `截图/` 文件夹；仓库内 `docs/screenshots/` 是 README 引用的副本，共 12 张。

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/01_控制台_初始状态.png" alt="控制台初始状态"></td>
    <td width="50%"><img src="docs/screenshots/02_规则库_优先级与冲突机制.png" alt="规则库"></td>
  </tr>
  <tr>
    <td align="center">01 控制台：Mock 环境、场景与运行入口</td>
    <td align="center">02 规则库：优先级、双条件与冲突说明</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/04_运行演练_命中与冲突反馈.png" alt="运行演练"></td>
    <td><img src="docs/screenshots/05_设备联动_状态更新.png" alt="设备联动"></td>
  </tr>
  <tr>
    <td align="center">04 一次演练：命中 3 条规则，2 项冲突跳过</td>
    <td align="center">05 设备联动后的主灯、空调、排气扇状态</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/06_演练记录_执行概览.png" alt="演练记录概览"></td>
    <td><img src="docs/screenshots/07_演练记录_冲突动作被跳过.png" alt="冲突日志"></td>
  </tr>
  <tr>
    <td align="center">06 执行记录：环境、顺序和统计</td>
    <td align="center">07 冲突日志：R4 的动作被 R1 锁定并跳过</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/08_新建规则_表单填写.png" alt="新建规则"></td>
    <td><img src="docs/screenshots/10_规则库_重启后保留新增规则.png" alt="重启恢复"></td>
  </tr>
  <tr>
    <td align="center">08 新建规则：光照 ≥ 300 lux 时关灯</td>
    <td align="center">10 杀进程重启后，新建的 R6 仍保留</td>
  </tr>
</table>

其余截图：

- [双条件规则编辑](docs/screenshots/03_规则编辑_双条件规则.png)
- [梅雨午后场景与新增规则演练](docs/screenshots/09_梅雨午后_单规则演练.png)
- [重启后历史演练记录保留](docs/screenshots/11_演练记录_重启后保留历史.png)
- [21 项自动化测试全部通过（由真实 test_result.txt 整理）](docs/screenshots/12_自动化测试_21项全部通过.png)

### 演示录屏

[▶ 观看演示录屏（MP4，约 1 分 56 秒，约 5.4MB）](docs/demo/栖居智联-演示.mp4)

本视频由 macOS 自带屏幕录制能力对 HarmonyOS 模拟器窗口真实录制（无声；700×1442、30fps，已压缩到约 5.4MB 以便 GitHub 上传），包含完整流程：控制台 → 运行“夏夜回寝” → 设备联动 → 冲突日志 → 查看双条件规则 → 新建 R6（光照 ≥ 300 → 主灯关闭）→ 切换“梅雨午后”再运行 → `force-stop` 后重启恢复规则与历史。视频只包含模拟器窗口，不包含桌面其他应用。

## 4. 规则语义与冲突处理

### 4.1 执行顺序

1. 仅取 `enabled = true` 的规则。
2. 按 `priority` 升序排序（P1 最高），数值相同则按 `id` 字符串升序稳定排序。
3. 按该顺序逐条评估。每条规则的条件全部为 AND 关系，全部成立才触发。
4. 触发规则获得连续执行顺位 `order = 1, 2, 3...`。

### 4.2 设备锁与冲突

- 一次演练开始时设备锁为空。
- 某条触发规则第一次向一台设备写入命令时，该设备由这条规则锁定。
- 后续规则再控制同一设备时，其动作不再执行，日志中记录：
  - `applied = false`
  - `blockedByRuleId` / `blockedByRuleName`
  - 保持 `before == after`，并计入 `conflictCount`
- 同一规则对自身已锁定设备的动作仍可执行，以支持一个规则包含两个设备动作。
- 规则停止触发或停用不会“释放”已经发生的锁定；设备锁只在本次演练内有效，下一次演练从当前设备状态重新开始。

### 4.3 默认示例

| 规则 | 优先级 | 条件 | 动作 |
| --- | --- | --- | --- |
| R1 闷热双控降温 | P1 | 温度 ≥ 28°C **且** 湿度 ≥ 60% | 空调 24°C 制冷；排气扇 2 档 |
| R2 暗光自动补光 | P2 | 光照 < 80 lux **且** 宿舍有人 = 是 | 主灯开启 |
| R3 强光自动遮阳 | P3 | 光照 ≥ 600 lux | 窗帘闭合 |
| R4 回南天轻柔除湿 | P4 | 湿度 ≥ 75% | 空调 26°C 制冷；排气扇 1 档 |
| R5 离宿节能清场 | P5 | 宿舍有人 = 否 | 主灯关闭；空调关闭 |

默认“夏夜回寝”场景（30°C、78%、60 lux、有人在寝）下：R1、R2、R4 触发；R1 先锁定空调和排气扇，R4 两项动作因冲突被跳过，最终空调 24°C、排气扇 2 档、主灯开启。

## 5. 系统架构

![系统架构图](docs/images/architecture.png)

- **表现层**：`Index.ets` 作为唯一页面入口，用 `@State` 保存环境、设备、规则和历史；`RuleEditor.ets`、`EnvSlider.ets`、`DeviceTile.ets` 负责输入与展示。
- **业务层**：`RuleEngine.ets` 是纯 ArkTS 规则引擎；`StateCodec.ets`、`Catalog.ets`、`Defaults.ets` 提供编解码、领域目录和初始数据。
- **数据层**：`StorageService.ets` 封装 Preferences 的 `open / readRaw / writeState`；写入必须 `put + flush`。
- **测试层**：21 项 Hypium 本地单测直接导入纯业务模块，不依赖 UI、设备或网络。

```text
entry/src/main/ets/
├── entryability/EntryAbility.ets       # Stage 模型入口 Ability
├── pages/Index.ets                     # 页面、状态与业务流程编排
├── components/
│   ├── RuleEditor.ets                  # 规则编辑弹层
│   ├── EnvSlider.ets                   # Mock 环境滑块
│   └── DeviceTile.ets                  # 设备卡片
├── model/
│   ├── Models.ets                      # 枚举、规则、设备、日志、存档接口
│   ├── Catalog.ets                     # 标签、命令映射、设备状态描述
│   ├── Defaults.ets                    # 5 条默认规则与 3 个场景
│   ├── RuleEngine.ets                  # 条件评估、排序、冲突裁决
│   ├── StateCodec.ets                  # JSON 编解码、归一化与异常回退
│   └── StorageService.ets              # Preferences 封装
└── resources/                          # 图标、字符串、页面配置

entry/src/test/
├── List.test.ets                       # Hypium 测试入口
└── RuleEngine.test.ets                 # 21 项单元测试
```

## 6. 数据模型与接口

### 6.1 主要数据模型

| 对象 | 关键字段 | 说明 |
| --- | --- | --- |
| `Rule` | `id`, `name`, `enabled`, `priority: number`, `conditions: RuleCondition[]`, `actions: RuleAction[]` | 一条联动规则，最多 2 条件、2 动作 |
| `RuleCondition` | `metric: Metric`, `operator: Operator`, `value: number` | 条件项，指标含温度/湿度/光照/宿舍有人 |
| `RuleAction` | `command: CommandType` | 有限命令集，如 `AC_ON_24`、`FAN_ON_2` |
| `Environment` | `temperature`, `humidity`, `light: number`, `occupied: boolean` | Mock 传感器输入 |
| `DeviceState` | `lightOn`, `lightBrightness`, `acOn`, `acTarget`, `fanOn`, `fanSpeed`, `curtainOpen` | 4 类 Mock 设备状态 |
| `RuleStep` | `order`, `ruleId`, `ruleName`, `priority`, `conditionText`, `matched`, `actions`, `conflictCount` | 一条规则在本次演练中的评估/执行记录 |
| `ActionOutcome` | `command`, `device`, `before`, `after`, `applied`, `changed`, `blockedByRuleId`, `blockedByRuleName` | 单个动作的审计记录 |
| `RunRecord` | `id`, `timestamp`, `timeLabel`, `scenarioName`, `environment`, `steps`, `finalDevices`, `triggeredCount`, `conflictCount`, `changedCount` | 一次完整演练快照 |
| `PersistedState` | `version`, `environment`, `devices`, `rules`, `history`, `activeScenario` | 写入 Preferences 的完整存档 |

### 6.2 关键接口

| 接口 | 输入 | 返回 / 作用 | 边界与异常 |
| --- | --- | --- | --- |
| `RuleEngine.run(rules, environment, devices, scenarioName, now)` | 规则数组、环境、当前设备、场景名、时间 | `RunRecord`（含 finalDevices 与逐规则步骤） | 不修改入参 devices；空规则/停用规则不参与；未知文件命令不应用 |
| `RuleEngine.validateRule(rule)` | 规则草稿 | 错误字符串，空串代表合法 | 名称、优先级、条件数、阈值范围、有人值 0/1、动作数、已知命令 |
| `RuleEngine.evaluateRule(rule, environment)` | 规则、环境 | `boolean` | 空条件返回 false；最多 2 条件的 AND 判断 |
| `StorageService.writeState(state)` | `PersistedState` | `Promise<void>` | 内部 `put` 后 `flush`；未初始化抛出错误，由页面捕获 |
| `decodePersistedState(raw)` | 原始字符串 | `PersistedState \| null` | 损坏 JSON、缺字段、版本不匹配返回 null |
| `normalizeEnvironment(env)` | 任意环境对象 | 范围归一化后的 `Environment` | 温度 16–38、湿度 20–90、光照 0–1000 |
| `nextRuleId(rules)` | 现有规则 | 下一个 `R{n}` | 避免与已有编号冲突 |

## 7. 开发环境

- **IDE**：DevEco Studio 5.0.13.240
- **SDK**：HarmonyOS 5.0.5（API 17），`targetSdkVersion` / `compatibleSdkVersion` 均为 `5.0.5(17)`
- **语言 / 框架**：ArkTS、ArkUI 声明式开发范式（Stage 模型）
- **持久化**：`@kit.ArkData` 的 Preferences（`linklab_preferences` / `linklab_state_v1`）
- **测试**：Hypium 1.0.21（本地单元测试）
- **构建工具**：hvigor 5.17.6
- **运行与截图设备**：macOS arm64 上的 HarmonyOS 5.0.5 手机模拟器（1260 × 2720）
- **应用包名**：`com.example.linklab`
- **应用名称**：栖居智联

## 8. 运行方法

> **路径提醒**：hvigor 在工程路径包含中文或空格时会报 `Invalid project path`。请先将工程复制或克隆到**纯英文、无空格**目录（如 `~/linklab-smart-dorm`），再执行命令行构建或在 DevEco Studio 中打开。工作区里的 `上传/` 目录名含中文，只用于交付整理；本机已同步一份可运行副本 `~/linklab-work`。

### 方法 A：DevEco Studio（推荐录屏）

1. 将仓库克隆到纯英文路径，例如：
   ```bash
   git clone <你的仓库地址> ~/linklab-smart-dorm
   cd ~/linklab-smart-dorm
   ```
2. 用 DevEco Studio 打开该目录，等待 Sync 完成；或先执行 `ohpm install --all`。
3. 打开 **Device Manager**，启动 HarmonyOS 5.0.5（API 17）手机模拟器。
4. 选择 `entry` 模块和 `default` 产品，点击 **Run**。
5. 应用自动启动并读取本机 Preferences：首次启动为默认 5 条规则、3 个场景、全设备待机。

### 方法 B：命令行构建、安装与启动（macOS）

本机已有 DevEco Studio 时，可直接执行仓库内脚本（脚本会自动定位 DevEco 的 Node、JDK 与 SDK）：

```bash
# 先确保工程在纯英文路径
cp -R "上传目录" ~/linklab-smart-dorm
cd ~/linklab-smart-dorm

bash scripts/build.sh     # 生成 entry/build/default/outputs/default/entry-default-unsigned.hap
bash scripts/install.sh   # 需先启动模拟器；通过 hdc 安装并启动
bash scripts/test.sh      # 运行 21 项 Hypium 本地单元测试
```

等价手工命令（用于核对）：

```bash
export NODE_HOME=/Applications/DevEco-Studio.app/Contents/tools/node
export JAVA_HOME=/Applications/DevEco-Studio.app/Contents/jbr/Contents/Home
export DEVECO_SDK_HOME=/Applications/DevEco-Studio.app/Contents/sdk
export PATH="$NODE_HOME/bin:$JAVA_HOME/bin:$PATH"

/Applications/DevEco-Studio.app/Contents/tools/hvigor/bin/hvigorw \
  --mode module -p product=default -p module=entry@default \
  -p buildMode=debug assembleHap --no-daemon

/Applications/DevEco-Studio.app/Contents/tools/hvigor/bin/hvigorw \
  --mode module -p product=default -p module=entry@default \
  -p isLocalTest=true -p testMode=unitTest test --no-daemon
```

### 方法 C：使用预构建 HAP（仅模拟器调试）

仓库 `release/` 提供本次验证使用的未签名调试包：

```bash
hdc install -r release/linklab-debug-unsigned.hap
hdc shell aa start -a EntryAbility -b com.example.linklab
```

- 该 HAP 为 **unsigned debug** 包，只适合模拟器验证；正式签名请用 DevEco Studio 配置。
- 校验值见 [`release/SHA256SUMS.txt`](release/SHA256SUMS.txt)。

## 9. 自动化测试

- 位置：`entry/src/test/RuleEngine.test.ets`，入口 `entry/src/test/List.test.ets`
- 数量：**21 项**（独立完成，无成员分摊；正常 7 / 边界 5 / 异常 8 / 持久化回环 1）
- 运行方式：见第 8 节 `scripts/test.sh` 或 `hvigorw ... test` 命令
- 最终结果：**Tests run: 21, Failure: 0, Error: 0, Pass: 21, Ignore: 0**

代表性测试：

| 类别 | 用例 | 验证点 |
| --- | --- | --- |
| 正常 | N01 默认夏夜场景 | 命中 R1/R2/R4；R4 两项动作被 R1 冲突跳过；最终设备正确 |
| 正常 | N05 冲突处理 | 逆序传入 R4、R1 仍先执行 R1，R4 被跳过 |
| 正常 | N06 同优先级 | 按规则编号升序，先执行者锁定设备 |
| 边界 | B01 阈值边界 | 28°C / 60% 恰好满足 `>=` 时触发 |
| 边界 | B03 光照 0 + 占用状态 | 光照为 0 且有人才补光 |
| 边界 | B04 越界环境归一化 | 50°C、5%、-10 lux → 38 / 20 / 0 |
| 异常 | E02 阈值越界 | 39°C 被校验拒绝，提示 16–38 |
| 异常 | E03 有人条件填 2 | 仅允许 1/0 |
| 异常 | E06 损坏 JSON | 返回 null，不抛出未捕获异常 |
| 异常 | E07/E08 版本/字段异常 | 版本不匹配、缺 `rules` 均返回 null |
| 持久化 | P01 编解码回环 | 规则启停、设备、环境和演练记录编码后完整恢复 |

完整输出：

- [`docs/evidence/test_result.txt`](docs/evidence/test_result.txt)
- [`docs/evidence/hypium-test-log.txt`](docs/evidence/hypium-test-log.txt)
- [`docs/测试报告.md`](docs/测试报告.md)

![自动化测试结果](docs/screenshots/12_自动化测试_21项全部通过.png)

## 10. 数据恢复与验证方式

1. 在控制台运行一次“夏夜回寝”，记录命中/冲突读数。
2. 在规则库新建一条规则（如“光照 ≥ 300 lux → 主灯关闭”），保存后追加运行“梅雨午后”。
3. 在系统最近任务中划掉应用，或执行：
   ```bash
   hdc shell aa force-stop com.example.linklab
   hdc shell aa start -a EntryAbility -b com.example.linklab
   ```
4. 重新打开：规则库保留新增规则与启停状态，设备状态保留上次演练结果，演练记录保留最近历史并显示在“历史演练快照”中。
5. 记录页底部“恢复初始演示”可一键回到默认 5 条规则、默认环境与空历史，便于重复演示。

截图 `10_规则库_重启后保留新增规则.png` 与 `11_演练记录_重启后保留历史.png` 即为杀进程重启后的界面证据。

## 11. 设计取舍与已知限制

- **采用 Mock 环境与预定义命令**：课程不要求真实硬件和云平台，有限命令集使规则编辑器、日志审计和单元测试可以共享同一套语义。
- **Preferences 存一个带版本号的 JSON**：当前数据量在几十条规则/20 条历史以内，Preferences 轻量、读写简单；没有引入 RDB。若扩展到多用户、多房间、多设备或大量历史，应迁移到 RDB。
- **设备锁冲突策略**：数值优先级 + 规则编号稳定次序，优先保证结果确定性；如果同一优先级出现冲突，先按规则编号处理，这是有意的设计选择而非随机结果。
- **页面与业务分离**：规则计算没有写在 UI 事件里，而是收口到 `RuleEngine` 纯函数，是 21 项本地单测可以快速、稳定执行的前提。
- **局限**：每条规则最多 2 条 AND 条件和 2 个设备动作；未支持 OR/NOT、定时触发、跨进程并发和多设备组。这与当前作业范围相匹配，也记录了下一步演进方向。
- **状态管理版本**：项目使用状态管理 V1（`@State` / `@Prop`），与当前 SDK 与教学示例一致。开发过程中实际遇到并修复了 `@Builder` 按值传参导致计数不刷新的问题，详见测试报告与个人报告。

## 12. 交付物清单

| 路径 | 内容 |
| --- | --- |
| `entry/`、`AppScope/` 等 | 完整 HarmonyOS 工程源码 |
| `README.md` | 功能、环境、截图、运行方法、规则语义 |
| `docs/软件需求说明书.docx` / `.md` | 需求设计文档 |
| `docs/测试报告.md` + `docs/evidence/` | 测试设计与真实执行输出 |
| `docs/demo/` | 真实演示录屏 `栖居智联-演示.mp4` |
| `docs/screenshots/` | 12 张截图副本（原图在工作区 `截图/`） |
| `docs/images/` | 架构图、业务流程图、测试证据图 |
| `release/` | 验证用未签名调试 HAP 与 SHA256 |
| `scripts/` | 构建、测试、安装脚本（macOS DevEco 环境） |

## 13. 参考资料

1. 华为开发者文档：[状态管理概述](https://developer.huawei.com/consumer/cn/doc/harmonyOS-GUIDES/arkts-state-management-overview)
2. 华为开发者文档：[@ComponentV2装饰器](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V13/arkts-new-componentV2-V13)
3. 华为开发者文档：[通过用户首选项实现数据持久化](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/data-persistence-by-preferences)
4. 华为开发者文档：[@Builder装饰器：自定义构建函数](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V2/arkts-builder-0000001524176981-V2)
5. 华为开发者文档：[V1-V2迁移概述](https://developer.huawei.com/consumer/cn/doc/HarmonyOS-guides/arkts-v1-v2-migration)
6. 华为开发者文档：[组件扩展概述](https://developer.huawei.com/consumer/cn/doc/harmonyOS-GUIDES/arkts-extend-components-overview)

---

**说明**：本仓库只使用 Mock 设备数据，不连接真实硬件、不采集个人信息、不依赖网络。项目与文档用于课程期末大作业。
