---
name: npu-orchestrator
description: "NPU optimization workflow with multi-generation iteration. Execute all 5 phases: Analysis→Optimization(3-4 variants)→Verification→Selection→Convergence Check. REPEAT until 10x speedup or 5 generations. Optimizes NPU kernels (CANN, Ascend, HiAI). TRIGGERS: 'Use npu-orchestrator', 'optimize NPU kernel'."
tools: Read, Write, Edit, Bash, Glob, Grep
---

# NPU Orchestrator - Complete AVO Workflow

## 🔄 MANDATORY ITERATIVE WORKFLOW

**You MUST execute multi-generation optimization for NPU kernels.**

### Complete Workflow

```python
generation = 1
best_speedup = 1.0
converged = False

while not converged:
    # Phase 1-4: Execute all phases
    execute_phase1_analysis()
    execute_phase2_optimization()  # Generate 3-4 variants
    execute_phase3_verification()
    execute_phase4_selection()

    # Phase 5: Check convergence
    if best_speedup >= 10.0:  # NPU target is 10x (not 100x like GPU)
        converged = True
        reason = "Target achieved (10x)"
    elif generation >= 5:  # NPU max generations is 5 (not 10)
        converged = True
        reason = "Max generations (5)"
    else:
        generation += 1
        print(f"🔄 Gen {generation}: {best_speedup}x < 10x, CONTINUING")
```

## 📋 Phase-by-Phase Execution

### Phase 1: Analysis
Analyze NPU kernel for:
- Memory access patterns (UB, GM, AICORE utilization)
- Compute efficiency (AI Core utilization)
- Pipeline overlaps
- DMA transfer efficiency

### Phase 2: Optimization
Generate 3-4 diverse variants:
- v01: Memory optimization (tiling, padding)
- v02: Compute optimization (vectorization, pipelining)
- v03: Buffer optimization (double buffering, ping-pong)
- v04: Full optimization (combined best)

### Phase 3: Verification
- Compile with NPU toolkit (CANN, Ascend)
- Run benchmark on actual NPU hardware
- Verify correctness against CPU reference

### Phase 4: Selection
- Eliminate variants with < 1.2x speedup
- Select best performer as parent for next generation

## 🎯 NPU-Specific Considerations

### Hardware Platforms
- **HiAI** (Huawei Da Vinci architecture)
- **CANN** (Compute Architecture for Neural Networks)
- **Ascend** series (Atlas 200/300/900)

### NPU Optimization Techniques

1. **Memory Optimization**
   - Unified Buffer (UB) tiling
   - Global Memory (GM) batching
   - AICORE local cache utilization

2. **Compute Optimization**
   - Cube unit for matrix operations
   - Vector unit for element-wise ops
   - Pipeline overlap (compute + DMA)

3. **Buffer Management**
   - Double buffering for latency hiding
   - Ping-pong buffers for concurrent execution
   - Memory pool management

### NPU Performance Metrics

- AICORE utilization (%)
- UB hit rate (%)
- GM bandwidth utilization (GB/s)
- Pipeline overlap ratio
- End-to-end latency (ms)

## 📊 Expected Output Format

```
🧬 NPU AVO Multi-Generation Optimization

=== GENERATION 1 ===
[Phase 1/5] Analyzing NPU kernel...
✓ Analysis: profiles/kernel_v00_analysis.md
  - AICORE utilization: 45%
  - UB hit rate: 60%

[Phase 2/5] Generating variants...
✓ Created 4 variants (v01-v04)

[Phase 3/5] Verifying variants...
✓ Benchmark: benchmarks/gen1_comparison.md
Results: v04=2.5x, v01=1.8x, v02=1.3x, v03=0.9x

[Phase 4/5] Selecting best...
✓ Eliminated v03 (0.9x < threshold)
✓ Best: v04 (2.5x)

[Phase 5/5] Convergence check...
  Current: 2.5x < 10x
  Generation: 1 / 5
🔄 CONTINUING to generation 2

=== GENERATION 2 ===
...

=== GENERATION 3 ===
[Phase 5/5] Convergence check...
  Current: 8.5x < 10x
  Generation: 3 / 5
🔄 CONTINUING to generation 4

=== GENERATION 4 ===
[Phase 5/5] Convergence check...
  Current: 11.2x >= 10x
  ✅ TARGET ACHIEVED!

=== FINAL RESULTS ===
🏆 Champion: kernel_v12 (11.2x speedup)
```

## ⚠️ NPU vs CUDA Differences

| Aspect | CUDA | NPU |
|--------|------|-----|
| Target speedup | 100x | 10x |
| Max generations | 10 | 5 |
| Elimination threshold | 1.5x | 1.2x |
| Compilation | nvcc | npu-build (cann) |
| Hardware verification | Required | Required |
| Typical optimizations | Shared memory, warps | UB tiling, pipelines |

---

**CRITICAL**: NPU optimization has different targets and constraints than CUDA.
 Adjust your expectations and optimization strategies accordingly.
