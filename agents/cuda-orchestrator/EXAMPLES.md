# CUDA Optimizer Agent - 使用示例

## 示例1: 完整优化流程

### 用户输入
```
Use cuda-optimizer to optimize this CUDA kernel: /path/to/matrix_multiply.cu
```

### Agent自动执行

#### 步骤1: 分析 (加载 cuda-analyzer skill)
```
🔍 Loading cuda-analyzer skill...
📖 Reading kernel file: matrix_multiply.cu
📊 Analyzing bottlenecks...
✅ Analysis complete

报告：
- Critical: Uncoalesced memory access (预期影响: 10x)
- Important: Low shared memory usage (预期影响: 3x)
- Minor: Suboptimal block size (预期影响: 1.2x)

💾 Saved to: profiles/matrix_multiply_analysis.md
```

#### 步骤2: 优化 (加载 cuda-optimizer skill)
```
🛠️ Loading cuda-optimizer skill...
📋 Reviewing analysis report...
🔄 Generating optimized variants...

✅ Created: population/active/kernel_v01.cu
   Strategy: Memory optimization (shared memory tiling)
   Expected speedup: 10-30x

✅ Created: population/active/kernel_v02.cu
   Strategy: Compute optimization (register tiling)
   Expected speedup: 2-4x

✅ Created: population/active/kernel_v03.cu
   Strategy: Architecture-specific (tensor cores)
   Expected speedup: 20-50x
```

#### 步骤3: 验证 (加载 cuda-verifier skill)
```
🧪 Loading cuda-verifier skill...
✓ Testing kernel_v01: PASS (2.4x faster)
✓ Testing kernel_v02: PASS (1.8x faster)
✓ Testing kernel_v03: PASS (18.5x faster)

📊 Comparison:
   v00 (baseline): 45.2 ms
   v01 (memory): 18.7 ms (2.4x)
   v02 (compute): 25.1 ms (1.8x)
   v03 (tensor): 2.44 ms (18.5x)

🎯 Recommendation: Promote kernel_v03 to production
```

## 示例2: 只分析瓶颈

### 用户输入
```
Analyze this CUDA kernel for performance bottlenecks
```

### Agent执行
```
🔍 Loading cuda-analyzer skill...
📖 Analyzing kernel...

# 性能瓶颈分析报告

## 内存访问问题
❌ 未合并的全局内存访问
   - 位置: kernel.cu:23
   - 问题: 跨步访问模式
   - 影响: 带宽降低15x

⚠️ 缺少共享内存使用
   - 位置: kernel.cu:17-20
   - 问题: 重复访问全局内存
   - 影响: 延迟增加10x

## 计算效率问题
⚠️ Warp divergence
   - 位置: kernel.cu:31
   - 问题: if-else分支
   - 影响: 效率降低30%

## 建议优先级
1. 实现共享内存分块 (预期提升: 10x)
2. 改进内存合并 (预期提升: 1.5x)
3. 消除分支分歧 (预期提升: 1.3x)

预期总体提升: 15-20x
```

## 示例3: 继续优化特定版本

### 用户输入
```
Continue optimizing kernel_v02, focus on reducing register spills
```

### Agent执行
```
🛠️ Loading cuda-optimizer skill...
📋 Reading kernel_v02.cu...
🎯 Focus: Reduce register spills

分析结果:
- 当前寄存器使用: 64 registers/thread
- 最大可用: 255 registers/thread
- Spills detected: Yes

优化策略:
1. 简化计算表达式
2. 减少局部变量
3. 使用__restrict__修饰符

✅ Created: population/active/kernel_v04.cu
优化:
- 减少寄存器使用: 64 → 43 registers/thread
- 消除register spills
- Occupancy: 25% → 75%

预期提升: 1.5-2x (对于compute-bound场景)
```

## 示例4: 验证和对比

### 用户输入
```
Verify and compare kernel_v01, v02, v03
```

### Agent执行
```
🧪 Loading cuda-verifier skill...
📊 Running comprehensive tests...

## 正确性验证
✅ v01: All tests passed (max error: 1.2e-6)
✅ v02: All tests passed (max error: 0.8e-6)
✅ v03: All tests passed (max error: 2.1e-6)

## 性能对比
| Version | Strategy | Time | Speedup | Bandwidth |
|---------|----------|------|---------|-----------|
| v00 | Baseline | 45.2ms | 1.0x | 12 GB/s |
| v01 | Memory | 18.7ms | 2.4x | 28 GB/s |
| v02 | Compute | 25.1ms | 1.8x | 21 GB/s |
| v03 | Tensor | 2.44ms | 18.5x | 210 GB/s |

## 瓶颈分析
- v00: Memory bandwidth bound (12 GB/s vs 936 GB/s peak)
- v01: Memory bandwidth bound (28 GB/s, 3% of peak)
- v02: Compute bound (limited by instruction parallelism)
- v03: Well-balanced (efficiently using tensor cores)

## 推荐
🥇 First place: kernel_v03 (18.5x speedup)
   最佳选择，除非有精度要求

🥈 Second place: kernel_v01 (2.4x speedup)
   备选方案，当tensor core不可用时

🥉 Third place: kernel_v02 (1.8x speedup)
   适合compute-bound场景
```

## 示例5: 针对特定硬件优化

### 用户输入
```
Optimize this kernel for RTX 4090
```

### Agent执行
```
🛠️ Loading cuda-optimizer skill...
🖥️ Target hardware: RTX 4090

硬件特性:
- Compute Capability: 8.9
- Peak Bandwidth: 1008 GB/s
- Tensor Cores: FP16/BF16/TF32
- L2 Cache: 72 MB
- Shared Memory/SM: 228 KB

优化策略:
1. 启用tensor core (WMMA API)
2. 使用更大的shared memory配置
3. 优化L2 cache利用率
4. 调整block size以最大化occupancy

✅ Created: population/active/kernel_v05_rtx4090.cu

优化内容:
- 使用WMMA 16x16x16矩阵乘
- 配置shared memory: 164 KB per SM
- Block size: 256 threads (optimal for RTX 4090)
- 启用fast math

预期性能:
- Theoretical peak: 82 TFLOPS (FP16)
- Expected: 30-40 TFLOPS (37-49% efficiency)
- Speedup vs baseline: 25-35x
```

## 示例6: 迭代改进

### 对话流程

**用户**: "Optimize matrix_multiply.cu"
**Agent**: [生成v01, v02, v03]

**用户**: "v03 is fastest but I'm concerned about numerical accuracy"
**Agent**: "Running detailed numerical analysis...

分析结果:
- v03 uses tensor cores (FP16 accumulation)
- Max error increased: 1.2e-6 → 2.1e-6
- Still within typical tolerance (1e-5)

建议:
- 如果需要更高精度，考虑v01 (FP32 throughout)
- 或创建混合精度版本"

**用户**: "Create a mixed-precision version"
**Agent**: "✅ Created: population/active/kernel_v04_mixed.cu
策略: Mixed precision (FP32 accumulation)
预期: 保持精度，接近v03性能"

## 实际使用建议

### 初次使用
```bash
# 从简单任务开始
"Analyze my CUDA kernel for bottlenecks"

# 理解分析结果后再优化
"Optimize based on the analysis, focusing on top bottleneck"
```

### 生产环境
```bash
# 完整验证流程
"Optimize, verify, and provide detailed report"

# 对比多个版本
"Compare all variants and recommend best one for my hardware"
```

### 学习目的
```bash
# 理解每个优化
"Optimize and explain each step in detail"

# 查看应用的模式
"What optimization patterns did you apply?"
```

## 常见使用模式

### 模式1: 逐步优化
```
1. 分析 → 理解瓶颈
2. 优化 → 生成候选
3. 验证 → 选择最佳
4. 迭代 → 继续改进
```

### 模式2: 目标导向
```
- "Optimize for memory bandwidth"
- "Optimize for compute efficiency"
- "Optimize for low latency"
- "Optimize for [specific GPU]"
```

### 模式3: 约束驱动
```
- "Optimize but keep it under 100 registers"
- "Optimize without using tensor cores"
- "Optimize for maximum accuracy"
```

## 输出文件位置

```
population/active/
├── kernel_v00.cu        # 原始版本
├── kernel_v01.cu        # 优化版本1
├── kernel_v02.cu        # 优化版本2
└── kernel_v03.cu        # 优化版本3

profiles/
└── kernel_v00_analysis.md  # 分析报告

benchmarks/
└── comparison_report.md    # 性能对比
```

---

这些示例展示了CUDA Optimizer Agent的强大功能和灵活性。关键是：**用自然语言描述需求，Agent会自动完成复杂的优化流程**。
