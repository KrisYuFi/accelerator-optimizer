# Makefile for CUDA kernel testing

NVCC = nvcc
NVCC_FLAGS = -arch=sm_70 -O3
INCLUDES = -I.

# Target executable
TARGET = convolution_test

# Source files
SOURCES = convolution_2d.cu

# Object files
OBJECTS = $(SOURCES:.cu=.o)

# Default target
all: $(TARGET)

# Link
$(TARGET): $(OBJECTS)
	$(NVCC) $(NVCC_FLAGS) $(OBJECTS) -o $(TARGET)

# Compile
%.o: %.cu
	$(NVCC) $(NVCC_FLAGS) $(INCLUDES) -c $< -o $@

# Run test
test: $(TARGET)
	./$(TARGET)

# Clean
clean:
	rm -f $(OBJECTS) $(TARGET)

# Profile with nvprof
profile: $(TARGET)
	nvprof --print-gpu-trace ./$(TARGET)

# Profile with ncu (more detailed)
ncu: $(TARGET)
	ncu --target-processes all ./$(TARGET)

.PHONY: all test clean profile ncu
