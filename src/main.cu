/* ***** STD includes *************************************************************************** */
#include <vector>
#include <iostream>
#include <iomanip>
#include <random>
#include <chrono>

#include "includes.h"

// Compile with CMake:
// cmake -S . -B build/ -D CMAKE_BUILD_TYPE=Release
// cmake --build build/

int main()
{
    /* ***** Run Setup ************************************************************************** */
    // This is the size of the data we will be copying. Add additional ones as needed
    std::vector<size_t> transfer_sizes_mb{1, 2, 5, 10, 50, 100, 250, 500}; // MB

    cudaEvent_t start, stop;
    CUDA_CHECK(cudaEventCreate(&start));
    CUDA_CHECK(cudaEventCreate(&stop));

    cudaStream_t stream;
    CUDA_CHECK(cudaStreamCreate(&stream));

    std::mt19937 rng(static_cast<unsigned>(std::chrono::high_resolution_clock::now().time_since_epoch().count()));
    std::uniform_int_distribution<int> dist(-1000, 1000);

    const int number_warmups = 10;
    const int number_trials  = 100;
    double max_bw            = 0.0f;

    for(size_t mb : transfer_sizes_mb)
    {
        const size_t number_bytes = mb * 1024 * 1024;
        int *h_test_data          = nullptr;
        int *d_test_data          = nullptr;
        float time_ms             = 0.0f;        

        // Setting cudaHostAllocWriteCombined improved small copies on my system substantially.
        // Documentation makes it sound as though it only benefits H2D, but on my system both directions are
        // faster while using it.
        CUDA_CHECK(cudaMallocHost((void**)&h_test_data, number_bytes, cudaHostAllocWriteCombined));
        CUDA_CHECK(cudaMalloc((void**)&d_test_data, number_bytes));
        CUDA_CHECK(cudaMemsetAsync(d_test_data, 0, number_bytes, stream));

        // Fill the host source array with random data to avoid copying only 0s
        for (int i = 0; i < number_bytes / 4; ++i) {
            h_test_data[i] = dist(rng);
        }

        for(int i = 0; i < number_warmups; ++i)
        {
            CUDA_CHECK(cudaMemcpyAsync(d_test_data, h_test_data, number_bytes, cudaMemcpyHostToDevice, stream));
        }        
        CUDA_CHECK(cudaStreamSynchronize(stream));

        for(int i = 0; i < number_trials; ++i)
        {
            float time_this_iter = 0.0f;
            CUDA_CHECK(cudaEventRecord(start, stream));
            CUDA_CHECK(cudaMemcpyAsync(d_test_data, h_test_data, number_bytes, cudaMemcpyHostToDevice, stream));
            CUDA_CHECK(cudaEventRecord(stop, stream));
            CUDA_CHECK(cudaStreamSynchronize(stream));
            CUDA_CHECK(cudaEventElapsedTime(&time_this_iter, start, stop));
            time_ms += time_this_iter;
        }
        time_ms   /= number_trials;
        double bw  = static_cast<double>(number_bytes) / (time_ms * 1e6); // GB/s
        max_bw     = std::max(max_bw, bw);

        std::cout << "H --> D Bandwidth for " << std::setw(4) <<  mb << "MB copy: " 
                  << std::fixed << std::setprecision(2)  << std::setw(6) <<  bw << "GB/s" 
                  << std::endl;

        CUDA_CHECK(cudaStreamSynchronize(stream));

        for(int i = 0; i < number_warmups; ++i)
        {
            CUDA_CHECK(cudaMemcpyAsync(d_test_data, h_test_data, number_bytes, cudaMemcpyDeviceToHost, stream));
        }        
        CUDA_CHECK(cudaStreamSynchronize(stream));

        for(int i = 0; i < number_trials; ++i)
        {
            float time_this_iter = 0.0f;
            CUDA_CHECK(cudaEventRecord(start, stream));
            CUDA_CHECK(cudaMemcpyAsync(d_test_data, h_test_data, number_bytes, cudaMemcpyHostToDevice, stream));
            CUDA_CHECK(cudaEventRecord(stop, stream));
            CUDA_CHECK(cudaStreamSynchronize(stream));
            CUDA_CHECK(cudaEventElapsedTime(&time_this_iter, start, stop));
            time_ms += time_this_iter;
        }
        time_ms /= number_trials;
        bw       = static_cast<double>(number_bytes) / (time_ms * 1e6); // GB/s
        max_bw   = std::max(max_bw, bw);

        std::cout << "H <-- D Bandwidth for " << std::setw(4) <<  mb << "MB copy: " 
                  << std::fixed << std::setprecision(2)  << std::setw(6) <<  bw << "GB/s" 
                  << std::endl
                  << std::endl;
                
        CUDA_CHECK(cudaFreeHost(h_test_data));
        CUDA_CHECK(cudaFree(d_test_data));
    }

    if     (max_bw > 32.0f) std::cout << "GPU most likely running with PCIE 5.0 speed" << std::endl;
    else if(max_bw > 16.0f) std::cout << "GPU most likely running with PCIE 4.0 speed" << std::endl;
    else if(max_bw > 8.0f)  std::cout << "GPU most likely running with PCIE 3.0 speed" << std::endl;
    else if(max_bw > 4.0f)  std::cout << "GPU most likely running with PCIE 2.0 speed" << std::endl;
    
    CUDA_CHECK(cudaStreamDestroy(stream));
    CUDA_CHECK(cudaEventDestroy(start));
    CUDA_CHECK(cudaEventDestroy(stop));

    return 0;
}
