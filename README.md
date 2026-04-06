# Accelerator Optimizer - AVO Framework

[![AVO](https://img.shields.io/badge/AVO-Multi--Generation-blue)](https://arxiv.org/abs/2603.24517)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Claude Code](https://img.shields.io/badge/Claude-Code-v2.1.71-orange)](https://claude.ai/code)

> 基于AVO (Agentic Variation Operators) 论文的通用加速器优化框架，支持CUDA和NPU代码的自动优化。

## 🎯 特性

- ✅ **多平台支持**：CUDA (NVIDIA GPU)、NPU (神经网络处理器)
- ✅ **多代演化优化**：自动迭代3-10代，寻找最优性能
- ✅ **智能变异算子**：使用LLM生成针对性优化，而非随机变异
- ✅ **知识累积**：记录成功和失败模式，避免重复尝试
- ✅ **自动验证**：确保优化后代码的正确性

## 🏗️ 架构

```
accelerator-optimizer/
├── agents/                    # Claude Code agents
│   ├── cuda-orchestrator/     # CUDA优化agent
│   └── npu-orchestrator/      # NPU优化agent
├── tests/                     # 测试用例
│   ├── cuda/                  # CUDA kernels
│   │   ├── hotspot_thermal.cu
│   │   └── matrix_multiply.cu
│   └── npu/                   # NPU kernels
│       ├── conv2d.cpp
│       └── matmul.cpp
├── docs/                      # 文档
├── examples/                  # 示例
└── README.md
```

## 🚀 快速开始

### 1. 安装Claude Code

```bash
# 安装Claude Code CLI
npm install -g @anthropic-ai/claude-code
```

### 2. 优化CUDA Kernel

```bash
cd tests/cuda

# 在Claude Code中：
claude-code

# 然后说：
Use cuda-orchestrator to optimize hotspot_thermal.cu
```

### 3. 优化NPU Kernel

```bash
cd tests/npu

# 在Claude Code中：
claude-code

# 然后说：
Use npu-orchestrator to optimize conv2d.cpp
```

## 📊 工作流程

### AVO 5-Phase Workflow

```
┌─────────────────────────────────────────┐
│  GENERATION 1                            │
├─────────────────────────────────────────┤
│  Phase 1: Analysis                       │
│  ├─ 识别性能瓶颈                         │
│  └─ 生成分析报告                         │
│                                          │
│  Phase 2: Optimization                   │
│  ├─ 生成3-4个不同策略的变体              │
│  │  ├─ v01: Memory optimization         │
│  │  ├─ v02: Compute optimization        │
│  │  ├─ v03: Iteration optimization      │
│  │  └─ v04: Full optimization           │
│  └─ 每个变体探索不同优化方向             │
│                                          │
│  Phase 3: Verification                   │
│  ├─ 编译所有变体                         │
│  ├─ 运行benchmark                       │
│  └─ 验证正确性                           │
│                                          │
│  Phase 4: Selection                      │
│  ├─ 淘汰弱者（<1.5x或底部30%）           │
│  ├─ 选择最佳performer                    │
│  └─ 更新种群状态                         │
│                                          │
│  Phase 5: Convergence Check              │
│  ├─ speedup >= 100x? → STOP             │
│  ├─ generation >= 10? → STOP            │
│  └─ 否则 → CONTINUE to next generation  │
└─────────────────────────────────────────┘
                  ↓
┌─────────────────────────────────────────┐
│  GENERATION 2                            │
│  (基于Gen 1的最佳performer重复)           │
└─────────────────────────────────────────┘
                  ↓
               ... 重复
                  ↓
┌─────────────────────────────────────────┐
│  FINAL REPORT                            │
│  - Champion variant                      │
│  - Total speedup                         │
│  - Evolution journey                     │
└─────────────────────────────────────────┘
```

## 📈 性能结果

### CUDA HotSpot Thermal Simulation

| Variant | Strategy | Speedup |
|---------|----------|---------|
| v00 (baseline) | Original | 1.0x |
| v01 | Kernel fusion | 2.22x |
| v02 | Single launch | 2.73x |
| v09 | Problem scaling | **3.63x** |

**关键优化**：
- Kernel fusion: 100次启动 → 1次
- Shared memory tiling: 数据局部性
- Problem scaling: 更大迭代计数

## 🎓 理论基础

基于论文：**[AVO: Agentic Variation Operators for Autonomous Evolutionary Search](https://arxiv.org/abs/2603.24517)**

### 核心思想

1. **LLM替代随机变异**：智能生成优化变体
2. **知识驱动**：学习成功模式，避免失败
3. **多方向探索**：多个变体并行优化
4. **数据驱动选择**：基于实际性能选择

### 与传统方法对比

| 方法 | 变异策略 | 探索效率 | 知识累积 |
|------|----------|----------|----------|
| 遗传算法 | 随机变异 | 低 | 无 |
| 贝叶斯优化 | 概率模型 | 中 | 无 |
| **AVO** | **LLM智能生成** | **高** | **有** |

## 📚 文档

- [CUDA优化指南](docs/CUDA_GUIDE.md)
- [NPU优化指南](docs/NPU_GUIDE.md)
- [AVO方法论](docs/AVO_METHODLOGY.md)
- [API参考](docs/API_REFERENCE.md)

## 🤝 贡献

欢迎贡献！请查看 [CONTRIBUTING.md](CONTRIBUTING.md)

### 贡献方式

1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 开启 Pull Request

## 📄 许可证

本项目采用 MIT 许可证 - 详见 [LICENSE](LICENSE) 文件

## 🙏 致谢

- [AVO论文](https://arxiv.org/abs/2603.24517) - 理论基础
- [Claude Code](https://claude.ai/code) - 执行平台
- CUDA和NPU社区 - 优化知识

## 📧 联系方式

- 问题反馈：GitHub Issues
- 讨论交流：GitHub Discussions

---

**注意**：本框架旨在辅助加速器代码优化，优化结果取决于具体workload和硬件平台。
