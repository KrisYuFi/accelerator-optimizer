# CUDA Best Practices for Performance Analysis

## Memory Access Patterns

### Coalesced Access
**Definition**: Consecutive threads access consecutive memory addresses

**Good Pattern**:
```cuda
int tid = blockIdx.x * blockDim.x + threadIdx.x;
float data = array[tid];  // Threads 0,1,2,3... access locations 0,1,2,3...
```

**Bad Pattern**:
```cuda
int tid = blockIdx.x * blockDim.x + threadIdx.x;
float data = array[tid * 16];  // Strided by 16, uncoalesced
```

**Impact**: Uncoalesced access can reduce bandwidth by 10-30x

### Shared Memory Bank Conflicts
**Definition**: Multiple threads access different addresses in the same memory bank simultaneously

**Good Pattern**:
```cuda
// Padding to avoid bank conflicts
__shared__ float tile[32][33];  // 33 instead of 32
int row = threadIdx.y;
int col = threadIdx.x;
float data = tile[row][col];  // No bank conflicts
```

**Bad Pattern**:
```cuda
__shared__ float tile[32][32];
int row = threadIdx.y;
int col = threadIdx.x;
float data = tile[row][col];  // Bank conflicts on warp access
```

**Impact**: Bank conflicts can reduce shared memory bandwidth by factor of 2-8

## Occupancy Calculation

### Formula
```
Occupancy = (Active Warps / Maximum Warps) × 100%

Where:
- Active Warps = min(Maximum Warps,
                    Blocks per SM × Warps per Block)
- Limited by: Registers per SM, Shared memory per SM, Max blocks per SM
```

### RTX 3090 Limits
- Max threads per SM: 1536
- Max warps per SM: 48
- Max blocks per SM: 32
- Max registers per SM: 65536
- Max shared memory per SM: 48KB (configurable to 164KB)

### Occupancy Guidelines
- **75-100%**: Excellent
- **50-75%**: Good
- **25-50%**: Acceptable but could be improved
- **<25%**: Poor - likely leaving performance on table

## Compute vs Memory Bound

### How to Determine
```cuda
// Theoretical peak values (RTX 3090)
float peak_bandwidth = 936 GB/s;  // Memory bandwidth
float peak_compute = 35.58 TFLOPS;  // FP32 compute

// Actual kernel performance
float actual_bandwidth = (bytes_read + bytes_written) / time;
float actual_compute = (operations) / time;

// Determine bound
float memory_intensity = actual_bandwidth / peak_bandwidth;
float compute_intensity = actual_compute / peak_compute;

if (memory_intensity < compute_intensity) {
    // Memory bound
} else {
    // Compute bound
}
```

### Optimization Strategy
**Memory Bound**: Focus on memory access patterns, shared memory, coalescing
**Compute Bound**: Focus on loop unrolling, instruction mix, occupancy

## Common Bottlenecks

### 1. Low Occupancy
**Symptoms**:
- High register or shared memory usage
- Few blocks scheduled per SM

**Solutions**:
- Reduce register usage (simplify code, use __launch_bounds__)
- Reduce shared memory usage
- Increase block size (if registers permit)

### 2. Memory Bandwidth Saturation
**Symptoms**:
- High DRAM utilization
- Low compute intensity

**Solutions**:
- Use shared memory tiling
- Improve coalescing
- Use constant/texture memory
- Reduce memory traffic

### 3. Thread Divergence
**Symptoms**:
- Branches within warp
- Conditional execution on threadIdx

**Solutions**:
- Restructure conditionals
- Use warp-level primitives
- Branch-free code

### 4. Poor Instruction Mix
**Symptoms**:
- Imbalanced float/int operations
- Too many transcendentals

**Solutions**:
- Replace expensive operations (pow -> multiply)
- Use fast math intrinsics (__sinf, expf)
- Balance operation types

## Profiling Commands

### Nsight Compute
```bash
# Basic profile
ncu --target-processes all ./your_program

# Detailed memory analysis
ncu --metrics l1tex__t_sectors_pipe_lsu_mem_global_op_ld.sum \
    --metrics l1tex__t_sectors_pipe_lsu_mem_global_op_st.sum \
    ./your_program

# Occupancy analysis
ncu --metrics sm__warps_active.avg.per_cycle_active \
    ./your_program
```

### Nsight Systems
```bash
# Timeline view
nsys profile --stats=true ./your_program

# CUDA trace
nsys profile --trace=cuda ./your_program
```

## Code Analysis Checklist

When analyzing a kernel, check:

- [ ] Memory access pattern (coalesced?)
- [ ] Shared memory usage (bank conflicts?)
- [ ] Thread divergence (branches?)
- [ ] Occupancy calculation
- [ ] Register usage (spills?)
- [ ] Synchronization points (excessive?)
- [ ] Memory transactions (efficient?)
- [ ] Instruction mix (balanced?)
- [ ] Data type usage (appropriate?)
- [ ] Block/grid configuration (optimal?)

## Quick Analysis Heuristics

### Memory Efficiency
- **Excellent**: >80% of peak bandwidth
- **Good**: 50-80% of peak
- **Poor**: <50% of peak

### Compute Efficiency
- **Excellent**: >60% of peak FLOPS
- **Good**: 30-60% of peak
- **Poor**: <30% of peak

### Occupancy
- **Excellent**: >75%
- **Good**: 50-75%
- **Poor**: <50%

## Reference Implementations

### Matrix Multiplication Baselines
- **Naïve**: Simple triple loop (~10 GFLOPS on RTX 3090)
- **Shared memory**: Tiled optimization (~3000 GFLOPS)
- **Tensor cores**: WMMA optimization (~15000 GFLOPS)

### Reduction Patterns
- **Naïve**: Parallel reduction with bank conflicts
- **Optimized**: Shared memory, loop unrolling
- **Warp shuffle**: Use __shfl_down_sync
