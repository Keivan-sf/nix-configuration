{ lib, pkgs, ... }:

let
  libraries = with pkgs; [
    vulkan-headers
    vulkan-loader
    glfw3
    glm
    stb
    tinyobjloader
    tinygltf
    ktx-tools
    libxi
    libxxf86vm
  ];
  developmentOutputs = map lib.getDev libraries;
in
{
  # GCC, GNU Make, and CMake are provided by conf-base.nix.
  environment.systemPackages =
    (with pkgs; [
      ninja
      pkg-config
      vulkan-tools
      vulkan-validation-layers
      shader-slang
      glslang.bin
      shaderc.bin
      spirv-tools
    ])
    ++ libraries;

  # CMake needs Vulkan's separate header and loader outputs as well as the
  # development outputs containing GLFW and the tutorial's asset libraries.
  environment.sessionVariables = {
    CMAKE_PREFIX_PATH = map toString (lib.unique (developmentOutputs ++ libraries));
    PKG_CONFIG_PATH = map (package: "${package}/lib/pkgconfig") developmentOutputs;
  };
}
