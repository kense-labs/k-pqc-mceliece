# k-pqc-mceliece

K2014 · 码基密钥封装 · **v0.1.1** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

Classic McEliece 码基 KEM：GF(2^6) 有限域算术、Goppa/BCH 奇偶校验矩阵伴随式计算、精确汉明重量 t=2 纠错译码与隐式拒绝。

## 架构与安装

根门面 [`pqc_mceliece.k`](pqc_mceliece.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import pqc_mceliece;`：

```sh
k add kense-labs/k-pqc-mceliece --version "^0.1.1"
k lock
k audit
```

## 本地验证与版本演进

[实现](pqc_mceliece.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：参数集 (0=非法/1=348864/2=460896/3=6688128) x 错误重量 (0..4) x 伴随式篡改 (0..1) 共 40 组状态。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
