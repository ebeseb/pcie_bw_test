# Minimalistic PCIE Bandwidth Test
## Installation and Usage
To compile the code the framework uses CMake. Current configurations are Debug and Release. Release includes the `-lineinfo` flag for source view in Nsight Compute. From the root of the repo run:
```bash
# Compile with CMake:
mkdir build
cmake -S . -B build/ -D CMAKE_BUILD_TYPE=Debug
# or
cmake -S . -B build/ -D CMAKE_BUILD_TYPE=Release
cmake --build build/
```
Then run `./build/bin/pcie_bw_test.x`

The files in `.vscode` are setup in a way such that debugging in VSCode will always configure and build the Debug build before starting the debugging session with F5 to always ensure an up to date build.

For it all to work in the devcontainer, make sure to install `Nsight VSCode Edition` and `C/C++ Extension Pack` extensions also inside the devcontainer, not just on the local VSCode.

### Docker and Dev Container
This repo includes a `Dockerfile` and `devcontainer.json` for portability.

Build the docker image with
`docker buildx build -t cuda-dev-container .`

The container is currently based on Ubuntu 24.04 LTS with CUDA 13.0. It has fully working NSight profilers installed, they should be able to run as CLI and GUI versions. Apart from Dev Containers, the container can be run standalone, but I would recommend running it using the Dev Containers Plugin in VSCode.

Run it manually from the root of your CUDA code:
`docker run --gpus all --runtime=nvidia -it --rm --network host -v $(pwd):/workspaces/code -v vscode:/vscode -e DISPLAY=$DISPLAY --cap-add=SYS_ADMIN --security-opt seccomp=unconfined cuda-dev-container /bin/bash`

If you want to run the GUI version of the profilers after manually launching the kernel, run
`xhost +`
before launching the container. Remember to run
`xhost -`
after you are done.

### Usage
Simply run the compiled executable file.

## Features Overview
This test measures PCIE bandwidth in both directions H->D and d->H with a series of datapackages of increasing sizes. Typical results would be slower speeds for small packages, and faster speeds with larger packages, converging to a maximum speed at some point.
