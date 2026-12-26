[inkcpp](https://github.com/JBenda/inkcpp.git) ported to the Zig build system.

See [inkz](https://github.com/Gecko-Fish/inkz) for a Zig wrapper and as an example of using this build file.

### Features
- inkcpp: The main library.
- inkcpp_c: C bindings.
- inkcpp_compiler: Library for compiling ink .json to .bin files.
- inkcpp_cl: CLI executable for inkcpp_compiler.
- inkcpp_python: Python bindings. If the python executable cannot be found, add the folder which contains python's "include" folder: `zig build -Dpython-include-dir={python path}`
