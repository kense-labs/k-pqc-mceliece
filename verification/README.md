# 有限域契约验证

- 实现提交 `cdc464f31561cad0025c4c56843472c1a100084c`，工具 `k v0.8.5 (runtime 05df1a2ae2ee)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为Classic McEliece 码基 KEM：GF(2^6) 有限域算术、Goppa/BCH 奇偶校验矩阵伴随式计算、精确汉明重量 t=2 纠错译码与隐式拒绝。
- [独立判据及枚举](model.k) 生成 40 个观察值，期望为真的有 3 个，为假的有 37 个。
- 输入边界为参数集 (0=非法/1=348864/2=460896/3=6688128) x 错误重量 (0..4) x 伴随式篡改 (0..1) 共 40 组状态。
- 契约文件 SHA-256 为 `a18ed721d6a71117c1e96798c2a0112447c08a05928208199a71e9fbc8d31bf6`。

## 结果

```text
states: 79 generated, 40 distinct, 0 left on queue, depth 2
actions (times enabled): Done=39 Evaluate=39
VERDICT: PASS
states: 81 generated, 41 distinct, 0 left on queue, depth 2
actions (times enabled): Done=40 Evaluate=40
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `    if wt != target_t || !syn_ok {` 改为 `    if wt > target_t || !syn_ok {` 后，第 10 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
