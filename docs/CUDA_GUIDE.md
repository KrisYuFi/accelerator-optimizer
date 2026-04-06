# CUDA 优化指南

## 🎯 适合CUDA的Kernel类型

### 最佳candidate
- ✅ Stencil计算（如HotSpot热模拟）
- ✅ 矩阵运算
- ✅ 卷积操作
- ✅ 图像处理
- ✅ 科学计算

### 不太适合
- ❌ 已经高度优化的库函数
- ❌ 内存带宽受限的简单操作
- ❌ 过于复杂的逻辑（分支太多）

## 🚀 使用步骤

### 1. 准备kernel文件

```cuda
// my_kernel.cu
__global__ void my_kernel(float* input, float* output, int size) {
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    if (idx < size) {
        // 你的计算逻辑
        output[idx] = input[idx] * 2.0f;
    }
}
```

### 2. 在Claude Code中启动

```bash
cd tests/cuda
claude-code
```

然后说：
```
Use cuda-orchestrator to optimize my_kernel.cu
```

### 3. 查看结果

优化完成后，检查：
```
population/active/          # 最佳变体
benchmarks/                 # 性能报告
state/population.json       # 种群状态
```

## 📊 预期性能提升

| Kernel类型 | 典型加速 | 优化技术 |
|-----------|---------|----------|
| Stencil | 2-10x | Shared memory, fusion |
| Matrix mul | 5-50x | Tiling, vectorization |
| Convolution | 3-20x | Shared memory, unrolling |
| Reduction | 10-100x | Shared memory, warp shuffle |

## 🔧 常见优化技术

### Memory Optimization
- **Shared memory tiling**: 减少全局内存访问
- **Memory coalescing**: 合并内存访问
- **Halo regions**: 边界数据处理

### Compute Optimization
- **Loop unrolling**: 减少分支开销
- **Warp divergence elimination**: 避免线程分歧
- **Instruction-level parallelism**: ILP优化

### Iteration Optimization
- **Kernel fusion**: 合并多次kernel调用
- **Double buffering**: 隐藏延迟
- **Pipeline overlap**: 计算与内存传输重叠

## 📖 示例

### HotSpot热模拟

```bash
cd tests/cuda
Use cuda-orchestrator to optimize hotspot_thermal.cu
```

**结果**：
- 3代迭代
- 3.63x加速
- 主要优化：kernel fusion, shared memory tiling

### 矩阵乘法

```bash
cd tests/cuda
Use cuda-orchestrator to optimize matrix_multiply.cu
```

**预期**：
- 5-10x加速
- 主要优化：shared memory tiling, register blocking

## ⚠️ 注意事项

1. **确保正确性**：优化后必须验证结果正确
2. **实际benchmark**：理论加速≠实际加速
3. **硬件相关**：不同GPU架构优化策略不同
4. **收敛条件**：通常3-5代足够，不必强求100x

## 🔗 参考资源

- [CUDA Best Practices Guide](https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/)
- [NVidia Optimizing CUDA](https://developer.nvidia.com/how-optimize-cuda-kernels)
