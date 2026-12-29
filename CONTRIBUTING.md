# 参与贡献

感谢你愿意花时间。拾光 OneStar 是一个不依赖 Gradle / AGP 的原生 Android 应用，构建链路是 `aapt2 → javac → d8 → apksigner`，由仓库内的 `build.sh` 编排。这意味着：**你不需要装 Android Studio 也能完整构建和测试**。

## 先读这几份文件

治理规则不在本文件中重复，只在这里给出入口：

| 你要做的事 | 先读 |
|---|---|
| 判断自己的改动属于哪一类、要走哪些门禁 | [`docs/engineering/change-policy.md`](docs/engineering/change-policy.md) |
| 知道哪些模块不能碰、哪些依赖不能加 | [`docs/architecture-boundaries.md`](docs/architecture-boundaries.md) |
| 知道改动需要哪些测试证据 | [`docs/testing-strategy.md`](docs/testing-strategy.md) |
| 提 PR 时按模板填写分类、版本影响、CI 清单 | [`.github/pull_request_template.md`](.github/pull_request_template.md) |
| 提交需求或较大改动前先写清范围与验收 | [`docs/requirements/_template.md`](docs/requirements/_template.md) |
| 做架构决策（构建链、存储格式、签名、语言策略） | [`docs/adr/_template.md`](docs/adr/_template.md) |
| 发版 | [`docs/release-checklist.md`](docs/release-checklist.md) |

本文件与上述文件冲突时，以 `docs/engineering/change-policy.md` 为准；发现冲突请在同一 PR 修正两边，避免文档漂移。

## 本地环境

```bash
# 必需
#   JDK 17+（javac / java）
#   Android SDK build-tools（aapt2 / d8 / apksigner）与 platform
export ANDROID_HOME=/path/to/android-sdk

# 可选
#   zig：提供后才会编译 jni/ 下的 .so
export ZIG=/path/to/zig
```

## 跑测试与构建

```bash
./test.sh     # 纯 JVM 单测，不需要模拟器，不需要 android.jar
./build.sh    # 产出 build/onestar-<versionName>-signed.apk
```

`test.sh` 会用「不 `import android.*`」自动筛选可编译的纯逻辑类。新增纯逻辑类会自动进入测试范围；给纯逻辑类引入 `android.*` 依赖会让它在测试中消失，这属于架构边界问题（见架构边界清单第 2 条）。

## 提交身份

- 提交使用真实作者身份，不得使用机器人身份、工具名或组织名。
- 不得添加 `Co-authored-by`、`Signed-off-by`、`Generated-by` 等附加 trailer。
- 提交身份由 `author-check` 工作流校验，检查名为 `verify commit identity`。

## 提交 PR

1. 从 `main` 拉分支，分支名 `<类型>/<短描述>`，例如 `fix/widget-state-restore`。
2. 按 `docs/pull_request_template.md` 的模板填写：分类、`no-changeset` 理由（如适用）、版本影响、拆分说明、CI 清单、回滚方式。
3. 声明 `no-changeset` 时，必须由维护者在 PR 中写入确认行；提交者自填无效。
4. 发版相关改动必须在同一 PR 内同步 `AndroidManifest.xml`、`CHANGELOG.md`、`assets/COPYRIGHT.txt`。
5. 不为了让门禁通过而放宽断言、注释测试、修改门禁脚本。

## 发现安全问题时

不要在公开 issue 中描述可复用的攻击路径。先私下联系维护者（见 `GOVERNANCE.md` 的联系方式），修复与公告节奏由维护者决定。
