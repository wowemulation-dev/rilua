//! Load only some standard libraries.
//!
//! To limit scripts, leave out `io`, `os`, `debug`, and `package`.
//!
//! Usage:
//!     cargo run --example selective_stdlib

use rilua::{Lua, StdLib};

fn main() -> rilua::LuaResult<()> {
    let mut lua = Lua::new_with(StdLib::BASE | StdLib::STRING | StdLib::TABLE | StdLib::MATH)?;
    // io, os, debug, package omitted (sandboxed)
    lua.exec(r#"print(string.upper("ok"))"#)?;
    Ok(())
}
