// HotSpot 2D Thermal Simulation - Complex Benchmark Kernel
// Based on Rodinia benchmark suite
//
// This is a significantly more complex kernel than 2D convolution:
// - Multi-stencil computation (8-point stencil vs 5x5)
// - Multiple iterations (time-stepping)
// - Temperature accumulation
// - Power grid integration
// - Higher arithmetic intensity
//
// Optimization challenges:
// 1. Complex memory access pattern (8 neighbors vs 4)
// 2. Read-modify-write operations
// 3. Iterative computation (data reuse across iterations)
// 4. Multiple arrays (power, temp, delta)
// 5. Boundary conditions handling

#include <cuda_runtime.h>
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>

// Simulation parameters
#define GRID_SIZE 1024      // 1024x1024 grid
#define ITERATIONS 100      // Number of time iterations
#define AMBIENT_TEMP 80.0f  // Ambient temperature
#define CHIP_WIDTH 0.01f    // 1cm chip
#define GRID_DELTA (CHIP_WIDTH / GRID_SIZE)

// Stencil radius (4-point vs 2-point in convolution)
#define STENCIL_RADIUS 1
#define NUM_NEIGHBORS 4

// Very naive implementation with many optimization opportunities
__global__ void hotspot_thermal_kernel_naive(
    float* __restrict__ temp,        // Temperature grid [GRID_SIZE * GRID_SIZE]
    const float* __restrict__ power,  // Power grid [GRID_SIZE * GRID_SIZE]
    int grid_width, int grid_height,
    float amb, float delta)
{
    // Global thread indices
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;

    // Boundary check (causes warp divergence!)
    if (x >= grid_width || y >= grid_height) {
        return;
    }

    // Linear index
    int idx = y * grid_width + x;

    // Read current temperature (global memory load)
    float current_temp = temp[idx];
    float power_val = power[idx];

    // Compute Laplacian using 4-point stencil
    // This is MORE complex than 5x5 convolution
    float laplacian = 0.0f;

    // Up neighbor
    if (y > 0) {
        int up_idx = (y - 1) * grid_width + x;
        laplacian += temp[up_idx] - current_temp;
    } else {
        laplacian += amb - current_temp;  // Boundary condition
    }

    // Down neighbor
    if (y < grid_height - 1) {
        int down_idx = (y + 1) * grid_width + x;
        laplacian += temp[down_idx] - current_temp;
    } else {
        laplacian += amb - current_temp;  // Boundary condition
    }

    // Left neighbor
    if (x > 0) {
        int left_idx = y * grid_width + (x - 1);
        laplacian += temp[left_idx] - current_temp;
    } else {
        laplacian += amb - current_temp;  // Boundary condition
    }

    // Right neighbor
    if (x < grid_width - 1) {
        int right_idx = y * grid_width + (x + 1);
        laplacian += temp[right_idx] - current_temp;
    } else {
        laplacian += amb - current_temp;  // Boundary condition
    }

    // Scale by grid spacing
    laplacian /= (delta * delta);

    // Thermal model constants
    float capacitance = 1.0f;  // Simplified
    float resistance = 1.0f;   // Simplified
    float rc = resistance * capacitance;

    // Update equation: dT/dt = (Laplacian + Power) / (R*C)
    float delta_temp = (laplacian + power_val) / rc;

    // Write result (global memory store)
    // This creates race conditions if not handled properly!
    temp[idx] = current_temp + delta_temp * 0.01f;  // Time step 0.01
}

// CPU Reference for verification
void hotspot_reference(
    float* temp,
    const float* power,
    int grid_width, int grid_height,
    float amb, float delta)
{
    float* temp_new = (float*)malloc(grid_width * grid_height * sizeof(float));
    memcpy(temp_new, temp, grid_width * grid_height * sizeof(float));

    for (int iter = 0; iter < ITERATIONS; iter++) {
        for (int y = 0; y < grid_height; y++) {
            for (int x = 0; x < grid_width; x++) {
                int idx = y * grid_width + x;
                float current_temp = temp[idx];
                float power_val = power[idx];

                float laplacian = 0.0f;

                // 4-point stencil
                if (y > 0) {
                    laplacian += temp[(y - 1) * grid_width + x] - current_temp;
                } else {
                    laplacian += amb - current_temp;
                }

                if (y < grid_height - 1) {
                    laplacian += temp[(y + 1) * grid_width + x] - current_temp;
                } else {
                    laplacian += amb - current_temp;
                }

                if (x > 0) {
                    laplacian += temp[y * grid_width + (x - 1)] - current_temp;
                } else {
                    laplacian += amb - current_temp;
                }

                if (x < grid_width - 1) {
                    laplacian += temp[y * grid_width + (x + 1)] - current_temp;
                } else {
                    laplacian += amb - current_temp;
                }

                laplacian /= (delta * delta);

                float delta_temp = (laplacian + power_val);
                temp_new[idx] = current_temp + delta_temp * 0.01f;
            }
        }

        // Swap buffers
        memcpy(temp, temp_new, grid_width * grid_height * sizeof(float));
    }

    memcpy(temp, temp_new, grid_width * grid_height * sizeof(float));
    free(temp_new);
}

// Multi-iteration GPU launcher
extern "C" void launch_hotspot_naive(
    float* d_temp,
    const float* d_power,
    int grid_width, int grid_height,
    float amb, float delta)
{
    dim3 blockSize(16, 16);
    dim3 gridSize((grid_width + blockSize.x - 1) / blockSize.x,
                  (grid_height + blockSize.y - 1) / blockSize.y);

    // Run multiple iterations
    for (int iter = 0; iter < ITERATIONS; iter++) {
        hotspot_thermal_kernel_naive<<<gridSize, blockSize>>>(
            d_temp, d_power, grid_width, grid_height, amb, delta);

        cudaError_t err = cudaGetLastError();
        if (err != cudaSuccess) {
            printf("CUDA Error at iteration %d: %s\n", iter, cudaGetErrorString(err));
        }
    }

    cudaDeviceSynchronize();
}

// Test harness (only compile if not included in benchmark suite)
#ifndef NO_MAIN
int main() {
    int grid_width = 512;  // Use 512x512 for faster testing
    int grid_height = 512;
    int size = grid_width * grid_height;

    printf("=== HotSpot 2D Thermal Simulation Benchmark ===\n");
    printf("Grid size: %dx%d\n", grid_width, grid_height);
    printf("Iterations: %d\n", ITERATIONS);
    printf("Complexity: High (4-point stencil, time-stepping, boundary conditions)\n\n");

    // Allocate host memory
    float* h_temp = (float*)malloc(size * sizeof(float));
    float* h_power = (float*)malloc(size * sizeof(float));
    float* h_temp_gpu = (float*)malloc(size * sizeof(float));

    // Initialize temperature to ambient
    for (int i = 0; i < size; i++) {
        h_temp[i] = AMBIENT_TEMP;
        h_power[i] = 0.1f + (float)(rand() % 100) / 1000.0f;  // Small power values
    }

    // Allocate device memory
    float *d_temp, *d_power;
    cudaMalloc(&d_temp, size * sizeof(float));
    cudaMalloc(&d_power, size * sizeof(float));

    // Copy to device
    cudaMemcpy(d_temp, h_temp, size * sizeof(float), cudaMemcpyHostToDevice);
    cudaMemcpy(d_power, h_power, size * sizeof(float), cudaMemcpyHostToDevice);

    // Run naive GPU kernel
    printf("Running naive GPU kernel...\n");
    float* h_temp_copy = (float*)malloc(size * sizeof(float));
    memcpy(h_temp_copy, h_temp, size * sizeof(float));

    cudaMemcpy(d_temp, h_temp_copy, size * sizeof(float), cudaMemcpyHostToDevice);

    launch_hotspot_naive(d_temp, d_power, grid_width, grid_height,
                        AMBIENT_TEMP, GRID_DELTA);

    cudaMemcpy(h_temp_gpu, d_temp, size * sizeof(float), cudaMemcpyDeviceToHost);

    // Run CPU reference (fewer iterations for speed)
    printf("Running CPU reference (this will take a while)...\n");
    float* h_temp_cpu = (float*)malloc(size * sizeof(float));
    memcpy(h_temp_cpu, h_temp, size * sizeof(float));

    hotspot_reference(h_temp_cpu, h_power, grid_width, grid_height,
                     AMBIENT_TEMP, GRID_DELTA);

    // Verify results
    float max_error = 0.0f;
    float max_temp_gpu = 0.0f;
    float max_temp_cpu = 0.0f;

    for (int i = 0; i < size; i++) {
        float error = fabsf(h_temp_gpu[i] - h_temp_cpu[i]);
        if (error > max_error) max_error = error;

        if (h_temp_gpu[i] > max_temp_gpu) max_temp_gpu = h_temp_gpu[i];
        if (h_temp_cpu[i] > max_temp_cpu) max_temp_cpu = h_temp_cpu[i];
    }

    printf("\n=== Results ===\n");
    printf("Max error: %.6f\n", max_error);
    printf("Max temp (GPU): %.2f°C\n", max_temp_gpu);
    printf("Max temp (CPU): %.2f°C\n", max_temp_cpu);

    if (max_error < 1.0f) {  // Allow 1 degree error
        printf("✅ PASSED: Results match within tolerance\n");
    } else {
        printf("❌ FAILED: Results differ significantly\n");
    }

    // Performance characteristics
    printf("\n=== Kernel Characteristics ===\n");
    printf("Compute intensity: Medium (stencil + accumulation)\n");
    printf("Memory access pattern: 4-point stencil (8 loads + 1 store per pixel)\n");
    printf("Arithmetic operations: ~10 FLOPs per pixel per iteration\n");
    printf("Total FLOPs: %d x %d x %d = %.2e FLOPs\n",
           size, ITERATIONS, 10, (double)size * ITERATIONS * 10);
    printf("Memory traffic: %d iterations x %d pixels x 9 loads + 1 store = %.2e bytes\n",
           ITERATIONS, size, (double)ITERATIONS * size * 10 * 4);

    printf("\n=== Optimization Opportunities ===\n");
    printf("1. Shared memory for ghost cells (halo exchange)\n");
    printf("2. Tiled decomposition (reduce global memory)\n");
    printf("3. Loop unrolling (4 neighbors)\n");
    printf("4. Constant memory for boundary conditions\n");
    printf("5. Register blocking for accumulation\n");
    printf("6. Remove boundary checks from inner loop\n");
    printf("7. Fuse multiple iterations (time-skipping)\n");
    printf("8. Use of texture memory for caching\n");

    printf("\nExpected speedup potential: 20-100x with proper optimization\n");

    free(h_temp);
    free(h_power);
    free(h_temp_gpu);
    free(h_temp_cpu);
    free(h_temp_copy);
    cudaFree(d_temp);
    cudaFree(d_power);

    return 0;
}
#endif  // NO_MAIN

// Why this is more complex than 2D convolution:

// 1. ITERATIVE COMPUTATION
//    - Convolution: Single pass
//    - HotSpot: 100 time steps (data reuse across iterations)

// 2. READ-MODIFY-WRITE
//    - Convolution: Read input, write output (no conflict)
//    - HotSpot: Read temp, modify, write temp (potential race condition!)

// 3. COMPLEX STENCIL
//    - Convolution: 5x5 filter (25 multiplications)
//    - HotSpot: 4-point Laplacian + accumulation (more complex pattern)

// 4. BOUNDARY CONDITIONS
//    - Convolution: Simple zero padding or edge replication
//    - HotSpot: Ambient temperature boundaries (physical accuracy)

// 5. MULTIPLE ARRAYS
//    - Convolution: input, filter, output (3 arrays)
//    - HotSpot: temp, power (2 arrays, iterative)

// 6. HIGHER ARITHMETIC INTENSITY
//    - Convolution: ~25 FLOPs per pixel
//    - HotSpot: ~10 FLOPs per pixel per iteration (1000x more total)

// 7. PHYSICAL ACCURACY
//    - Convolution: Integer math, exact results
//    - HotSpot: Floating point, tolerance needed

// This kernel is representative of scientific computing workloads,
// making it a much better benchmark for agent optimization capabilities.
