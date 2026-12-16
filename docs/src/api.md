# Rust API

rilua has a small Rust API. It is not a copy of the Lua C API. Values are
converted with traits, and method calls replace manual stack work.

The full list of items is on [docs.rs/rilua](https://docs.rs/rilua).
Runnable examples are in `examples/`.

## Add the crate

```toml
[dependencies]
rilua = "0.1"
```

## Basic use

```rust
use rilua::{Lua, LuaApiMut, StdLib, Val};

fn main() -> rilua::LuaResult<()> {
    let mut lua = Lua::new_with(StdLib::ALL)?;

    lua.exec("x = 1 + 2")?;
    let x: f64 = lua.global("x")?;
    assert_eq!(x, 3.0);

    lua.set_global("greeting", "hello")?;
    lua.exec("print(greeting)")?;

    let func = lua.load("return 1 + 2")?;
    let results = lua.call_function(&func, &[])?;
    assert_eq!(results, vec![Val::Num(3.0)]);

    Ok(())
}
```

`Lua::new()` loads all standard libraries. `Lua::new_empty()` loads none.
`Lua::new_with(StdLib::...)` loads only the libraries you name.

Read operations are in the `LuaApi` trait. Write operations are in
`LuaApiMut`. Import the trait you use.

The main `Lua` methods are:

| Method | Purpose |
|--------|---------|
| `new`, `new_empty`, `new_with` | Create a state |
| `exec`, `exec_bytes`, `exec_file` | Compile and run code |
| `load`, `load_bytes`, `load_file` | Compile and return a function |
| `call_function` | Call a Lua function |
| `global`, `set_global` | Read and write globals |

## Value conversion

`IntoLua` converts Rust values to Lua values. `FromLua` converts Lua
values to Rust values.

Supported types: `()`, `bool`, `f32`, `f64`, `i8` to `i64`, `u8` to
`u64`, `String`, `&str`, `&[u8]`, `Vec<u8>`, `Option<T>`, `Val`, `Table`,
`Function`, `Thread`, and `AnyUserData`.

For multiple values, `IntoLuaMulti` and `FromLuaMulti` support tuples up
to eight items and `Vec<Val>`.

## Standard libraries

`StdLib` is a bit flag type:

```rust
use rilua::{Lua, StdLib};

fn main() -> rilua::LuaResult<()> {
    let mut lua = Lua::new_with(
        StdLib::BASE | StdLib::STRING | StdLib::TABLE | StdLib::MATH,
    )?;
    lua.exec(r#"print(string.upper("ok"))"#)?;
    Ok(())
}
```

The flags are `BASE`, `STRING`, `TABLE`, `MATH`, `IO`, `OS`, `DEBUG`,
`PACKAGE`, `COROUTINE`, `TEST`, `NONE`, and `ALL`.

## Native functions

A native function takes `&mut LuaState` and returns the number of values
it pushed on the stack.

```rust
use rilua::vm::state::LuaState;
use rilua::{Lua, LuaApiMut, LuaResult, RustFn};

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
    lua.exec("print(my_add(10, 20))")?;
    Ok(())
}
```

Arguments are at stack positions 1 to `nargs`. Helpers such as
`check_number` and `check_string` check the type and return an error on
bad input.

## Handles and userdata

`Table`, `Function`, `Thread`, and `AnyUserData` are small `Copy`
handles. They do not borrow the `Lua` value. A handle stays usable until
the state is dropped or the object is collected.

Userdata stores a Rust value in Lua. Use `create_userdata` for data
without a metatable. Use `create_typed_userdata` to get a shared
metatable by type name.

## Garbage collection

`LuaApiMut` provides `gc_collect`, `gc_stop`, `gc_restart`, `gc_step`,
`gc_set_pause`, and `gc_set_step_multiplier`. Normal scripts do not need
to call these.
