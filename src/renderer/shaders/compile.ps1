# Compile Vulkan shaders to SPIR-V
# Requires Vulkan SDK to be installed with glslc in PATH

$ErrorActionPreference = "Stop"

Write-Host "Compiling Vulkan shaders..." -ForegroundColor Cyan

# Check if glslc is available
try {
    $null = Get-Command glslc -ErrorAction Stop
}
catch {
    Write-Host "Error: glslc not found in PATH" -ForegroundColor Red
    Write-Host "Please install the Vulkan SDK: https://vulkan.lunarg.com/sdk/home" -ForegroundColor Yellow
    exit 1
}

# Compile vertex shader
Write-Host "Compiling vertex shader..." -ForegroundColor Green
glslc shader.vert -o vert.spv
if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to compile vertex shader" -ForegroundColor Red
    exit 1
}

# Compile fragment shader
Write-Host "Compiling fragment shader..." -ForegroundColor Green
glslc shader.frag -o frag.spv
if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to compile fragment shader" -ForegroundColor Red
    exit 1
}

Write-Host "Shaders compiled successfully!" -ForegroundColor Green
Write-Host "  - vert.spv" -ForegroundColor White
Write-Host "  - frag.spv" -ForegroundColor White
