<!-- 标题建议：<动词> <对象>，例如「修正 Widget 重建时的状态丢失」。不要写「update」「fix」这类空标题。 -->

## 变更分类

- [ ] A 治理类（只动 docs/、.github/、根目录治理文件）
- [ ] B 内部改动（动代码但不改变对外可观察行为）
- [ ] C 功能改动（新增能力或改变既有行为）
- [ ] D 破坏性改动（存储格式不兼容 / minSdk 提高 / 移除语言 / 更换签名或包名）

分类口径见 `docs/engineering/change-policy.md` 第二节。判不准是否属于 D 时按 D 处理并在此说明。

## no-changeset 理由（仅 B 类填写）

- 为什么这不是行为变更：
- 受影响的模块（行为不变）：

维护者确认行（**必须由维护者本人在此填写，提交者自填无效**）：

```text
no-changeset-approved-by: <维护者姓名或评论链接>
```

缺失该行时变更策略门禁阻断。

## 版本影响

- [ ] 不改版本（A / B 类）
- [ ] `versionName` 递增：`<旧>` → `<新>`
- [ ] `versionCode` 递增：`<旧>` → `<新>`
- [ ] `CHANGELOG.md` 已更新
- [ ] `assets/COPYRIGHT.txt` 的「本版本」行已同步

三处必须同一 PR 内同步，口径见 `docs/engineering/change-policy.md` 第二节之一。

## 变更内容

做了什么，为什么这么做。涉及取舍时写清放弃了什么。

## 拆分说明

- 本 PR 是否触及多个互不相关的功能：是 / 否
- 是否需要拆成多个 PR：
- 若含 D 类改动，说明为何必须独立：

## 验收

| 需求/缺陷 | 验证方式 | 结果 |
|---|---|---|
| | 单测 / 模拟器回归 / 真机 / 人工 | |

## CI 清单

- [ ] `test.sh` 通过（纯 JVM 单测，无 Gradle）
- [ ] `build.sh` 构建通过
- [ ] 签名指纹校验通过（`tools/verify_apk_signature.py`），或本次为回归构建并已在下方说明
- [ ] `regression` 通过（触及 `java/**`、`tools/**`、`AndroidManifest.xml` 时必需）
- [ ] 静态检查通过（`tools/ci/check_bounds.py`、`check_align.py`）
- [ ] 提交身份通过（`verify commit identity`）
- [ ] 变更策略门禁通过（`change policy gate`）

## 风险与回滚

- 风险：
- 回滚方式：回滚等于发布新的 `versionCode` 修复版（Android 不支持降级安装），本 PR 的修复版需要改回什么：

## 自查

- [ ] 未修改白名单外或与本次无关的文件
- [ ] 未写入密钥、keystore 口令、内网地址、个人可定位信息
- [ ] 未为让门禁通过而放宽断言或修改门禁脚本
