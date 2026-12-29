# 变更策略（Change Policy）

本文件是拾光 OneStar 的**变更分级与门禁事实源**。规则冲突时按下列优先级取用：

```text
安全与合规 > 上位治理契约（维护者另行持有，不入库）
           > CHANGELOG.md（版本规则） > 本文件 > 各文档与 PR 模板 > 口头说明
```

本仓库不使用 Gradle / AGP，构建由 `build.sh` 完成，版本号写在 `AndroidManifest.xml`。因此本文件同时固定「什么改动需要发版」与「版本号怎么动」两件事，规则细节以 `CHANGELOG.md` 为准，本文件只做门禁判定。

## 一、权限边界

| 对象 | 谁能动 | 说明 |
|---|---|---|
| `main` 分支 | 仅维护者（走 PR 合并） | 禁止直接 push；分支保护由维护者在仓库设置中确认 |
| `.github/workflows/**`、`.github/CODEOWNERS` | 仅维护者 | 影响门禁本身，按 A 类独立 PR |
| 签名密钥与 `ONESTAR_KS_*` secrets | 仅维护者 | 任何 PR 不得读取、打印、提交密钥内容 |
| `LICENSE`、`TRADEMARK.md` | 仅维护者 | 变更前必须有 ADR |
| 应用商店账号、发布渠道、`docs/signing-and-upgrade.md` 中的证书指纹 | 仅维护者 | 涉及不可逆的升级兼容性 |
| `java/**`、`jni/**`、`res/**`、`tools/**`、`docs/**` | 贡献者可改 | 通过 PR 提交，受本文件门禁约束 |

贡献者不得自行声明豁免，也不得修改门禁脚本让改动通过。

## 二、改动分级

变更分四级，判定看**对外可观察行为**是否变化。对外可观察行为包括：界面与交互、权限声明、存储格式与解码兼容、语言覆盖与文案、APK 签名与升级能力、`minSdk` / `targetSdk`、ABI 产物。

| 级别 | 判定 | 必须做的事 |
|---|---|---|
| A 治理类 | 只动 `docs/**`、`.github/**`、`scripts/**`、`README.md`、`README.zh-CN.md`、`CONTRIBUTING.md`、`GOVERNANCE.md`、`AGENTS.md`、`AUTHORS.md`、`.mailmap`、`LICENSE`、`TRADEMARK.md` | 不需改版本号；需通过文档门禁（见第四节） |
> `scripts/**` 指治理脚本（变更门禁、大小提醒、生成物校验等），归 A 治理类。产品代码或构建产物不得放入 `scripts/` 规避分类；放入即视为分类错误，由评审驳回。

| B 内部改动 | 动 `java/**`、`jni/**`、`res/**`、`AndroidManifest.xml`、`build.sh`、`test.sh`、`tools/**`，但不改变对外可观察行为 | 需在 PR 描述写清「为什么不是行为变更」；`test.sh` 必须通过；若声明 `no-changeset`，须由维护者写入确认行 |
| C 功能改动 | 引入新的可演示能力，或改变既有行为 | 必须更新 `CHANGELOG.md`，`versionName` 按语义递增、`versionCode` 手动 +1 |
| D 破坏性改动 | 改变存储格式且不向后兼容、提高 `minSdk`、移除或替换语言、更换签名证书、改变 ABI 产物集合 | 必须先写 ADR，附迁移说明与回滚方式；独立 PR，不得与 C 混提 |

判不准是否属于 D 时，按 D 处理并停下来请求维护者确认，不得自行降级。

### 二之一、版本契约

- `versionName` 是语义版本，形如 `6.7` 或 `1.0.0`，与 `CHANGELOG.md` 的标题一一对应。
- `versionCode` 是**独立整数流水号**，与 `versionName` 没有换算关系，只增不减、不复用；回滚过的号作废。
- `build.sh` 内置版本自检：`versionCode` 必须不小于 `HISTORY_CODE`、`versionName` 格式必须合法、`assets/COPYRIGHT.txt` 的「本版本」行必须与清单一致。三项任一不满足即构建失败。
- 发版时**必须在同一 PR 内**同步三处：`AndroidManifest.xml`、`CHANGELOG.md`、`assets/COPYRIGHT.txt`。只改一处视为未完成。
- 版本号只能前进。Android 不接受降级安装，因此「回滚」不等于「发旧版本号」，见第五节。

## 三、PR 拆分

| 情形 | 要求 |
|---|---|
| 同时含 C 与 D | 必须拆成两个 PR，D 先合 |
| 同时含 A 与 B/C | 建议拆分；若合并提交，PR 描述必须写明治理部分与代码部分各自范围 |
| 单个 PR 触及两个以上互不相关的功能 | 拆分 |
| 仅文案与语言表同步 | 可作为单个 PR，但 `test.sh` 的 i18n 断言必须通过 |

软阈值（仅提醒，不硬阻断）：有效变更行数 400、有效文件数 10。统计排除 `assets/**`（图片）、`docs/screenshots/**`、`build/**`、二进制资源。超阈值不阻断，由评审者判断是否要求拆分；D 类不适用软阈值，一律独立 PR。

## 四、门禁清单

| 门禁 | 实现 | 阻断 | 适用 |
|---|---|---|---|
| 单元测试（纯 JVM，无 Gradle） | `test.sh`（等价 CI job：`build`） | 是 | 全部 PR |
| APK 构建 | `build.sh`（CI job：`build`） | 是 | 全部 PR |
| 签名指纹不漂移 | `tools/verify_apk_signature.py`（CI job：`build`） | 是 | 使用固定证书的构建 |
| 模拟器回归 | `tools/ci/regression.sh`（CI job：`regression`） | 是 | 触及 `java/**`、`tools/**`、`AndroidManifest.xml` |
| 布局与边界静态检查 | `tools/ci/check_bounds.py`、`tools/ci/check_align.py` | 是 | 触及 `res/**`、星图渲染 |
| 提交身份 | `.github/workflows/author-check.yml`（check 名 `verify commit identity`） | 是 | 全部 PR |
| 变更策略门禁 | `.github/workflows/change-policy.yml`（`scripts/check-changeset.sh`、`scripts/pr-size-check.sh`） | 是 | 全部 PR |

CI 是门禁的**实现**，不是规则来源；门禁内容以本表为准。CI 变绿不等于门禁生效，required check 与分支保护由维护者在仓库设置中确认，本文件不代替该配置。

## 五、回滚例外

Android 的升级链是单向的：已发布的高 `versionCode` 无法被低版本覆盖。因此：

- **不允许**「回滚」为重新发布旧的 `versionCode` 或旧的签名产物。
- 功能回滚 = 发布一个**新** `versionCode` 的修复版，把行为改回旧状态，并在 `CHANGELOG.md` 写明回滚原因。
- 分渠道发布中发现问题，可暂停或下架尚未扩量的版本，但已安装用户的降级只能靠新版本修复。
- 签名证书若发生不可逆损坏，按 D 类处理：先 ADR，再评估是否更换包名——更换包名等于新应用，老用户数据不迁移。
- 回滚方案必须在 `docs/release-checklist.md` 的发布清单里逐项填写，不得留空。

## 六、禁止项

- 修改或删除既有门禁脚本、放宽 `test.sh` 断言、注释掉失败用例以让改动通过。
- 用 `--no-verify` 跳过钩子，或在 `build.sh` / `test.sh` 中固定「只在本机成立」的路径。
- 跳过 `versionCode` 递增、复用旧版本号、只改 `AndroidManifest.xml` 而不同步 `CHANGELOG.md` 与 `assets/COPYRIGHT.txt`。
- 在源码、文档、提交信息中写入密钥、keystore 口令、内网地址、个人可定位信息。
- CI 失败后连续重跑同一门禁超过两次仍不通过却不定位原因。

## 七、失败处理

门禁失败先修，不得绕过。判为环境抖动（模拟器启动超时、runner 资源不足）时可重跑一次；同一 PR 重跑同一门禁超过两次仍未通过，必须停下来定位原因并在 PR 中说明，不得继续重跑掩盖。
