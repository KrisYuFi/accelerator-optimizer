# Successful CUDA Optimization Patterns

## Pattern Categories

### 1. Shared Memory Tiling
**When to Use**: Data reuse in computation

**Classic Example**: Matrix Multiplication
```cuda
// Load tiles to shared memory
__shared__ float tile_A[TILE_SIZE][TILE_SIZE];
__shared__ float tile_B[TILE_SIZE][TILE_SIZE];

// Each thread loads one element
int row = blockIdx.y * TILE_SIZE + threadIdx.y;
int col = blockIdx.x * TILE_SIZE + threadIdx.x;

tile_A[threadIdx.y][threadIdx.x] = A[row * K + blockIdx.x * TILE_SIZE + threadIdx.x];
tile_B[threadIdx.y][threadIdx.x] = B[(blockIdx.x * TILE_SIZE + threadIdx.y) * N + col];
__syncthreads();

// Compute from shared memory
float sum = 0.0f;
#pragma unroll
for (int k = 0; k < TILE_SIZE; k++) {
    sum += tile_A[threadIdx.y][k] * tile_B[k][threadIdx.x];
}

// Write result
C[row * N + col] = sum;
```

**Speedup**: 10-100x depending on matrix size

### 2. Register Tiling
**When to Use**: Exploit thread-level parallelism

**Example**: Convolution
```cuda
// Each thread computes multiple outputs
float sum0 = 0.0f, sum1 = 0.0f, sum2 = 0.0f, sum3 = 0.0f;

for (int i = 0; i < K; i++) {
    float input_val = input[i];
    sum0 += input_val * kernel[0];
    sum1 += input_val * kernel[1];
    sum2 += input_val * kernel[2];
    sum3 += input_val * kernel[3];
}

// Write all four outputs
output[output_idx + 0] = sum0;
output[output_idx + 1] = sum1;
output[output_idx + 2] = sum2;
output[output_idx + 3] = sum3;
```

**Speedup**: 2-4x by better utilizing compute

### 3. Loop Unrolling
**When to Use**: Fixed iteration counts, independent iterations

**Example**:
```cuda
// Before
for (int i = 0; i < 8; i++) {
    sum += data[i];
}

// After (manual unrolling)
#pragma unroll
for (int i = 0; i < 8; i++) {
    sum += data[i];
}

// Or explicit:
sum += data[0] + data[1] + data[2] + data[3];
sum += data[4] + data[5] + data[6] + data[7];
```

**Speedup**: 1.2-2x for compute-bound kernels

### 4. Vectorized Memory Access
**When to Use**: Consecutive memory access

**Example**:
```cuda
// Scalar access (1 transaction per 4 bytes)
float x = ptr[idx];
float y = ptr[idx + 1];

// Vectorized access (1 transaction for 16 bytes)
float4 vec = reinterpret_cast<float4*>(ptr)[idx / 4];
float x = vec.x;
float y = vec.y;
```

**Speedup**: 2-4x reduction in memory transactions

### 5. Warp Shuffle Operations
**When to Use**: Data exchange within warp

**Example**: Reduction
```cuda
// Warp reduction using shuffle
float value = threadIdx.x < N ? data[threadIdx.x] : 0.0f;

// Shuffle-based reduction
for (int offset = 16; offset > 0; offset /= 2) {
    value += __shfl_down_sync(0xFFFFFFFF, value, offset);
}

if (threadIdx.x == 0) {
    warp_result[blockIdx.x] = value;
}
```

**Speedup**: 2-3x vs shared memory reduction

### 6. Constant Memory Caching
**When to Use**: Read-only data accessed by all threads

**Example**:
```cuda
// Declare constant memory
__constant__ float filter[256];

// In kernel
float val = filter[idx];  // Cached, broadcast to all threads
```

**Speedup**: 10-100x for read-only lookup tables

### 7. Texture Memory for Spatial Locality
**When to Use**: 2D spatial access patterns

**Example**: Image processing
```cuda
texture<float, 2D, cudaReadModeElementType> tex;

__global__ void process_image(float* output) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;

    // Texture fetch with hardware interpolation
    float val = tex2D(tex, x, y);
    output[y * width + x] = val * 2.0f;
}
```

**Speedup**: 2-5x for spatial locality

## Architecture-Specific Patterns

### RTX 30/40 Series: Tensor Cores
**When to Use**: Matrix multiply-accumulate operations

**Example**:
```cuda
// Use WMMA API for tensor cores
#include <mma.h>
using namespace nvcuda::wmma;

__global__ void tensor_core_kernel(...) {
    // Fragment layouts
    wmma::fragment<matrix_a, 16, 16, 16, half, wmma::row_major> a_frag;
    wmma::fragment<matrix_b, 16, 16, 16, half, wmma::row_major> b_frag;
    wmma::fragment<accumulator, 16, 16, 16, float> acc_frag;

    // Load matrix fragments
    wmma::load_matrix_sync(a_frag, a_ptr, 16);
    wmma::load_matrix_sync(b_frag, b_ptr, 16);
    wmma::fill_fragment(acc_frag, 0.0f);

    // Matrix multiply-accumulate
    wmma::mma_sync(acc_frag, a_frag, b_frag, acc_frag);

    // Store result
    wmma::store_matrix_sync(c_ptr, acc_frag, 16, wmma::mem_row_major);
}
```

**Speedup**: 5-10x vs standard shared memory implementation

### Volta/Turing: Independent Thread Scheduling
**When to Use**: Avoiding warp divergence

**Example**:
```cuda
// Old way (Pascal)
if (tid < N) {
    process();
}

// New way (Volta+)
// Each thread can mask independently
int mask = __activemask();
if (tid < N) {
    process();
}
```

## Optimization Heuristics

### Decision Tree

```
Is kernel memory bandwidth bound?
├─ Yes → Can you use shared memory for data reuse?
│   ├─ Yes → Apply shared memory tiling
│   └─ No → Improve coalescing, use vectorized loads
└─ No → Is kernel compute bound?
    ├─ Yes → Apply compute optimizations (unrolling, register tiling)
    └─ Mixed → Apply both, prioritize by bottleneck analysis
```

### Priority Order

1. **Memory coalescing** (always check first)
2. **Shared memory for data reuse** (if applicable)
3. **Reduce synchronization** (__syncthreads is expensive)
4. **Loop unrolling** (for compute-bound)
5. **Occupancy tuning** (after algorithmic optimization)

## Performance Expectations

### Matrix Multiplication (4096x4096)
- Naïve: 10 GFLOPS (0.03% of peak)
- Shared memory: 3,000 GFLOPS (8% of peak)
- Tensor cores: 15,000 GFLOPS (42% of peak)

### Reduction (10M elements)
- Naïve global: 1 GB/s
- Shared memory: 50 GB/s
- Warp shuffle: 100 GB/s

### Convolution (3x3 filter, 1K x 1K image)
- Naïve: 5 ms
- Shared memory: 0.5 ms (10x faster)
- Constant memory: 0.3 ms (16x faster)

## Common Pitfalls

### Don't Over-Optimize
```cuda
// Bad: More complex but not faster
__global__ void over_optimized(...) {
    // 100 lines of complex optimizations
    // But memory bandwidth is the real bottleneck
    // Net result: slower than simple version
}
```

### Don't Ignore Correctness
```cuda
// Bad: Fast but wrong
float sum = 0.0f;
#pragma unroll
for (int i = 0; i < 8; i++) {
    sum += data[i] * 0.99f;  // Changed coefficient!
}
// Original: sum += data[i] * 1.0f;
```

### Don't Trust Compiler Blindly
```cuda
// Compiler might not optimize this:
for (int i = 0; i < N; i++) {
    if (i < N) {  // Redundant check
        sum += data[i];
    }
}

// Better:
for (int i = 0; i < N; i++) {
    sum += data[i];
}
```

## Before/After Examples

### Example 1: Vector Addition
**Before**:
```cuda
__global__ void vec_add(float* a, float* b, float* c, int n) {
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    if (idx < n) {
        c[idx] = a[idx] + b[idx];
    }
}
```

**After** (already optimal - no improvement possible):
- Memory bandwidth bound
- Perfectly coalesced
- No data reuse
- This is the optimal implementation

### Example 2: Matrix Transpose
**Before** (uncoalesced writes):
```cuda
__global__ void transpose(float* in, float* out, int n) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;

    if (x < n && y < n) {
        out[y * n + x] = in[x * n + y];  // Uncoalesced write
    }
}
```

**After** (shared memory + coalesced):
```cuda
__global__ void transpose(float* in, float* out, int n) {
    __shared__ float tile[32][32];

    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;

    // Coalesced read
    if (x < n && y < n) {
        tile[threadIdx.y][threadIdx.x] = in[y * n + x];
    }
    __syncthreads();

    // Coalesced write
    x = blockIdx.y * blockDim.y + threadIdx.x;
    y = blockIdx.x * blockDim.x + threadIdx.y;

    if (x < n && y < n) {
        out[y * n + x] = tile[threadIdx.x][threadIdx.y];
    }
}
```

**Speedup**: 3-5x improvement

## When to Stop Optimizing

Stop when:
1. **Within 20% of theoretical peak** for the bottleneck resource
2. **Optimization effort > expected gain**
3. **Code becomes unmaintainable**
4. **Numerical stability degrades**
5. **Performance plateaus** across multiple optimization attempts

Remember: **Premature optimization is the root of all evil**. Profile first, optimize the actual bottleneck, measure the improvement.
