[inkcpp](https://github.com/JBenda/inkcpp.git) ported to the Zig build system.

See [inkz](https://github.com/Gecko-Fish/inkz) for a Zig wrapper and as an example of using this build file.

### Features
- inkcpp: The main library. `zig build`
- inkcpp_c: C bindings. `zig build -DINKCPP_C`
- inkcpp_compiler: Library for compiling ink .json to .bin files. `zig build -DINKCPP_COMPILER`
- inkcpp_cl: CLI executable for inkcpp_compiler. `zig build -DINKCPP_CL`
- inkcpp_python: Python bindings. If the python executable cannot be found, add the folder which contains python's "include" folder: `zig build -DINKCPP_PY -Dpython-include-dir={python path}`
    - TODO: .lib to py module

### Inlcuding in zig project
Fetch as dependency:
`zig fetch --save git+https://github.com/Gecko-Fish/inkcpp.git`

Using in build.zig:
```zig
// Building inkcpp from dependency with args
const inkcpp = b.dependency("inkcpp", .{ .INKCPP_C = true, .INKCPP_CL = true });

// Exposing the compiler cli
const inkcpp_cl_exe = inkcpp.artifact("inkcpp_cl");
const inkcpp_cl_run = b.addRunArtifact(inkcpp_cl_exe);
inkcpp_cl_run.addPassthruArgs();

// Exposing the c bindings (alternatively https://zig.guide/working-with-c/translate-c)
const inkcpp_c = inkcpp.artifact("inkcpp_c");
root.addImport("inkcpp_c", inkcpp_c.root_module);
```

Inside of root.zig (the root module that got the import):
```
const c = @import("inkcpp_c");
```