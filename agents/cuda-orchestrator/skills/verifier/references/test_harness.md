# CUDA Verification and Testing Guide

## Correctness Verification

### Basic Verification Framework

```python
# verify_correctness.py
import numpy as np
import subprocess
import ctypes

def compile_kernel(kernel_file):
    """Compile CUDA kernel to PTX"""
    subprocess.run([
        'nvcc', '-ptx', kernel_file,
        '-o', 'kernel.ptx',
        '-arch=sm_70'  # Adjust for your GPU
    ], check=True)

def run_cuda_kernel(kernel_file, input_data):
    """Run CUDA kernel and return result"""
    # This is a simplified example
    # In practice, use PyCUDA or write a C++ test harness
    pass

def compare_outputs(ref_output, opt_output, tolerance=1e-5):
    """Compare two outputs within tolerance"""
    ref = np.array(ref_output)
    opt = np.array(opt_output)

    max_abs_error = np.max(np.abs(ref - opt))
    max_rel_error = np.max(np.abs(ref - opt) / (np.abs(ref) + 1e-10))

    passed = max_abs_error < tolerance

    return {
        'passed': passed,
        'max_abs_error': max_abs_error,
        'max_rel_error': max_rel_error
    }
```

### Test Case Generation

```python
def generate_test_cases():
    """Generate diverse test cases"""
    test_cases = []

    # Small sizes (edge cases)
    test_cases.append({'size': 1, 'pattern': 'zeros'})
    test_cases.append({'size': 2, 'pattern': 'ones'})
    test_cases.append({'size': 16, 'pattern': 'sequential'})

    # Medium sizes (typical)
    test_cases.append({'size': 1024, 'pattern': 'random'})
    test_cases.append({'size': 2048, 'pattern': 'random'})

    # Large sizes (stress test)
    test_cases.append({'size': 8192, 'pattern': 'random'})

    # Special patterns
    test_cases.append({'size': 1024, 'pattern': 'alternating'})
    test_cases.append({'size': 1024, 'pattern': 'exponential'})

    return test_cases

def generate_data(size, pattern):
    """Generate data with specific pattern"""
    if pattern == 'zeros':
        return np.zeros(size, dtype=np.float32)
    elif pattern == 'ones':
        return np.ones(size, dtype=np.float32)
    elif pattern == 'sequential':
        return np.arange(size, dtype=np.float32)
    elif pattern == 'random':
        return np.random.randn(size).astype(np.float32)
    elif pattern == 'alternating':
        data = np.zeros(size, dtype=np.float32)
        data[::2] = 1.0
        data[1::2] = -1.0
        return data
    elif pattern == 'exponential':
        return np.exp(np.linspace(0, 5, size)).astype(np.float32)
```

## Performance Benchmarking

### Benchmark Template

```cpp
// benchmark.cu
#include <cuda_runtime.h>
#include <cstdio>
#include <vector>

#define WARMUP_RUNS 5
#define TIMED_RUNS 100

void benchmark_kernel(void (*kernel)(...), ...) {
    cudaEvent_t start, stop;
    cudaEventCreate(&start);
    cudaEventCreate(&stop);

    // Warm-up runs
    for (int i = 0; i < WARMUP_RUNS; i++) {
        kernel<<<grid, block>>>(args...);
        cudaDeviceSynchronize();
    }

    // Timed runs
    cudaEventRecord(start);
    for (int i = 0; i < TIMED_RUNS; i++) {
        kernel<<<grid, block>>>(args...);
    }
    cudaEventRecord(stop);
    cudaDeviceSynchronize();

    float ms;
    cudaEventElapsedTime(&ms, start, stop);

    float avg_ms = ms / TIMED_RUNS;
    printf("Average time: %.3f ms\n", avg_ms);

    cudaEventDestroy(start);
    cudaEventDestroy(stop);
}
```

### Comprehensive Benchmark Script

```bash
#!/bin/bash
# benchmark.sh

KERNELS=("kernel_v00" "kernel_v01" "kernel_v02")
SIZES=(1024 2048 4096 8192)

for kernel in "${KERNELS[@]}"; do
    echo "Benchmarking $kernel"

    for size in "${SIZES[@]}"; do
        echo "  Size: $size"

        # Compile kernel
        nvcc -o benchmark_$kernel \
             kernels/${kernel}.cu \
             test_harness.cpp \
             -arch=sm_70

        # Run benchmark
        ./benchmark_$kernel $size

        # Parse output
        # Extract timing, bandwidth, etc.
    done

    echo ""
done
```

### Memory Bandwidth Calculation

```python
def calculate_bandwidth(kernel_time_ms, data_size_bytes):
    """Calculate effective memory bandwidth"""
    # Convert time to seconds
    time_s = kernel_time_ms / 1000.0

    # Calculate bandwidth
    bandwidth_gb_s = (data_size_bytes / time_s) / 1e9

    return bandwidth_gb_s

def analyze_efficiency(actual_bandwidth, peak_bandwidth):
    """Calculate efficiency relative to peak"""
    efficiency = (actual_bandwidth / peak_bandwidth) * 100

    print(f"Actual bandwidth: {actual_bandwidth:.2f} GB/s")
    print(f"Peak bandwidth: {peak_bandwidth:.2f} GB/s")
    print(f"Efficiency: {efficiency:.1f}%")

    if efficiency > 80:
        rating = "Excellent"
    elif efficiency > 60:
        rating = "Good"
    elif efficiency > 40:
        rating = "Fair"
    else:
        rating = "Poor"

    print(f"Rating: {rating}")
```

## Nsight Compute Analysis

### Key Metrics

```bash
# Memory bandwidth
ncu --metrics dram__throughput.avg.sum_of_per_sec_sec \
    ./your_program

# Compute throughput
ncu --metrics sm__pipe_tensor_cycles_active.avg.per_second \
    ./your_program

# Occupancy
ncu --metrics sm__warps_active.avg.per_cycle_active \
    ./your_program

# Memory efficiency
ncu --metrics l1tex__t_sectors_pipe_lsu_mem_global_op_ld.sum \
    --metrics l1tex__t_sectors_pipe_lsu_mem_global_op_st.sum \
    ./your_program
```

### Automated Profiling Script

```python
# profile_kernel.py
import subprocess
import json

def profile_kernel(kernel_executable):
    """Run Nsight Compute and extract metrics"""

    # Run profiling
    result = subprocess.run([
        'ncu',
        '--export', 'profile_report',
        '--mode', 'launch-only',
        kernel_executable
    ], capture_output=True, text=True)

    # Parse output (simplified)
    # In practice, parse the JSON output
    return result.stdout
```

## Common Verification Issues

### Issue 1: Floating Point Differences

**Problem**: Optimized kernel produces slightly different results

**Solution**: Use tolerance-based comparison
```python
def verify_with_tolerance(ref, opt, rel_tol=1e-5, abs_tol=1e-8):
    """Verify with relative and absolute tolerance"""
    rel_diff = np.abs(ref - opt) / (np.abs(ref) + 1e-10)
    abs_diff = np.abs(ref - opt)

    passed = np.all((rel_diff < rel_tol) | (abs_diff < abs_tol))
    max_rel = np.max(rel_diff)
    max_abs = np.max(abs_diff)

    return passed, max_rel, max_abs
```

### Issue 2: Race Conditions

**Problem**: Non-deterministic results across runs

**Detection**:
```python
def check_determinism(kernel_function, args, num_runs=10):
    """Run kernel multiple times and check consistency"""
    results = []

    for i in range(num_runs):
        result = kernel_function(*args)
        results.append(result)

    # Compare all runs
    for i in range(1, num_runs):
        if not np.array_equal(results[0], results[i]):
            print(f"Non-deterministic behavior detected!")
            print(f"Run 0 differs from Run {i}")
            return False

    return True
```

**Solution**: Add proper synchronization and check for shared memory conflicts

### Issue 3: Memory Leaks

**Detection**:
```bash
# Use cuda-memcheck
cuda-memcheck --leak-check full ./your_program

# Or compute-sanitizer for newer GPUs
compute-sanitizer --leak-check full ./your_program
```

**Solution**: Ensure proper cudaFree() calls

## Automated Testing Pipeline

### Complete Test Script

```python
# run_tests.py
import subprocess
import json
import numpy as np
from datetime import datetime

def test_kernel(kernel_path):
    """Complete test pipeline for a kernel"""

    print(f"\n{'='*60}")
    print(f"Testing: {kernel_path}")
    print(f"{'='*60}\n")

    results = {
        'kernel': kernel_path,
        'timestamp': datetime.now().isoformat(),
        'tests': []
    }

    # 1. Compilation test
    print("[1/5] Compiling kernel...")
    compile_result = compile_kernel(kernel_path)
    results['tests'].append({
        'name': 'Compilation',
        'passed': compile_result['success'],
        'output': compile_result['output']
    })

    if not compile_result['success']:
        print(f"✗ Compilation failed")
        return results

    print("✓ Compilation successful")

    # 2. Correctness tests
    print("\n[2/5] Running correctness tests...")
    test_cases = generate_test_cases()
    all_passed = True

    for i, test_case in enumerate(test_cases):
        result = run_correctness_test(kernel_path, test_case)
        results['tests'].append(result)

        status = "✓" if result['passed'] else "✗"
        print(f"  Test {i+1}: {status}")

        if not result['passed']:
            all_passed = False

    if not all_passed:
        print("✗ Correctness tests failed")
        return results

    print("✓ All correctness tests passed")

    # 3. Performance benchmark
    print("\n[3/5] Running performance benchmark...")
    perf_result = run_performance_benchmark(kernel_path)
    results['tests'].append(perf_result)

    print(f"  Average time: {perf_result['avg_time_ms']:.3f} ms")
    print(f"  Bandwidth: {perf_result['bandwidth_gb_s']:.2f} GB/s")

    # 4. Profiling
    print("\n[4/5] Running Nsight Compute profiling...")
    profile_result = profile_kernel_executable(kernel_path)
    results['tests'].append(profile_result)

    # 5. Final summary
    print("\n[5/5] Test Summary")
    print(f"  Compilation: ✓")
    print(f"  Correctness: ✓")
    print(f"  Performance: {perf_result['avg_time_ms']:.3f} ms")

    return results

def main():
    kernels = [
        'kernels/kernel_v00.cu',
        'kernels/kernel_v01.cu',
        'kernels/kernel_v02.cu'
    ]

    all_results = []

    for kernel in kernels:
        result = test_kernel(kernel)
        all_results.append(result)

    # Save results
    with open('test_results.json', 'w') as f:
        json.dump(all_results, f, indent=2)

    print("\n" + "="*60)
    print("All tests completed. Results saved to test_results.json")
    print("="*60)

if __name__ == '__main__':
    main()
```

## Quick Verification Checklist

For each kernel variant:

- [ ] Compiles without errors or warnings
- [ ] Runs without crashes
- [ ] Produces correct results for:
  - [ ] Small inputs (1, 2, 16 elements)
  - [ ] Medium inputs (1K, 2K elements)
  - [ ] Large inputs (8K+ elements)
- [ ] Handles edge cases:
  - [ ] Zero-sized input
  - [ ] Single element
  - [ ] Non-power-of-two sizes
- [ ] Performance measured and documented
- [ ] No memory leaks detected
- [ ] Results are deterministic
- [ ] Numerical accuracy within acceptable tolerance
- [ ] Comparison with baseline documented

## Success Criteria

A kernel variant is considered "verified" when:

1. ✅ All correctness tests pass (100%)
2. ✅ Performance is measured and repeatable (<5% variance)
3. ✅ No memory leaks or crashes
4. ✅ Results are deterministic across runs
5. ✅ Numerical accuracy is within acceptable tolerance
6. ✅ Performance improvement (or acceptable regression) is quantified
