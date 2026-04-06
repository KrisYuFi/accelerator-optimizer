# CUDA Optimizer Agent - AVO Implementation

一个基于Claude Code的CUDA kernel自动优化系统，实现了AVO论文的核心方法。

## 📁 系统结构

```
.claude/agents/cuda-optimizer/
├── AGENT.md                           # 主agent定义（用户入口）
├── README.md                          # 本文件
│
└── skills/                            # 四个核心skill
    ├── analyzer/                      # 性能分析
    │   ├── SKILL.md                   # 分析流程定义
    │   └── references/
    │       └── cuda_best_practices.md # CUDA最佳实践知识库
    │
    ├── optimizer/                     # 代码优化
    │   ├── SKILL.md                   # 优化流程定义
    │   └── references/
    │       └── successful_patterns.md # 成功优化模式知识库
    │
    ├── verifier/                      # 验证测试
    │   ├── SKILL.md                   # 验证流程定义
    │   └── references/
    │       └── test_harness.md        # 测试验证知识库
    │
    └── population_manager/            # 种群管理
        ├── SKILL.md                   # 种群管理流程
        └── references/
            └── population_management.md # 种群管理策略知识库
```

## 🚀 使用方法

### 基本使用

**在Claude Code中直接说：**

```bash
# 完整优化流程
"Use cuda-optimizer to optimize population/active/kernel_v00.cu"

# 只分析
"Analyze this CUDA kernel for bottlenecks: kernel_v00.cu"

# 继续优化
"Continue optimizing kernel_v02 to create v03"
```

### 工作流程

系统会自动执行三个阶段：

#### 阶段1: 分析 (cuda-analyzer)
- 识别性能瓶颈
- 分析内存访问模式
- 计算occupancy
- 生成分析报告

#### 阶段2: 优化 (cuda-optimizer)
- 生成2-3个优化变体
- 应用成功模式
- 创建新版本文件
- 文档化每个优化

#### 阶段3: 验证 (cuda-verifier)
- 测试正确性
- 测量性能提升
- 对比不同版本
- 推荐最佳方案

### 阶段4: 种群管理 (cuda-population-manager)
- 监控种群大小
- 淘汰低性能版本
- 维护多样性
- 更新状态文件
- 追踪进化谱系

## 📚 知识库

每个skill都包含丰富的知识库：

### analyzer/references/cuda_best_practices.md
- 内存访问模式分析
- Occupancy计算方法
- 瓶颈识别技术
- Profiling命令

### optimizer/references/successful_patterns.md
- Shared memory tiling
- Register tiling
- Loop unrolling
- 向量化内存访问
- Tensor core优化
- 架构特定模式

### verifier/references/test_harness.md
- 正确性验证方法
- 性能基准测试
- Nsight Compute使用
- 自动化测试脚本

### population_manager/references/population_management.md
- 目录结构管理
- 版本命名规范
- 谱系追踪
- 选择策略（截断选择、锦标赛选择）
- 多样性维护
- 冲突解决
- 状态管理
- 自动化脚本

## 🎯 核心特点

### 1. 模块化设计
- 三个独立的skill，各司其职
- 可以单独使用或组合使用
- 知识库独立，易于维护

### 2. 渐进式披露
- Level 1: 只加载agent描述 (~100 tokens)
- Level 2: 加载使用的skill (<5000 tokens)
- Level 3: 按需加载knowledge base

### 3. 知识累积
- 成功的优化模式记录在知识库中
- 失败的尝试避免重复
- 每次优化都基于历史经验

### 4. 完整验证
- 正确性验证
- 性能测量
- 对比分析
- 可靠推荐

### 5. 工程化基础设施
- 自动化目录管理
- 版本号自动分配
- 谱系追踪
- 状态管理
- 冲突解决
- 种群淘汰策略
- 正确性验证
- 性能测量
- 对比分析
- 可靠推荐

## 🔧 如何扩展

### 添加新的优化模式

编辑 `skills/optimizer/references/successful_patterns.md`:

```markdown
## 新模式名称

**When to Use**: [适用场景]

**Example**:
\`\`\`cuda
// 代码示例
\`\`\`

**Speedup**: [预期加速比]
```

### 添加新的测试方法

编辑 `skills/verifier/references/test_harness.md`:

```markdown
### 新测试方法

**Purpose**: [目的]

**Implementation**:
\`\`\`python
# 测试代码
\`\`\`
```

### 添加新的硬件支持

编辑 `skills/analyzer/references/cuda_best_practices.md`:

```markdown
### GPU型号
- Max threads per SM: [数值]
- Max warps per SM: [数值]
- Peak bandwidth: [数值] GB/s
```

## 📁 目录结构示例

运行优化后，系统会自动创建并维护以下结构：

```
your_project/
├── population/
│   ├── active/
│   │   ├── kernel_v00.cu      # 原始版本
│   │   ├── kernel_v01.cu      # 内存优化版本
│   │   ├── kernel_v02.cu      # 计算优化版本
│   │   └── kernel_v04.cu      # 组合优化版本
│   │
│   └── eliminated/
│       ├── kernel_v03.cu      # 被淘汰的版本
│       └── kernel_v05.cu      # 冗余的版本
│
├── profiles/
│   ├── kernel_v00_analysis.md
│   ├── kernel_v01_analysis.md
│   └── kernel_v02_analysis.md
│
├── benchmarks/
│   ├── v00_vs_v01_comparison.md
│   └── v01_vs_v02_comparison.md
│
└── state/
    ├── population.json        # 种群元数据
    ├── lineage.json           # 进化树
    └── context.md             # 当前上下文
```

## 📊 示例输出

### 分析报告示例

```
# Kernel Analysis: matrix_multiply

## Bottlenecks Identified

### Critical Issues
1. **Uncoalesced Memory Access**
   - Location: kernel_v00.cu:17
   - Impact: High
   - Description: Strided access pattern
   - Recommendation: Use shared memory tiling

## Optimization Priority
1. Implement shared memory tiling
2. Improve memory coalescing
3. Tune block size

## Expected Impact
- Estimated speedup: 10-50x
- Primary bottleneck: Memory bandwidth
```

### 优化结果示例

```
# Verification Report: kernel_v01

## Correctness
✅ PASS: All test cases passed
- 10/10 test cases correct
- Max error: 1.2e-6 (within tolerance)

## Performance
- Baseline (v00): 45.2 ms
- Optimized (v01): 18.7 ms
- Speedup: 2.42x faster

## Recommendation
🎯 PROMOTE to active pool
```

## 💡 设计理念

### 为什么选择Skill架构？

1. **声明式定义**: 用Markdown描述流程，无需编程
2. **渐进式加载**: 只加载需要的部分，节省token
3. **易于维护**: 知识库和流程分离
4. **可组合性**: Skills可以灵活组合
5. **跨平台兼容**: 符合Agent Skills标准

### 与传统方法的对比

| 方法 | 代码量 | 维护性 | 灵活性 | 知识累积 |
|------|--------|--------|--------|----------|
| 手写优化 | 高 | 低 | 低 | 困难 |
| 编译器优化 | 低 | N/A | 低 | 困难 |
| AVO Skill系统 | 低 | 高 | 高 | 容易 |

## 🎓 使用技巧

### 技巧1: 分步执行

```bash
# 第一次：只分析
"Analyze kernel_v00.cu for bottlenecks"

# 第二次：基于分析结果优化
"Optimize kernel_v00 based on the analysis"

# 第三次：验证优化结果
"Verify kernel_v01.cu and compare with v00"
```

### 技巧2: 迭代优化

```bash
# 每次优化一个版本
"Continue optimizing kernel_v01"

# 系统会自动创建v02, v03, ...
# 并跟踪演进历史
```

### 技巧3: 目标导向

```bash
# 针对特定优化目标
"Optimize for memory bandwidth"
"Optimize for compute efficiency"
"Optimize for RTX 4090 architecture"
```

## 📖 参考资料

- **AVO论文**: "Agentic Variation Operators for Autonomous Evolutionary Search"
- **CUDA Best Practices**: NVIDIA官方指南
- **Agent Skills规范**: agentskills.io

## 🤝 贡献

欢迎添加：
- 新的优化模式
- 新的硬件支持
- 改进的测试方法
- 文档改进

## 📝 许可

用于学习和研究目的。

---

*Created: 2026-04-06*
*Based on AVO paper and Claude Code Agent Skills architecture*
