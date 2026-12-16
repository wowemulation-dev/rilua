# rilua

A Lua 5.1.1 interpreter written in Rust. It has no runtime dependencies
and targets the Lua 5.1.1 behavior of the World of Warcraft client and
PUC-Rio Lua 5.1.1.

[Try rilua in your browser](https://wowemulation-dev.github.io/rilua/).

## Quick start

```bash
cargo install rilua
rilua -e 'print("hello")'
rilua script.lua
rilua
```

The same command installs both `rilua` and `riluac`.

## Embed in Rust

```toml
[dependencies]
rilua = "0.1"
```

```rust
use rilua::{Lua, LuaApiMut};

fn main() -> rilua::LuaResult<()> {
    let mut lua = Lua::new()?;
    lua.exec(r#"print("hello from Lua")"#)?;
    Ok(())
}
```

## Guides

- [Architecture](architecture.md)
- [Rust API](api.md)
- [Testing](testing.md)
- [Performance](performance.md)
- [WebAssembly](wasm.md)

The language and standard library follow the
[Lua 5.1 Reference Manual](https://lua.org/manual/5.1/). The PUC-Rio
Lua 5.1.1 source is the authority for edge cases and error messages.
