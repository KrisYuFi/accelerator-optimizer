# Population Management - Detailed Strategies

## Evolutionary Algorithm Concepts

### Selection Strategies

#### 1. Truncation Selection
**Description**: Keep top N% of performers

**Algorithm**:
```
1. Sort population by fitness (speedup)
2. Keep top 30%
3. Eliminate bottom 70%
```

**Use when**: Clear performance differences exist

**Example**:
```
Population: [v00: 1.0x, v01: 2.4x, v02: 1.8x, v03: 0.9x]
Sorted: [v01: 2.4x, v02: 1.8x, v00: 1.0x, v03: 0.9x]
Keep top 30%: v01, v02
Eliminate: v00, v03
```

#### 2. Tournament Selection
**Description**: Randomly select k individuals, keep best

**Algorithm**:
```
1. Select 3 individuals at random
2. Keep the best
3. Repeat until target population size reached
```

**Use when**: Want to maintain diversity

**Example**:
```
Tournament 1: [v05, v12, v03] → Keep v05
Tournament 2: [v01, v08, v15] → Keep v01
Tournament 3: [v02, v11, v04] → Keep v02
Result: Keep v05, v01, v02 (diverse set)
```

#### 3. Pareto Selection
**Description**: Keep non-dominated solutions across multiple objectives

**Objectives**:
- Primary: Speedup
- Secondary: Code simplicity
- Tertiary: Resource usage

**Use when**: Multiple competing goals

**Example**:
```
Frontier (non-dominated):
- v01: 10x speedup, simple code
- v04: 18x speedup, complex code
- v07: 5x speedup, very simple code

Dominated:
- v02: 8x speedup, complex code (worse than v01 in both)
```

### Diversity Maintenance

#### 1. Fitness Sharing
**Description**: Reduce fitness of similar individuals

**Algorithm**:
```
For each individual:
  1. Find similar individuals (same strategy)
  2. Count niche count
  3. Shared_fitness = raw_fitness / niche_count
```

**Example**:
```
v01 (memory): 2.4x speedup
v02 (memory): 2.3x speedup  → Similar to v01
v03 (memory): 2.2x speedup  → Similar to v01, v02

Shared fitness:
v01: 2.4 / 3 = 0.8
v02: 2.3 / 3 = 0.77
v03: 2.2 / 3 = 0.73

Result: All three penalized for similarity
```

#### 2. Crowding Distance
**Description**: Prioritize individuals in sparse regions

**Algorithm**:
```
1. Sort by objective (e.g., speedup)
2. Calculate distance to neighbors
3. Larger distance = more unique
```

**Use when**: Want to explore diverse strategies

#### 3. Category-based Preservation
**Description**: Keep best from each category

**Categories**:
- Memory optimization
- Compute optimization
- Architecture-specific
- Conservative changes
- Experimental approaches

**Implementation**:
```
Keep top 2 from each category:
- Memory: v01 (2.4x), v05 (2.1x)
- Compute: v02 (1.8x), v08 (1.6x)
- Architecture: v04 (18.5x), v12 (15.2x)
```

## Population Dynamics

### Growth Phase (Initial)
**Goal**: Rapid exploration

**Strategy**:
```
- Create many variants (no elimination yet)
- Target population: 20-30
- Encourage diverse strategies
- Keep all non-buggy implementations
```

### Steady State Phase (Middle)
**Goal**: Balance exploration and exploitation

**Strategy**:
```
- Eliminate worst 30%
- Create 5-10 new variants
- Target population: 20-50
- Maintain diversity
```

### Convergence Phase (Late)
**Goal**: Refine best solutions

**Strategy**:
```
- Eliminate all but top 10
- Focus on fine-tuning best performers
- Target population: 5-10
- Reduce exploration, increase exploitation
```

## Lineage Trees

### Building the Tree

**Structure**:
```
kernel_v00 (root)
├── kernel_v01 (memory opt)
│   ├── kernel_v04 (combined)
│   │   ├── kernel_v10 (refined)
│   │   └── kernel_v11 (alternative)
│   └── kernel_v07 (further memory)
│       └── kernel_v13 (specialized)
├── kernel_v02 (compute opt)
│   └── kernel_v08 (enhanced compute)
│       └── kernel_v14 (tuned)
└── kernel_v03 (failed)
```

### Tracking Best Lineage

**Algorithm**:
```
1. Start at root (v00)
2. Follow best-performing child at each level
3. Mark as "best_lineage"

Example:
v00 → v01 (2.4x) → v04 (5.2x) → v10 (8.1x)
Best lineage: [v00, v01, v04, v10]
```

### Identifying Dead Branches

**Criteria**:
1. No children (leaf node)
2. Poor performance relative to siblings
3. Better alternatives exist

**Action**: Mark as "dead_branch" in lineage.json

## Metadata Standards

### File Metadata

**Required in every kernel file header**:
```cuda
// Optimized Variant XX - [Strategy Name]
// Parent: kernel_vYY
// Created: ISO 8601 timestamp
// Author: cuda-optimizer agent
//
// Optimization Strategy:
// - [Description of approach]
// - [Key techniques used]
//
// Changes from parent:
// - [Specific code change 1]
// - [Specific code change 2]
//
// Performance:
// - Expected speedup: [estimate]
// - Actual speedup: [measured, if verified]
//
// Verification:
// - Status: [Pending/Passed/Failed]
// - Max error: [numerical accuracy]
```

### Population Metadata

**Track for each individual**:
```json
{
  "id": "kernel_vXX",
  "status": "active|eliminated",
  "created_at": "2026-04-06T10:00:00Z",
  "parent": "kernel_vYY",
  "children": ["kernel_vZZ", "kernel_vAA"],
  "strategy": "memory_optimization",
  "techniques": ["shared_memory", "coalescing"],
  "performance": {
    "runtime_ms": 18.7,
    "speedup": 2.4,
    "bandwidth_gb_s": 28.0,
    "compute_efficiency": 0.15
  },
  "verification": {
    "status": "passed",
    "max_error": 1.2e-6,
    "test_cases_passed": 10
  },
  "code_metrics": {
    "lines_of_code": 45,
    "complexity": "medium",
    "register_usage": 43,
    "shared_memory_bytes": 4096
  }
}
```

## Conflict Resolution Strategies

### File System Conflicts

**Scenario**: Two agents try to create same version

**Prevention**:
```python
def get_next_version(population_dir):
    """Thread-safe version assignment"""
    existing = glob.glob(f"{population_dir}/kernel_v*.cu")
    versions = [extract_version(f) for f in existing]
    if not versions:
        return 0

    # Use lock file
    with filelock(f"{population_dir}/.version.lock"):
        # Re-read to check for race condition
        existing = glob.glob(f"{population_dir}/kernel_v*.cu")
        versions = [extract_version(f) for f in existing]
        return max(versions) + 1
```

**Detection**:
```bash
# Check for stale locks
find . -name "*.lock" -mtime +1 -delete
```

### Data Consistency

**Scenario**: population.json out of sync with actual files

**Validation**:
```python
def validate_population_state():
    """Ensure JSON matches actual files"""
    # Read JSON
    with open('state/population.json') as f:
        state = json.load(f)

    # Scan actual files
    actual_files = set(glob.glob('population/active/*.cu'))
    json_entries = set(state['individuals'])

    # Compare
    missing_in_json = actual_files - json_entries
    orphaned_entries = json_entries - actual_files

    if missing_in_json or orphaned_entries:
        # Rebuild state from actual files
        rebuild_state()
```

**Repair**:
```python
def rebuild_state():
    """Rebuild state from scratch"""
    active_files = glob.glob('population/active/kernel_v*.cu')

    individuals = []
    for f in active_files:
        version = extract_version(f)
        metadata = extract_metadata_from_file(f)
        individuals.append(metadata)

    state['individuals'] = individuals
    save_state(state)
```

## Automated Management

### Cleanup Script

```bash
#!/bin/bash
# cleanup_population.sh

# 1. Eliminate poor performers (if population too large)
COUNT=$(ls population/active/*.cu | wc -l)
if [ $COUNT -gt 50 ]; then
    echo "Population too large ($COUNT), eliminating worst performers"

    # Find worst performers from benchmarks
    WORST=$(jq -r '.individuals | sort_by(.performance.speedup) | .[0:15] | .[].id' state/population.json)

    for kernel in $WORST; do
        mv population/active/${kernel}.cu population/eliminated/
        echo "Eliminated $kernel"
    done
fi

# 2. Archive old profiles
mkdir -p profiles/archive
find profiles/ -name "*.md" -mtime +7 -exec mv {} profiles/archive/ \;

# 3. Compress eliminated
cd population/eliminated
tar -czf ../eliminated_$(date +%Y%m%d).tar.gz *.cu
rm *.cu
cd ../..

echo "Cleanup complete"
```

### Health Check Script

```python
#!/usr/bin/env python3
# health_check.py

import os
import json
import glob

def check_health():
    """Verify population health"""
    issues = []

    # Check 1: Directory structure
    required_dirs = [
        'population/active',
        'population/eliminated',
        'profiles',
        'benchmarks',
        'state'
    ]

    for d in required_dirs:
        if not os.path.exists(d):
            issues.append(f"Missing directory: {d}")

    # Check 2: State file consistency
    if os.path.exists('state/population.json'):
        with open('state/population.json') as f:
            state = json.load(f)

        actual_files = set(os.path.basename(f) for f in glob.glob('population/active/*.cu'))
        json_files = set(ind['id'] + '.cu' for ind in state['individuals'])

        if actual_files != json_files:
            issues.append(f"State mismatch: {len(actual_files)} files vs {len(json_files)} in JSON")

    # Check 3: Orphaned profiles
    profile_files = set(glob.glob('profiles/*.md'))
    kernel_files = set(os.path.basename(f).replace('.cu', '_analysis.md') for f in glob.glob('population/active/*.cu'))

    orphaned = profile_files - kernel_files
    if orphaned:
        issues.append(f"Orphaned profiles: {orphaned}")

    # Report
    if issues:
        print("❌ Health issues found:")
        for issue in issues:
            print(f"  - {issue}")
        return False
    else:
        print("✅ Population healthy")
        return True

if __name__ == '__main__':
    check_health()
```

## Performance Tracking

### Progress Metrics

**Track over time**:
```
Generation 1:
- Best: 2.4x
- Average: 1.5x
- Population: 10

Generation 5:
- Best: 8.1x
- Average: 4.2x
- Population: 25

Generation 10:
- Best: 18.5x
- Average: 6.8x
- Population: 15 (after elimination)
```

### Convergence Detection

**Algorithm**:
```python
def has_converged(population_history, window=5):
    """Check if optimization has plateaued"""
    recent_best = population_history[-window:]
    improvements = [recent_best[i] / recent_best[i-1]
                    for i in range(1, len(recent_best))]

    # If improvements < 5% for last 5 generations
    return all(imp < 1.05 for imp in improvements)
```

**When converged**:
- Switch to refinement mode
- Reduce exploration
- Focus on best performers
- Consider stopping optimization

## Best Practices Summary

1. **Always maintain directory structure** before operations
2. **Use atomic operations** for state updates
3. **Track lineage** for every variant
4. **Preserve diversity** - don't keep only the absolute best
5. **Regular cleanup** - eliminate poor performers periodically
6. **Validate consistency** - check state vs actual files
7. **Document everything** - file headers, state, lineage
8. **Handle conflicts** - detect and resolve concurrent modifications
9. **Monitor convergence** - know when to stop
10. **Archive intelligently** - keep history but manage storage

This ensures the AVO system can run autonomously while maintaining traceability and effectiveness.
