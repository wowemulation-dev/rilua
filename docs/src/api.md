# Public API

## Decision

**Rust-idiomatic, trait-based API inspired by mlua's design. Not a
1:1 mirror of the Lua C API.**

## Overview

PUC-Rio Lua exposes a stack-based C API: values are pushed to and popped
from a virtual stack. That model is awkward in Rust. It offers no type
safety, requires manual stack management, and does not use Rust's trait
system. rilua uses traits for type conversion, methods for common
operations, and the type system for safety instead.

See [future-api.md](future-api.md) for planned ergonomic improvements.

Two free functions are available for one-shot execution.
`rilua::exec(source)` and `rilua::exec_with_name(source, name)` create a
new `Lua` state with all standard libraries, run the chunk, and discard
the state. Use `Lua::new()` and `Lua::exec_bytes()` when you need the
state or its results.

## Core Type: Lua

`Lua` owns the full VM state: value stack, call stack, GC heap, and global
table. Constructors, execution, and chunk loading are inherent methods.
All other operations come from two traits, both implemented for `Lua`:

- `LuaApi`: read-only operations.
- `LuaApiMut`: mutable operations. Extends `LuaApi`.

Import the trait you use (`use rilua::LuaApiMut;`).

```text
/// A Lua interpreter instance.
pub struct Lua {
    // Internal state (not public)
}

impl Lua {
    /// Create a new Lua state with all standard libraries loaded.
    pub fn new() -> LuaResult<Self> { ... }

    /// Create a new Lua state without any libraries.
    pub fn new_empty() -> Self { ... }

    /// Create a new Lua state with selected standard libraries.
    pub fn new_with(libs: StdLib) -> LuaResult<Self> { ... }

    /// Compile and execute a Lua source string. Chunk name `"=(string)"`.
    pub fn exec(&mut self, source: &str) -> LuaResult<()> { ... }

    /// Compile and execute Lua source bytes with a given chunk name.
    pub fn exec_bytes(&mut self, source: &[u8], name: &str) -> LuaResult<()> { ... }

    /// Read a file and execute it. Chunk name `"@<path>"`.
    pub fn exec_file(&mut self, path: &str) -> LuaResult<()> { ... }

    /// Call a loaded function with arguments and collect results.
    pub fn call_function(
        &mut self, func: &Function, args: &[Val],
    ) -> LuaResult<Vec<Val>> { ... }

    /// Like `call_function`, but appends a stack traceback on error.
    pub fn call_function_traced(
        &mut self, func: &Function, args: &[Val],
    ) -> LuaResult<Vec<Val>> { ... }

    /// Read a file (or stdin if `None`) and compile it. Handles shebangs.
    pub fn load_file(&mut self, path: Option<&str>) -> LuaResult<Function> { ... }
}

/// Read-only operations.
pub trait LuaApi {
    /// Immutable reference to the underlying VM state.
    fn state(&self) -> &LuaState;

    /// Current memory usage in bytes.
    fn gc_count(&self) -> usize { ... }

    /// Raw table get (no metamethods).
    fn table_raw_get(&self, table: &Table, key: Val) -> LuaResult<Val> { ... }

    /// Raw length (no `__len` metamethod).
    fn table_raw_len(&self, table: &Table) -> i64 { ... }
}

/// Mutable operations. Extends `LuaApi`.
pub trait LuaApiMut: LuaApi {
    // -- Globals --

    /// Get a global variable, converting via `FromLua`. Takes `&mut self`
    /// because looking up a string key may intern the name.
    fn global<V: FromLua>(&mut self, name: &str) -> LuaResult<V> { ... }

    /// Set a global variable from a Rust value, converting via `IntoLua`.
    fn set_global<V: IntoLua>(&mut self, name: &str, value: V) -> LuaResult<()> { ... }

    // -- Compilation --

    /// Compile a Lua source string and return a function handle.
    fn load(&mut self, source: &str) -> LuaResult<Function> { ... }

    /// Compile source bytes (or load a binary chunk) and return a handle.
    fn load_bytes(&mut self, source: &[u8], name: &str) -> LuaResult<Function> { ... }

    // -- Objects --

    /// Allocate a new empty table and return a handle.
    fn create_table(&mut self) -> Table { ... }

    /// Intern a byte string via the GC string table.
    fn create_string(&mut self, s: &[u8]) -> Val { ... }

    /// Register a Rust function as a global Lua function.
    fn register_function(&mut self, name: &str, func: RustFn) -> LuaResult<()> { ... }

    /// Create a new userdata containing `data` with no metatable.
    fn create_userdata<T: Any>(&mut self, data: T) -> AnyUserData { ... }

    /// Create a new userdata with a named, registry-cached metatable.
    fn create_typed_userdata<T: Any>(
        &mut self, data: T, type_name: &str,
    ) -> LuaResult<AnyUserData> { ... }

    /// Create or get a named metatable for a userdata type.
    fn create_userdata_metatable(&mut self, type_name: &str) -> LuaResult<Table> { ... }

    // -- Table writes --

    /// Raw set on a table handle (no metamethod dispatch).
    fn table_raw_set(
        &mut self, table: &Table, key: Val, value: Val,
    ) -> LuaResult<()> { ... }

    // -- GC control --

    /// Run a full garbage collection cycle.
    fn gc_collect(&mut self) -> LuaResult<()> { ... }

    /// Stop automatic garbage collection.
    fn gc_stop(&mut self) { ... }

    /// Restart automatic garbage collection.
    fn gc_restart(&mut self) { ... }

    /// Perform an incremental GC step. Returns true if a cycle completed.
    fn gc_step(&mut self, step_size: i64) -> LuaResult<bool> { ... }

    /// Set GC pause parameter (percentage). Returns the previous value.
    fn gc_set_pause(&mut self, pause: u32) -> u32 { ... }

    /// Set GC step multiplier. Returns the previous value.
    fn gc_set_step_multiplier(&mut self, stepmul: u32) -> u32 { ... }
}
```

Note: `Lua::global` takes `&mut self` because looking up a string key
may intern the name. The `Lua` struct also exposes `set_global_val`,
`get_global_val`, and `table_set_function` helpers on `LuaApiMut`.

## Selective Library Loading

`StdLib` is a plain wrapper around `u16` with associated constants. It
does not use the `bitflags` crate (the project has no external
dependencies). Combine flags with `|`.

```text
pub struct StdLib(u16);

impl StdLib {
    pub const BASE: Self      = Self(1 << 0);
    pub const STRING: Self    = Self(1 << 1);
    pub const TABLE: Self     = Self(1 << 2);
    pub const MATH: Self      = Self(1 << 3);
    pub const IO: Self        = Self(1 << 4);
    pub const OS: Self        = Self(1 << 5);
    pub const DEBUG: Self     = Self(1 << 6);
    pub const PACKAGE: Self   = Self(1 << 7);
    pub const COROUTINE: Self = Self(1 << 8);
    /// Test module (`T`). Not included in `ALL`.
    pub const TEST: Self      = Self(1 << 9);
    pub const NONE: Self      = Self(0);
    /// Every standard library except `TEST`.
    pub const ALL: Self       = ...;
}
```

Use `Lua::new_with(StdLib::BASE | StdLib::STRING)` to load only
selected libraries. This enables sandboxing by excluding dangerous
libraries (IO, OS, debug).

## Conversion Traits

### IntoLua / FromLua

```text
/// Convert a Rust value into a Lua value.
pub trait IntoLua {
    fn into_lua<L: LuaApiMut>(self, lua: &mut L) -> LuaResult<Val>;
}

/// Convert a Lua value into a Rust value.
pub trait FromLua: Sized {
    fn from_lua<L: LuaApi>(val: Val, lua: &L) -> LuaResult<Self>;
}
```

Implemented for:

| Rust Type | Lua Type | Direction |
|-----------|----------|-----------|
| `()` | nil | both |
| `bool` | boolean | both |
| `f64`, `f32` | number | both |
| `i8`..`i64`, `u8`..`u64` | number (with range check) | both |
| `String` | string | both |
| `&str` | string | IntoLua only |
| `&[u8]` | string | IntoLua only |
| `Vec<u8>` | string (raw bytes) | FromLua only |
| `Option<T>` | T or nil | both (`None` <-> nil) |
| `Val` | (any) | both (passthrough) |
| `Table` | table | both |
| `Function` | function | both |
| `Thread` | thread | both |
| `AnyUserData` | userdata | both |

### IntoLuaMulti / FromLuaMulti

For functions with multiple arguments or return values:

```text
pub trait IntoLuaMulti {
    fn into_lua_multi<L: LuaApiMut>(self, lua: &mut L) -> LuaResult<Vec<Val>>;
}

pub trait FromLuaMulti: Sized {
    fn from_lua_multi<L: LuaApi>(values: &[Val], lua: &L) -> LuaResult<Self>;
}
```

Implemented for `Vec<Val>` (variable-length), `()` (zero values), and
tuples of arity 1 to 8.

## Handle Types

### Table

```text
pub struct Table(/* GcRef<table::Table> */);

impl Table {
    /// Get a value by key (raw, no metamethods).
    pub fn raw_get(
        &self, state: &LuaState, key: Val,
    ) -> LuaResult<Val> { ... }

    /// Set a value by key (raw, no metamethods).
    pub fn raw_set(
        &self, state: &mut LuaState, key: Val, value: Val,
    ) -> LuaResult<()> { ... }

    /// Raw length (no `__len` metamethod).
    pub fn raw_len(&self, state: &LuaState) -> i64 { ... }

    /// Set or clear the metatable.
    pub fn set_metatable(
        &self, state: &mut LuaState, mt: Option<Table>,
    ) -> LuaResult<()> { ... }

    /// Get the underlying GcRef.
    pub fn gc_ref(self) -> GcRef<table::Table> { ... }
}
```

Note: Table handle methods take `&LuaState` (the internal VM state),
not `&Lua`. Handles serve both the public API and stdlib internals.
Use `lua.state()` / `lua.state_mut()` (public methods on the
`LuaApi` / `LuaApiMut` traits) to get the state reference, or use
`Lua::table_raw_get()` / `Lua::table_raw_set()` for the public-facing
convenience methods.

### Function

```text
pub struct Function(/* GcRef<Closure> */);

impl Function {
    /// Get the underlying GcRef.
    pub fn gc_ref(self) -> GcRef<Closure> { ... }
}
```

Call a Function via `Lua::call_function()` or `Lua::call_function_traced()`.

### Thread

```text
pub struct Thread(/* GcRef<LuaThread> */);

impl Thread {
    /// Get the status of this coroutine thread.
    pub fn status(&self, state: &LuaState) -> ThreadStatus { ... }

    /// Get the underlying GcRef.
    pub fn gc_ref(self) -> GcRef<LuaThread> { ... }
}

pub enum ThreadStatus {
    Initial,    // loaded, not yet started
    Running,    // currently executing
    Suspended,  // yielded, waiting to be resumed
    Normal,     // resumed another coroutine, waiting
    Dead,       // finished or errored
}
```

### AnyUserData

```text
pub struct AnyUserData(/* GcRef<Userdata> */);

impl AnyUserData {
    /// Borrow the inner data as `&T`.
    /// Returns None if the type doesn't match or the userdata was collected.
    pub fn borrow<'a, T: Any>(
        &self, state: &'a LuaState,
    ) -> Option<&'a T> { ... }

    /// Borrow the inner data as `&mut T`.
    pub fn borrow_mut<'a, T: Any>(
        &self, state: &'a mut LuaState,
    ) -> Option<&'a mut T> { ... }

    /// Set or clear the metatable.
    pub fn set_metatable(
        &self, state: &mut LuaState, mt: Option<Table>,
    ) -> LuaResult<()> { ... }

    /// Get the metatable, if set.
    pub fn metatable(&self, state: &LuaState) -> Option<Table> { ... }

    /// Get the underlying GcRef.
    pub fn gc_ref(self) -> GcRef<Userdata> { ... }
}
```

## Embedding Example

Mirrored at [`examples/embedding.rs`](../../examples/embedding.rs).

```rust
use rilua::{Lua, LuaApiMut, StdLib, Val};

fn main() -> rilua::LuaResult<()> {
    let mut lua = Lua::new_with(StdLib::ALL)?;

    // Execute Lua code
    lua.exec(r#"
        x = 1 + 2
        msg = string.format("x = %d", x)
    "#)?;

    // Read Lua globals from Rust
    let x: f64 = lua.global("x")?;
    assert_eq!(x, 3.0);

    let msg: String = lua.global("msg")?;
    assert_eq!(msg, "x = 3");

    // Set Lua globals from Rust
    lua.set_global("greeting", "hello from Rust")?;
    lua.exec("print(greeting)")?;

    // Load and call a function
    let func = lua.load("return 1 + 2")?;
    let results = lua.call_function(&func, &[])?;
    assert_eq!(results, vec![Val::Num(3.0)]);

    Ok(())
}
```

## Implementing Native Functions

Native functions use the low-level stack-based API via `LuaState`.
This is the same API used by the standard library implementation.

Mirrored at [`examples/native_function.rs`](../../examples/native_function.rs).

```rust
use rilua::vm::state::LuaState;
use rilua::LuaResult;
use rilua::{Lua, LuaApiMut, RustFn};

/// A native function that adds two numbers.
/// Arguments are on the stack at indices base..top.
/// Returns the number of results pushed.
fn my_add(state: &mut LuaState) -> LuaResult<u32> {
    let a = state.check_number(1)?;
    let b = state.check_number(2)?;
    state.push_number(a + b);
    Ok(1)
}

fn main() -> rilua::LuaResult<()> {
    let mut lua = Lua::new()?;
    let f: RustFn = my_add;
    lua.register_function("my_add", f)?;
    lua.exec("print(my_add(10, 20))")?; // prints 30
    Ok(())
}
```

The `RustFn` type is `fn(&mut LuaState) -> LuaResult<u32>`. It takes
a function pointer, not a closure. For stateful native functions, use
RustClosure upvalues (see [future-api.md](future-api.md) for a
planned closure-based alternative).

## Internal Stack Model

rilua uses a value stack inside `LuaState` for all function calls.
You need this model to implement stdlib functions and the debug
library.

### Stack Access

The stack is a `Vec<Val>` inside `LuaState`, with a `top` marker.
Raw access uses absolute indices. Each call frame has a `base` index;
stdlib helpers (`arg`, `nargs`) read arguments relative to
`state.base + n`. rilua has no pseudo-index API and no negative
indices. The registry is a plain field: `state.registry`
(`GcRef<Table>`). The current global table is `state.global`.

| Method | Behavior |
|--------|----------|
| `push(val)` | Write to `stack[top]`, then increment `top` |
| `pop()` | Decrement `top` and return the value; `Nil` if empty |
| `stack_get(idx)` | Read an absolute index; out of range returns `Nil` |
| `stack_set(idx, val)` | Write an absolute index; grows with `Nil` if needed |
| `ensure_stack(n)` | Reserve at least `n` free slots above `top` |

### Push/Get Protocol

**Get operations** read from the addressed stack slot. They are
non-mutating.

**Rust closures** carry upvalues as an inline `Vec<Val>` inside
`RustClosure`. Rust code builds them directly. There is no
`lua_pushcclosure`-style protocol that pops stack values into the
closure.

### Table Operations

**With metamethods** (`vm_gettable`/`vm_settable`): invoke the full
`__index`/`__newindex` chain, up to `MAXTAGLOOP` (100) iterations. A
chain that exceeds the limit raises a `loop in gettable` error.

**Without metamethods**: `Table::get` and `Table::raw_set` bypass the
chain. The `Table` handle (handles.rs) wraps these as `raw_get` /
`raw_set` and takes `&LuaState` / `&mut LuaState`.

### Call Protocol

1. Push the function onto the stack.
2. Push arguments in order (first argument pushed first).
3. Call `state.call_function(func_idx, num_results)`.
4. The function and all arguments are removed. `num_results` results
   are pushed (excess discarded, missing padded with `Nil`).
   `LUA_MULTRET` (-1) means push all results.

`state.precall()` sets up the call frame for the function and returns
a `CallResult` dispatch hint (`Lua` or `Rust`).

Errors propagate as Rust `Result`s (`LuaError`). **Protected calls**
(`pcall`, `xpcall` in the base library) catch errors and push a
boolean status plus the results or the error value onto the stack.

### Registry and Environments

**The registry** is `state.registry`, a table stored in the shared
state. C libraries use it to store private data (metatables, module
state, references) that should not be accessible from Lua code.

**Function environments**: every closure has an associated
environment table. `LuaClosure` always has one (`env`).
`RustClosure.env` is an `Option<GcRef<Table>>`; `None` means use the
global table. The environment is captured from the creating function
when a new closure is created.

**Thread environments**: each thread has its own global table and
inherits it from its creator.

### No Reference System

rilua has no PUC-Rio-style reference system (`lua_ref`/`lua_unref`,
integer handles into the registry). GC objects stay alive only while
they are reachable from a GC root: the global table, the registry,
type metatables, the main thread stack, and the call stack.
`GcRef<T>` is a lightweight index plus generation handle (two `u32`s,
`Copy`), not a strong reference.

### Library Registration Protocol

Each standard library is loaded by pushing its opener function,
pushing the library name as argument, then calling. The opener:

1. Creates a table for the library (or reuses an existing one from
   `_LOADED`).
2. Registers all functions via closure creation and field assignment.
3. Stores the table in both `_LOADED[name]` and as a global.

The base library uses an empty name and registers directly into the
global table.

### GC Handle Correctness

Values on the Lua stack are GC roots. When the collector traverses a
thread, it marks the thread's global table, every value on the
thread's stack, and all open and suspended upvalues.

**Write barriers** maintain the tri-color invariant during
incremental GC:

- **Forward barrier** (upvalues): a mutation marks the child value.
- **Backward barrier** (tables): the parent is demoted to gray so it
  is re-traversed.

