# 架构边界清单

## 模块/服务

| 模块 | 路径 | 职责 | 依赖 |
|---|---|---|---|
| 纯逻辑层 | `java/**` 中不 `import android.*` 的类 | 存储编解码、版本映射、i18n、星座星名、心情曲线、回放取样 | 仅 JDK |
| UI 与平台层 | `java/**` 中依赖 `android.*` 的类 | Activity/Fragment、星图渲染、Widget、系统能力调用 | Android SDK + 纯逻辑层 |
| 原生层 | `jni/src/ons_curve.c`、`ons_dsp.c`、`ons_page.c` | 曲线求值、DSP、分页计算的本地实现 | 无 Android framework 依赖 |
| 原生自测 | `jni/host_test.c`、`jni/include/stdio.h` | 在主机上验证原生逻辑，不引入设备 | 标准 C |
| 资源层 | `res/**`、`AndroidManifest.xml` | 布局、图标、15 语言文案、Widget 声明 | 无 |
| 构建与校验 | `build.sh`、`test.sh`、`tools/**` | 无 Gradle 构建、单元测试、静态检查、签名校验 | Android build-tools、JDK 17、可选 zig |

## 关键约束

1. **不使用 Gradle / AGP**。构建链路固定为 `aapt2 → javac → d8 → apksigner`，由 `build.sh` 编排。引入 Gradle、Kotlin 插件或任何需要 AGP 的依赖，属于边界突破，必须走 ADR 并按 D 类变更处理。
2. **纯逻辑层不得 `import android.*`**。这条不是风格要求：`test.sh` 靠该特征自动筛选可编译类，一旦纯逻辑类引入平台类型，单测会在无 `android.jar` 的环境下编译失败。
3. **原生层不得依赖 Android framework**。`jni/src` 只允许使用标准 C 与自有头文件，保证 `host_test.c` 能在主机编译验证。
4. **零第三方运行时依赖**。APK 只包含 JDK、Android SDK 与本仓库源码；不引入网络库、图片库、序列化库。确有需要时先 ADR，说明体积与攻击面代价。
5. **语言表是唯一文案源**。所有可见文案经 `res/values*/strings.xml`，代码中不得内联中文字面量——`test.sh` 的外语模式断言会抓漏。
6. **新增权限必须显式评审**。`AndroidManifest.xml` 的任何 `<uses-permission>` 增加都视为 C 类以上的行为变更，需在 PR 描述说明用途与替代方案。
7. **签名与包名不可轻改**。二者共同决定升级链，改动属于 D 类。

## 不允许的变更

- 在纯逻辑层引入 `android.*` 类型，或把纯逻辑类下沉进 UI 层以绕过单测。
- 让 `build.sh` 依赖某台机器的绝对路径、未固定版本的 build-tools，或跳过版本自检（`SKIP_VERSION_CHECK=1` 仅限本地实验，不得进入 CI 与发布流程）。
- 在 `jni/src` 中引入平台相关 API、动态加载 Android 库，或让原生层成为功能唯一实现而无主机自测。
- 引入 Gradle/AGP、Kotlin 多平台插件、需要注解处理器的依赖。
- 把跨模块调用写成反射或全局单例直连，绕过模块边界。
- 在资源层之外硬编码语言、时区、字体尺寸，或以「仅中文可用」为前提实现功能。

## 变更判据

改动跨越本清单任何一条时，先停下：登记 ADR（`docs/adr/`），按 `docs/engineering/change-policy.md` 的 D 类走独立 PR，并在 PR 描述引用具体条目编号。边界调整后必须在同一 PR 更新本文件，避免文档与实现漂移。
