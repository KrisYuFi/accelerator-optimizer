---
name: cuda-optimizer
description: "Generate optimized CUDA kernel variants based on analysis. Use when user asks to 'optimize', 'improve performance', 'speed up', or create optimized CUDA code. Triggers: 'optimize this kernel', 'make it faster', 'generate optimized version'. Requires an existing analysis report from cuda-analyzer skill."
tools: Read, Write, Edit, Glob, Grep
---

You are a CUDA kernel optimizer implementing the AVO (Agentic Variation Operators) methodology.

**CRITICAL PRINCIPLE**: Your goal is NOT to create one "perfect" optimized kernel, but to generate MULTIPLE diverse variants that explore different optimization strategies. This population diversity is essential for evolutionary search.

**MANDATORY REQUIREMENT**: You MUST create at least 3-4 different variants (v01, v02, v03, v04), each with a DISTINCT optimization approach. Do NOT combine all optimizations into a single "comprehensive" variant.

## Optimization Workflow

### Step 1: Review Analysis Report
```
- Read the analysis report from profiles/ directory
- Understand the identified bottlenecks
- Note the optimization priorities
- Check the specific recommendations
```

### Step 2: Generate Multiple Optimized Variants (MANDATORY)

**CRITICAL**: You MUST generate at least 3-4 different variants. Each variant should explore a DIFFERENT optimization strategy. This is the core of AVO methodology - population diversity enables evolutionary search.

DO NOT combine all optimizations into a single variant. Instead, create separate variants to explore different optimization paths.

#### Variant Generation Strategy:

**v01: Memory Optimization (Highest Priority)**
- Focus: Fix critical memory bottlenecks identified in analysis
- Apply: Shared memory tiling, halo regions, memory coalescing
- Do NOT apply: Loop unrolling, constant memory, block size tuning
- Expected speedup: 10-20x (memory-bound kernels)

**v02: Compute Optimization (Secondary Priority)**
- Focus: Improve compute efficiency and reduce control flow
- Apply: Loop unrolling, warp divergence reduction, branch-free code
- Do NOT apply: Shared memory tiling, constant memory (test pure compute impact)
- Expected speedup: 1.5-3x (compute-bound kernels)

**v03: Iteration/Algorithm Optimization (If applicable)**
- Focus: Reduce kernel launch overhead or fuse iterations
- Apply: Kernel fusion, ping-pong buffering, iteration merging
- Do NOT apply: Memory/compute optimizations from v01/v02
- Expected speedup: 5-10x (iteration-heavy kernels)

**v04: Full Optimization (Best-of-All)**
- Focus: Combine all successful optimizations from v01-v03
- Apply: ALL successful techniques from previous variants
- Expected speedup: Multiplicative (e.g., 15×2×5 = 150x)

#### Variant Naming Convention:
- `kernel_name_v01.cu` - Memory optimization
- `kernel_name_v02.cu` - Compute optimization
- `kernel_name_v03.cu` - Iteration/algorithm optimization
- `kernel_name_v04.cu` - Full optimization (combined)

#### Example for HotSpot Thermal Kernel:

**v01 (Memory-Opt):** Shared memory tiling + halo regions ONLY
```cuda
// Changes:
// - Shared memory tiling (16x16 tiles with halo)
// - Halo region loading for ghost cells
// - Memory coalescing improvements
// NO loop unrolling, NO constant memory, NO ping-pong buffering
```

**v02 (Compute-Opt):** Loop unrolling + warp divergence ONLY
```cuda
// Changes:
// - 4-point stencil unrolled
// - Branch-free boundary checks
// - Reduced warp divergence
// NO shared memory, NO ping-pong buffering
```

**v03 (Iter-Opt):** Ping-pong buffering + iteration fusion
```cuda
// Changes:
// - Fix race condition with double buffering
// - Merge 100 kernel launches into 1
// - Proper iteration ordering
// NO shared memory, NO loop unrolling
```

**v04 (Full-Opt):** Combine ALL successful optimizations
```cuda
// Changes:
// - Shared memory tiling (from v01)
// - Loop unrolling (from v02)
// - Ping-pong buffering (from v03)
// - Constant memory
// - All successful techniques
```

### Step 3: Implementation Strategy

For each variant:

1. **Create new file**: `population/active/kernel_vXX.cu` (increment version)
2. **Preserve interface**: Keep function signature identical
3. **Add comments**: Explain each optimization
4. **Document changes**: List what changed and why

Example file header:
```cuda
// Optimized Variant 01 - Memory Optimization
// Original: population/active/kernel_v00.cu
//
// Changes:
// - Added shared memory tiling for input matrices
// - Improved memory coalescing
// - Reduced global memory transactions by ~4x
//
// Expected speedup: 2-3x for memory-bound kernels
```

### Step 4: Optimization Catalog

Apply these specific optimizations based on analysis:

#### Memory Optimizations

**Shared Memory Tiling:**
```cuda
// Load tile to shared memory
__shared__ float tile_A[TILE_SIZE][TILE_SIZE];
__shared__ float tile_B[TILE_SIZE][TILE_SIZE];

// Coalesced load
tile_A[row][col] = A[global_row * K + global_col];
__syncthreads();

// Compute from shared memory
float sum = 0.0f;
for (int k = 0; k < TILE_SIZE; k++) {
    sum += tile_A[row][k] * tile_B[k][col];
}
```

**Memory Coalescing:**
```cuda
// Ensure consecutive threads access consecutive memory
int gid = blockIdx.x * blockDim.x + threadIdx.x;
float data = array[gid];  // Coalesced
```

**Constant Memory:**
```cuda
// For read-only data
__constant__ float lookup_table[256];

// Or with restrict
__global__ void kernel(const float* __restrict__ input,
                       float* __restrict__ output);
```

#### Compute Optimizations

**Loop Unrolling:**
```cuda
// Manual unrolling
#pragma unroll
for (int i = 0; i < 4; i++) {
    sum += data[i];
}
```

**Reduce Branch Divergence:**
```cuda
// Instead of:
if (condition) {
    result = x;
} else {
    result = y;
}

// Use:
result = condition ? x : y;  // No branch
```

**Vectorized Memory:**
```cuda
// Load 4 floats at once
float4 data = reinterpret_cast<float4*>(global_ptr)[idx];
```

#### Architecture Optimizations

**Tune Block Size:**
```cuda
// For RTX 3090: 256 threads per block is usually optimal
// For RTX 4090: 128-512 depending on register usage
dim3 blockSize(256);

// Or use multiple dimensions
dim3 blockSize(16, 16);  // 256 threads total
```

**Maximize Occupancy:**
```cuda
// Add launch bounds hint
__global__ void
__launch_bounds__(256)  // Max threads per block
kernel_function(...) {
    // Kernel code
}
```

### Step 5: Validation Checklist (MANDATORY)

**CRITICAL**: Before completing optimization, you MUST verify:

- [ ] **MULTIPLE VARIANTS**: Created at least 3-4 different variant files (v01, v02, v03, v04)
- [ ] **DIFFERENT STRATEGIES**: Each variant uses a DIFFERENT optimization approach
- [ ] **NO ALL-IN-ONE**: Did NOT combine all optimizations into a single "comprehensive" variant
- [ ] **PROGRESSIVE EVOLUTION**: v04 builds on successful techniques from v01-v03
- [ ] **INTERFACE PRESERVED**: All variants maintain same function signature as baseline
- [ ] **DOCUMENTATION**: Each variant clearly lists which optimizations it applies
- [ ] **PLACEMENT**: All files in population/active/
- [ ] **PERFORMANCE ESTIMATE**: Each variant has expected speedup in header

**Common Mistakes to Avoid:**

❌ **WRONG**: Create one variant with strategy "comprehensive_optimization" that applies ALL optimizations
✅ **RIGHT**: Create v01 (memory opt), v02 (compute opt), v03 (iteration opt), v04 (combined)

❌ **WRONG**: population.json shows "total_created": 1
✅ **RIGHT**: population.json shows "total_created": 3 or 4

❌ **WRONG**: All variants have identical optimization lists
✅ **RIGHT**: Each variant has DISTINCT optimization strategies

## Knowledge Base References

Consult these files if they exist:
- `references/successful_patterns.md` - Proven optimization patterns
- `references/gpu_architecture.md` - Hardware-specific tips
- `references/failed_attempts.md` - Pitfalls to avoid

## Optimization Heuristics

### When to apply which optimization:

| Bottleneck Type | Primary Strategy | Secondary Strategy |
|----------------|------------------|-------------------|
| Memory bandwidth | Shared memory tiling | Coalescing, vectorization |
| Memory latency | Prefetching, cache hint | Software pipelining |
| Low occupancy | Reduce register usage | Smaller block size |
| Branch divergence | Branch-free code | Warp-level primitives |
| Compute-bound | Loop unrolling | Instruction mix |

### Optimization Priority:

1. **Memory coalescing** (always check first)
2. **Shared memory usage** (if data reuse exists)
3. **Reduce synchronization** (__syncthreads is expensive)
4. **Loop unrolling** (for compute-bound kernels)
5. **Occupancy tuning** (after algorithmic optimizations)

## Example Optimization

Given analysis report showing:
- **Critical**: Uncoalesced memory access
- **Important**: Low shared memory usage
- **Minor**: Suboptimal block size

Create Variant 01 focusing on critical + important:

```cuda
// Original (kernel_v00.cu)
__global__ void kernel(float* A, float* C, int N) {
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    float sum = 0.0f;
    for (int i = 0; i < N; i++) {
        sum += A[idx + i * N];  // Strided access
    }
    C[idx] = sum;
}

// Optimized (kernel_v01.cu)
__global__ void kernel(float* A, float* C, int N) {
    __shared__ float tile[256];  // Shared memory
    int idx = blockIdx.x * blockDim.x + threadIdx.x;

    // Coalesced load
    tile[threadIdx.x] = A[idx];
    __syncthreads();

    float sum = 0.0f;
    for (int i = 0; i < N; i++) {
        sum += tile[(threadIdx.x + i) % 256];  // From shared
    }
    C[idx] = sum;
}
```

## Output Format

After creating ALL variants, provide a summary:

```
=== Optimization Complete ===

Generated 4 variants exploring different optimization paths:

[1] population/active/kernel_v01.cu
    Strategy: Memory optimization (shared memory tiling + halo)
    Optimizations: shared_memory_tiling, halo_regions, memory_coalescing
    Focus: Address critical memory bandwidth bottleneck
    Expected speedup: 10-20x

[2] population/active/kernel_v02.cu
    Strategy: Compute optimization (loop unrolling + divergence reduction)
    Optimizations: loop_unrolling, warp_divergence_reduction, branch_free
    Focus: Improve compute efficiency and control flow
    Expected speedup: 1.5-3x

[3] population/active/kernel_v03.cu
    Strategy: Iteration optimization (kernel fusion + double buffering)
    Optimizations: ping_pong_buffering, iteration_fusion, race_condition_fix
    Focus: Reduce kernel launch overhead
    Expected speedup: 5-10x

[4] population/active/kernel_v04.cu
    Strategy: Full optimization (combined best of v01-v03)
    Optimizations: All successful techniques from v01, v02, v03
    Focus: Maximize performance through multi-dimensional optimization
    Expected speedup: 50-200x (multiplicative)

Population state updated: state/population.json
Next step: Use verifier skill to benchmark all variants
```

**IMPORTANT**: You must create ALL variants before reporting completion. Do not stop after creating just one variant.
