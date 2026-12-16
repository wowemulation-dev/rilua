# Architecture

rilua implements Lua 5.1.1 from scratch in Rust. Lua code must behave
the same as under PUC-Rio Lua 5.1.1. Internal code follows Rust idioms
where they make the code easier to read or safer.

## Design rules

1. Match PUC-Rio Lua 5.1.1 output, errors, and library behavior.
2. Use safe Rust where possible. `unsafe` is limited to FFI wrappers,
   the `send` feature, `dynmod` module loading, and the test T module.
3. Keep zero external dependencies. Only the Rust standard library.
4. Keep compiler, VM, garbage collector, and standard libraries separate.
5. Test against the Lua 5.1.1 manual and the PUC-Rio test suite.

## Pipeline

```text
Source
  -> Lexer      src/compiler/lexer.rs
  -> Parser     src/compiler/parser.rs
  -> AST        src/compiler/ast.rs
  -> Compiler   src/compiler/codegen.rs
  -> Proto      src/vm/proto.rs
  -> VM         src/vm/execute.rs
```

PUC-Rio compiles while it parses. rilua uses an AST between parsing and
code generation. This keeps each stage easier to test and change.

## Modules

```text
src/
  lib.rs          Public API
  api.rs          LuaApi and LuaApiMut traits
  error.rs        Error types
  conversion.rs   IntoLua and FromLua traits
  handles.rs      Table, Function, Thread, AnyUserData handles
  platform.rs     FFI declarations and WASM stubs
  dynmod.rs       Rust native module loading (feature dynmod)
  bin/
    rilua.rs      Interpreter
    riluac.rs     Bytecode compiler and lister
  compiler/
    lexer.rs      Source to tokens
    token.rs      Token types
    parser.rs     Tokens to AST
    ast.rs        AST nodes
    codegen.rs    AST to Proto
  vm/
    state.rs      Lua state
    execute.rs    Instruction loop
    instructions.rs  Opcodes
    proto.rs      Function prototype
    value.rs      Value enum
    gc/           Arena, collector, trace
    table.rs      Tables
    string.rs     String interning
    closure.rs    Closures and upvalues
    callinfo.rs   Call stack
    metatable.rs  Metamethod dispatch
    debug_info.rs Debug names and locations
    dump.rs       Bytecode writer
    undump.rs     Bytecode reader
    listing.rs    Bytecode lister
  stdlib/
    One file per standard library
```

## Main choices

| Area | Choice |
|------|--------|
| Instructions | PUC-Rio's 38 opcodes as Rust enums |
| Values | Rust enum `Val` |
| Memory | Arena garbage collector with generational indices |
| Tables | Array and hash parts |
| Strings | Interned strings with cached hash |
| Errors | `Result<T, LuaError>`, no `longjmp` |
| Coroutines | Separate thread state on one shared heap |
| Platform | One FFI module with WASM stubs |

`GcRef<T>` contains an index and a generation counter. A stale handle
fails on access instead of touching freed memory. The cost is one extra
check per access.

## Platforms

Linux, macOS, and Windows are fully supported. `wasm32-unknown-unknown`
supports the VM, compiler, and libraries without file or process access.
See [wasm.md](wasm.md).
