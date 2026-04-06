# NPU 优化指南

## 🎯 适合NPU的Kernel类型

### 最佳candidate
- ✅ 神经网络算子（卷积、矩阵乘法）
- ✅ 深度学习推理
- ✅ 张量运算
- ✅ 数据并行计算

### 不太适合
- ❌ 过度分支的逻辑
- ❌ 串行依赖的算法
- ❌ 小规模计算（overhead大）

## 🚀 使用步骤

### 1. 准备kernel文件

```cpp
// my_kernel.cpp (CANN/HiAI API)
#include "hccl/hccl.h"
#include "graph/tensor.h"

extern "C" __global__ __launch_ykernel__ void my_kernel(
    const void* input, void* output, int size) {
    // 你的NPU计算逻辑
    // 使用HiAI API或CANN算子
}
```

### 2. 在Claude Code中启动

```bash
cd tests/npu
claude-code
```

然后说：
```
Use npu-orchestrator to optimize my_kernel.cpp
```

### 3. 查看结果

优化完成后，检查：
```
population/active/          # 最佳变体
benchmarks/                 # 性能报告
state/population.json       # 种族状态
```

## 📊 预期性能提升

| Kernel类型 | 典型加速 | 优化技术 |
|-----------|---------|----------|
| Conv2D | 2-5x | UB tiling, pipeline |
| MatMul | 3-8x | Cube unit, vectorization |
| Pooling | 1.5-3x | Memory optimization |
| Activation | 1.2-2x | Vector ops |

## 🔧 常见优化技术

### Memory Optimization
- **UB tiling**: Unified Buffer分块管理
- **GM batching**: Global Memory批量传输
- **AICORE cache**: 利用AI Core本地缓存

### Compute Optimization
- **Cube unit**: 矩阵运算加速
- **Vector unit**: 向量运算并行
- **Pipeline overlap**: 计算与DMA重叠

### Buffer Management
- **Double buffering**: 隐藏延迟
- **Ping-pong buffers**: 并行执行
- **Memory pool**: 复用buffer

## 📖 示例

### 卷积优化

```bash
cd tests/npu
Use npu-orchestrator to optimize conv2d.cpp
```

**预期结果**：
- 3-4代迭代
- 3-5x加速
- 主要优化：UB tiling, pipeline overlap

### 矩阵乘法

```bash
cd tests/npu
Use npu-orchestrator to optimize matmul.cpp
```

**预期结果**：
- 4-5x加速
- 主要优化：Cube unit, vectorization

## 🔨 NPU开发工具链

### 编译工具
- **CANN** (Compute Architecture for Neural Networks)
- **HiAI SDK**
- **Ascend Toolkit**

### 性能分析
- **MSProf**: NPU性能分析工具
- **CANN Profiler**: 算子性能分析
- **HiAI Studio**: 可视化分析

### 硬件平台
- **Atlas 200** (Edge inference)
- **Atlas 300** (Edge inference)
- **Atlas 900** (Data center training)

## ⚠️ 注意事项

1. **平台相关**：不同Ascend芯片优化策略不同
2. **内存限制**：UB大小有限制（通常几MB）
3. **对齐要求**：数据需要特定对齐
4. **API版本**：CANN版本影响可用算子

## 📊 NPU vs CUDA优化对比

| 方面 | CUDA | NPU |
|------|------|-----|
| 目标加速 | 100x | 10x |
| 最大代数 | 10 | 5 |
| 内存模型 | Shared/Global | UB/GM/AICORE |
| 并行单位 | Warp (32 threads) | AI Core (vector) |
| 优化重点 | Memory coalescing | Pipeline overlap |

## 🔗 参考资源

- [CANN开发指南](https://www.huaweicloud.com/en/product/cann)
- [HiAI SDK文档](https://www.huaweicloud.com/en/product/HiAI)
- [Ascend开发者社区](https://www.hiascend.com/)

---

**注意**：NPU优化需要具体的硬件平台。确保你有对应的NPU设备（如华为Atlas系列）。
