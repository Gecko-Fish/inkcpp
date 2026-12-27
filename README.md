[inkcpp](https://github.com/JBenda/inkcpp.git) ported to the Zig build system.

See [inkz](https://github.com/Gecko-Fish/inkz) for a Zig wrapper and as an example of using this build file.

### Features
- inkcpp: The main library. `zig build`
- inkcpp_c: C bindings. `zig build -DINKCPP_C`
- inkcpp_compiler: Library for compiling ink .json to .bin files. `zig build -DINKCPP_COMPILER`
- inkcpp_cl: CLI executable for inkcpp_compiler. `zig build -DINKCPP_CL`
- inkcpp_python: Python bindings. If the python executable cannot be found, add the folder which contains python's "include" folder: `zig build -DINKCPP_PY -Dpython-include-dir={python path}`
    - TODO: .lib to py module
