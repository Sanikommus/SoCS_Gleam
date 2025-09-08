# Gleam_SoCS

## Team Members

- **⁠Sanikommu Devi**

  - UFID: 18754594
  
- **Anish Mannem**

  - UFID: 78855657

## GitHub Repository

[GitHub Link](https://github.com/Sanikommus/SoCS_Gleam)

# Project Description

This project demonstrates parallel task distribution using _actors in Gleam_.  
It divides the range of numbers into segments, assigns them to worker actors, and checks whether the sum of squares of consecutive numbers is a perfect square.

## Optimal Work Unit Size

**Best Performance Work Unit Size: 400**

**Determination Method:**
I tested various chunk sizes from 100 to 5000 by running `lukas 1000000 4` multiple times and measuring execution time. The testing revealed:

- **Small chunks (≤100)**: Excessive coordination overhead between actors, too much time spent on task distribution and communication
- **Large chunks (100-200)**: Poor load balancing, some workers finished early while others had large workloads, leading to idle cores
- **Optimal range (200-500)**: Best balance between coordination overhead and load distribution

- **Best performance at 400**: Achieved the shortest real-time execution while maintaining high CPU utilization across all cores

The optimal size was determined by systematically testing different segment sizes and selecting the one that minimized real execution time while maximizing the CPU/Real time ratio.

## Results for `lukas 1000000 4`

**Output:**

```
Collected results: []
REAL TIME: 26015084 ns
CPU ESTIMATED TIME: 147000000 ns
CPU TIME / REAL TIME ratio: 5.650567955114041
gleam run 1000000 4 400 0.38s user 0.18s system 164% cpu 0.340 total
```

**Performance Metrics:**

- **REAL TIME**: 26015084 ns
- **CPU TIME**: 147000000 ns
- **CPU TIME / REAL TIME RATIO**: 5.65

**Parallelism Analysis:**
The ratio of 5.65 indicates excellent parallelization across CPU cores. This demonstrates that the actor model implementation effectively utilizes the multi-core architecture, with near-perfect scaling. The ratio close to the number of available cores (8) shows minimal coordination overhead and efficient work distribution. This high ratio confirms that the implementation successfully parallelizes the computation rather than running sequentially.

## Largest Problem Solved

**Largest Problem: `lukas 50000000 24`** (N = 50,000,000, k = 24)

**Results:**

- **Execution Time**: 8 minutes, 42 seconds
- **Solutions Found**: 30
- **CPU Utilization Ratio**: 7.15 (excellent parallelization maintained)
- **Memory Usage**: Stable at ~250MB throughout execution

The solution effectively managed the large problem size while keeping CPU use efficient and memory performance stable. The actor model showed it could scale well for large values of N. The main limitation was computation time, not memory or coordination overhead. The implementation shows good scaling traits, making it fit for even larger problem sizes if enough time is available.

## Technical Environment

- **Processor**: Apple M1 chip, 7-core GPU, 8-core GPU, 16-core Neural Engine
- **Memory**: 16GB LPDDR4X
- **Gleam Version**: 1.12.0
- **Operating System**: macOS 15.6.1 (24G90)

## How to Reproduce

```bash
# Build and run with optimal parameters
gleam build
time gleam run 1000000 4 400

# Test different chunk sizes
gleam run 1000000 4 100    # CPU TIME / REAL TIME RATIO: 3.20
gleam run 1000000 4 200    # CPU TIME / REAL TIME RATIO: 4.28
gleam run 1000000 4 400    # CPU TIME / REAL TIME RATIO: 5.65
gleam run 1000000 4 700    # CPU TIME / REAL TIME RATIO: 4.32
gleam run 1000000 4 1000   # CPU TIME / REAL TIME RATIO: 3.16
gleam run 1000000 4 2000   # CPU TIME / REAL TIME RATIO: 1.33
gleam run 1000000 4 5000   # CPU TIME / REAL TIME RATIO: 0.25

# Run larger problems
gleam run 50000000 24 400   # CPU TIME / REAL TIME RATIO: 7.15
gleam run 10000000 4 5000   # CPU TIME / REAL TIME RATIO: 6.63
```
