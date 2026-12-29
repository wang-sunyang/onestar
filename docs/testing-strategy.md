# 测试策略

本文件定义「改动的证据从哪来」。门禁的**唯一事实源**是 `docs/engineering/change-policy.md` 第四节，本文件只说明每层测什么、怎么跑、什么算通过，不重复定义门禁，也不新起一套冲突阈值。

## 测试分层

| 层 | 工具 | 跑在哪 | 覆盖什么 | 耗时量级 |
|---|---|---|---|---|
| L1 纯逻辑单测 | `test.sh`（javac + java，无 Gradle、无 android.jar） | 本地 / CI `build` | 存储编码、版本映射、心情曲线、i18n 表、星座与星名、备注折行、回放取样 | 秒级 |
| L2 原生库自测 | `jni/host_test.c` + zig 编译 | 本地（有 zig 时） | `ons_curve` / `ons_dsp` / `ons_page` 的数值与边界行为 | 秒级 |
| L3 构建冒烟 | `build.sh` | 本地 / CI `build` | APK 能产出、资源能链接、签名指纹不漂移 | 分钟级 |
| L4 静态检查 | `tools/ci/check_bounds.py`、`tools/ci/check_align.py` | CI `regression` | 布局越界、资源对齐、星图渲染参数 | 秒级 |
| L5 模拟器回归 | `tools/ci/regression.sh` | CI `regression` | 启动、页面切换、Widget、长按、星图面板的可机器判定部分 | 十分钟级 |
| L6 真机人工 | `docs/release-spec.md` 的发布检查项 | 发版前 | 手感、动画流畅度、厂商 ROM 差异、系统兼容 | 人工 |

L1 的关键设计：`test.sh` 用「不 `import android.*`」自动筛选可编译类，不写死清单。新增纯逻辑类会自动进入测试范围，新增依赖 `android.*` 的类则被排除——**这既是测试筛选，也是架构边界**（见 `docs/architecture-boundaries.md`）。

## 关键路径清单

以下路径改动必须有对应层的证据，缺一不予合并：

| 关键路径 | 最低证据 |
|---|---|
| 存储与编解码（`DaysCodec`、补记标记、撤销快照） | L1：编码往返一致 + 旧版本数据可解码 |
| 版本映射（`CompatTable`） | L1：能力表按 API 级别取值正确 |
| 语言表与语言判定（`I18n`） | L1：15 语言全覆盖、占位符对齐、外语模式不漏汉字 |
| 星轨回放与曲线取样（`V4Logic` / `MoodCurve`） | L1 + L2 |
| Widget 状态 | L1：`WidgetState` 编解码 + L5 桌面挂载 |
| 权限与清单声明 | L5 + L6：安装后不申请多余权限 |
| 签名与升级 | L3：指纹比对通过，且产物可覆盖安装上一版 |

## 覆盖基线

不追求行覆盖率数字，追求**关键路径全覆盖**：上表七类路径必须各至少有一个确定性断言。新增纯逻辑类若无断言，视为未完成（可在 PR 中登记为 `docs/tech-debt.md` 条目并给出补测计划，但不得声称已覆盖）。

禁止为提升覆盖率写无断言的「占位测试」。

## 测试数据与环境

- 中文固定：`test.sh` 以 `-Duser.language=zh -Duser.country=CN -Dfile.encoding=UTF-8` 运行，避免开发机与 CI 的默认 locale 影响既有中文断言。
- 不依赖真机数据：L1/L4 不得读取设备文件、网络或时钟以外的外部状态；时间相关逻辑用注入的时间参数。
- 不提交用户数据：测试固件只能是合成数据，禁止把真实日记录、备注、设备标识写入仓库。
- 模拟器镜像与 SDK 版本固定：`platforms;android-37.0`、`build-tools;37.0.0`，与 `build.sh` 默认一致；换版本需在 PR 说明并同步 `docs/release-checklist.md`。

## 门禁引用

上表各层的阻断与否，以 `docs/engineering/change-policy.md` 第四节为准：

- 阻断项：`test.sh`、`build.sh`、签名指纹、`regression`、静态检查、提交身份、变更策略门禁。
- 非阻断项：覆盖率数字、真机人工检查（发布阻断，PR 不阻断）。

本文件若与 change-policy 冲突，以 change-policy 为准并在同一 PR 修正本文件。
