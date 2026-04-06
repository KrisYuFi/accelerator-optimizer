#include "hccl/hccl.h"
#include "graph/tensor.h"
#include <cstdio>

/**
 * Simple 2D Convolution for NPU
 * Baseline implementation without optimization
 */

extern "C" __global__ __launch_ykernel__ void conv2d_baseline(
    const float* input,      // [N, H, W, C_in]
    const float* kernel,     // [K, K, C_in, C_out]
    float* output,          // [N, H_out, W_out, C_out]
    int N, int H, int W, int C_in, int C_out, int K
) {
    // Simple baseline implementation
    // This is NOT optimized - used as starting point for AVO

    int n = blockIdx.z;
    int h_out = blockIdx.y * blockDim.y + threadIdx.y;
    int w_out = blockIdx.x * blockDim.x + threadIdx.x;
    int c_out = threadIdx.z;

    if (n >= N || h_out >= H || w_out >= W || c_out >= C_out) {
        return;
    }

    // Compute convolution
    int H_out = H - K + 1;
    int W_out = W - K + 1;

    float sum = 0.0f;

    for (int c_in = 0; c_in < C_in; c_in++) {
        for (int kh = 0; kh < K; kh++) {
            for (int kw = 0; kw < K; kw++) {
                int h = h_out + kh;
                int w = w_out + kw;

                if (h >= 0 && h < H && w >= 0 && w < W) {
                    int input_idx = n * H * W * C_in + h * W * C_in + w * C_in + c_in;
                    int kernel_idx = kh * K * C_in * C_out + kw * C_in * C_out + c_in * C_out + c_out;

                    sum += input[input_idx] * kernel[kernel_idx];
                }
            }
        }
    }

    int output_idx = n * H_out * W_out * C_out + h_out * W_out * C_out + w_out * C_out + c_out;
    output[output_idx] = sum;
}

/**
 * Matrix Multiplication for NPU
 * Baseline implementation
 */
extern "C" __global__ __launch_ykernel__ void matmul_baseline(
    const float* A,  // [M, K]
    const float* B,  // [K, N]
    float* C,        // [M, N]
    int M, int N, int K
) {
    int m = blockIdx.y * blockDim.y + threadIdx.y;
    int n = blockIdx.x * blockDim.x + threadIdx.x;

    if (m >= M || n >= N) {
        return;
    }

    float sum = 0.0f;
    for (int k = 0; k < K; k++) {
        sum += A[m * K + k] * B[k * N + n];
    }

    C[m * N + n] = sum;
}

// CPU reference for verification
void conv2d_cpu_reference(
    const float* input, const float* kernel, float* output,
    int N, int H, int W, int C_in, int C_out, int K
) {
    int H_out = H - K + 1;
    int W_out = W - K + 1;

    for (int n = 0; n < N; n++) {
        for (int h_out = 0; h_out < H_out; h_out++) {
            for (int w_out = 0; w_out < W_out; w_out++) {
                for (int c_out = 0; c_out < C_out; c_out++) {
                    float sum = 0.0f;

                    for (int c_in = 0; c_in < C_in; c_in++) {
                        for (int kh = 0; kh < K; kh++) {
                            for (int kw = 0; kw < K; kw++) {
                                int h = h_out + kh;
                                int w = w_out + kw;

                                if (h >= 0 && h < H && w >= 0 && w < W) {
                                    int input_idx = n * H * W * C_in + h * W * C_in + w * C_in + c_in;
                                    int kernel_idx = kh * K * C_in * C_out + kw * C_in * C_out + c_in * C_out + c_out;

                                    sum += input[input_idx] * kernel[kernel_idx];
                                }
                            }
                        }
                    }

                    int output_idx = n * H_out * W_out * C_out + h_out * W_out * C_out + w_out * C_out + c_out;
                    output[output_idx] = sum;
                }
            }
        }
    }
}

void matmul_cpu_reference(
    const float* A, const float* B, float* C,
    int M, int N, int K
) {
    for (int m = 0; m < M; m++) {
        for (int n = 0; n < N; n++) {
            float sum = 0.0f;
            for (int k = 0; k < K; k++) {
                sum += A[m * K + k] * B[k * N + n];
            }
            C[m * N + n] = sum;
        }
    }
}
